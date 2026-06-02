/**
 * @description CRUD service for the Account REST mirror.
 *              Pairs with RI_AccountRestApi (POST/GET/DELETE) and reuses
 *              RI_AccountPatchService for PATCH. External callers identify
 *              records by Legacy_AccountId__c — never by Salesforce Id.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_AccountService {
    @TestVisible
    private static final Integer DEFAULT_LIMIT = 50;
    @TestVisible
    private static final Integer MAX_LIMIT = 200;
    private static final String SOFT_DELETE_STATUS = 'Inactive';

    // API surface is limited to Individual + Business accounts. Carrier, Employee,
    // Vendor, Partner, Agent record types are filtered out at every read path.
    @TestVisible
    private static final Set<String> EXPOSED_RECORD_TYPE_PREFIXES = new Set<String>{
        'VRNA__Individual_Account',
        'VRNA__Business_Account',
        'Individual_Account',
        'Business_Account'
    };

    private static final String RECORD_TYPE_FILTER =
        '(RecordType.DeveloperName LIKE \'%Individual_Account%\' ' +
        'OR RecordType.DeveloperName LIKE \'%Business_Account%\')';

    /**
     * @description Creates an Account from a submission-shaped DTO.
     *              Conflicts on Legacy_AccountId__c return 409.
     */
    public static Account create(RI_CapDTO.AccountDTO dto, RI_CapDTO.BusinessDTO biz) {
        if (dto == null) {
            throw new RI_MissingParamException('Request body is required');
        }
        if (String.isBlank(dto.accountId)) {
            throw new RI_MissingParamException('account.accountId is required');
        }
        if (existsByLegacyId(dto.accountId)) {
            throw new RI_ConflictException('Account already exists with accountId=' + dto.accountId);
        }
        Account acct = new Account(Legacy_AccountId__c = dto.accountId);
        RI_CapIngestService.applyAccountFields(acct, dto, biz);
        Database.insert(acct, true);
        return acct;
    }

    /**
     * @description Returns a single Account keyed by Legacy_AccountId__c.
     *              Throws RI_ConflictException (treated as 404 by caller) if absent.
     */
    public static Account read(String accountId) {
        if (String.isBlank(accountId)) {
            throw new RI_MissingParamException('accountId is required');
        }
        String trimmed = accountId.trim();
        // Accept either the external account id or the platform internal id.
        String whereClause = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? 'WHERE (Id = :accountId OR Legacy_AccountId__c = :accountId) AND ' + RECORD_TYPE_FILTER + ' LIMIT 1'
            : 'WHERE Legacy_AccountId__c = :accountId AND ' + RECORD_TYPE_FILTER + ' LIMIT 1';
        List<Account> found = querySelectAccounts(whereClause, new Map<String, Object>{ 'accountId' => trimmed });
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Account matches accountId=' + accountId);
        }
        return found[0];
    }

    /**
     * @description Returns a paginated list of Accounts. Limited to Individual +
     *              Business record types; Carrier/Employee/Vendor/Partner are
     *              never surfaced.
     * @param queryLimit page size (default 50, max 200)
     * @param queryOffset row offset (default 0)
     * @param accountType optional 'individual' | 'commercial' filter
     * @return Map with `items` (List<Account>) and `totalCount` (Integer)
     */
    public static Map<String, Object> findAll(Integer queryLimit, Integer queryOffset, String accountType) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>{ 'Legacy_AccountId__c != NULL', RECORD_TYPE_FILTER };
        Map<String, Object> binds = new Map<String, Object>();
        if (String.isNotBlank(accountType)) {
            String matchToken = accountType.equalsIgnoreCase('commercial')
                ? '%Business_Account%'
                : '%Individual_Account%';
            wheres.add('RecordType.DeveloperName LIKE :matchToken');
            binds.put('matchToken', matchToken);
        }
        String whereClause = 'WHERE ' + String.join(wheres, ' AND ');

        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);
        List<Account> items = querySelectAccounts(
            whereClause + ' ORDER BY LastModifiedDate DESC LIMIT :queryLimit OFFSET :queryOffset',
            binds
        );

        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM Account ' + whereClause,
            binds,
            AccessLevel.SYSTEM_MODE
        );

        Map<String, Object> result = new Map<String, Object>();
        result.put('items', items);
        result.put('totalCount', total);
        result.put('queryLimit', effectiveLimit);
        result.put('queryOffset', effectiveOffset);
        return result;
    }

    /**
     * @description Soft-deletes an Account by setting Customer_Status__c=Inactive.
     *              Hard delete is intentionally not exposed.
     */
    public static Account softDelete(String accountId) {
        Account acct = read(accountId);
        acct.Customer_Status__c = SOFT_DELETE_STATUS;
        Database.update(acct, true);
        return acct;
    }

    @TestVisible
    private static Boolean existsByLegacyId(String accountId) {
        return ![SELECT Id FROM Account WHERE Legacy_AccountId__c = :accountId LIMIT 1].isEmpty();
    }

    @TestVisible
    private static Integer clampLimit(Integer requested) {
        if (requested == null || requested <= 0) {
            return DEFAULT_LIMIT;
        }
        return requested > MAX_LIMIT ? MAX_LIMIT : requested;
    }

    /**
     * @description Bulk-fetch accounts by their SF Ids using the full
     *              CAP-aware field selection (rep info, business fields,
     *              addresses, optional VRNA aggregates). Used by
     *              RI_CapSearchService to build full envelopes for /cap/list
     *              and /cap/search without per-row SOQL.
     */
    public static List<Account> findManyByIds(Set<Id> ids) {
        if (ids == null || ids.isEmpty()) {
            return new List<Account>();
        }
        return querySelectAccounts('WHERE Id IN :ids', new Map<String, Object>{ 'ids' => ids });
    }

    private static List<Account> querySelectAccounts(String tail, Map<String, Object> binds) {
        // Optional Account fields surfaced via MCP that may or may not be in the org's
        // managed-package version. Filter through Schema describe so dry-run never
        // fails on a missing column.
        String optionalFields = String.join(filterPresentAccountFields(OPTIONAL_ACCOUNT_FIELDS), ', ');
        String optionalClause = String.isBlank(optionalFields) ? '' : optionalFields + ', ';
        String soql =
            'SELECT Id, Name, Legacy_AccountId__c, Phone, ' +
            'VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, VRNA__Birthdate__c, ' +
            'VRNA__Referral_Source__c, ' +
            'Customer_Tier__c, Customer_Status__c, Automated_Insured_Communication__c, VIP_Account__c, ' +
            'DOT_Number__c, MC_Number__c, ' +
            'AnnualRevenue, Industry, Website, ' +
            'Agency__c, Branch__c, Creation_Source__c, ' +
            'RecordTypeId, RecordType.DeveloperName, ' +
            'OwnerId, Owner.Username, Owner.Name, Owner.Email, Owner.Phone, Owner.Eightx8_Agent_ID__c, Owner.IsActive, ' +
            'CreatedById, CreatedBy.Username, CreatedBy.Name, CreatedBy.Email, CreatedBy.Phone, CreatedBy.Eightx8_Agent_ID__c, CreatedBy.IsActive, ' +
            'VRNA__Primary_Producer__c, VRNA__Primary_Producer__r.Username, VRNA__Primary_Producer__r.Name, VRNA__Primary_Producer__r.Email, VRNA__Primary_Producer__r.Phone, VRNA__Primary_Producer__r.Eightx8_Agent_ID__c, VRNA__Primary_Producer__r.IsActive, ' +
            'CL_Account_Manager__c, CL_Account_Manager__r.Username, CL_Account_Manager__r.Name, CL_Account_Manager__r.Email, CL_Account_Manager__r.Phone, CL_Account_Manager__r.Eightx8_Agent_ID__c, CL_Account_Manager__r.IsActive, ' +
            'Customer_Service_Rep__c, Customer_Service_Rep__r.Username, Customer_Service_Rep__r.Name, Customer_Service_Rep__r.Email, Customer_Service_Rep__r.Phone, Customer_Service_Rep__r.Eightx8_Agent_ID__c, Customer_Service_Rep__r.IsActive, ' +
            'VRNA__Sub_Producer__c, VRNA__Sub_Producer__r.Legacy_AccountId__c, VRNA__Sub_Producer__r.Name, ' +
            'Business_NAICS_Code__c, Business_NAICS_Code__r.NAICS_Code__c, Business_NAICS_Code__r.NAICS_Description__c, Business_NAICS_Code__r.Industry_Title__c, ' +
            'VRNA__D_B_A__c, VRNA__Federal_TaxID__c, VRNA__Organization_Type__c, ' +
            'ShippingStreet, ShippingCity, ShippingStateCode, ShippingPostalCode, ShippingCountryCode, ' +
            'BillingStreet, BillingCity, BillingStateCode, BillingPostalCode, BillingCountryCode, ' +
            optionalClause +
            'CreatedDate, LastModifiedDate ' +
            'FROM Account ' +
            tail;
        return Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
    }

    // Managed-package fields referenced by the MCP API spec. Each may or may not be
    // installed in this org; querySelectAccounts filters this list through Schema
    // describe before constructing the SOQL.
    @TestVisible
    private static final List<String> OPTIONAL_ACCOUNT_FIELDS = new List<String>{
        'VRNA__Total_In_Force_PL_Policies__c',
        'VRNA__Total_In_Force_CL_Policies__c',
        'VRNA__Total_Policies__c',
        'VRNA__Total_Cancelled_Non_Renewed_Policies__c',
        'VRNA__Next_Renewal_Date__c',
        'VRNA__House_Account__c',
        'VRNA__Pop_up_Alert__c',
        'VRNA__Notes__c',
        'Language_Preference__c',
        'VRNA__Cell_Phone__c',
        'VRNA__Middle_Name__c',
        'VRNA__Prefix__c',
        'VRNA__Gender__c',
        // Schema v2: surfaces the mailing-address county under
        // mailingAddress.county in the read DTO. Optional so legacy orgs
        // without the field continue to work.
        'Mailing_County__c',
        // business.fullTimeEmployees + partTimeEmployees → sum into this single
        // managed-package field. Optional in case some orgs lack the column.
        'VRNA__Number_of_Employees__c',
        // business.yearsInBusiness → back-computed start date on the same column
        // Briza prefill reads. Optional for the same reason.
        'VRNA__Date_Business_Started__c'
    };

    private static Map<String, Schema.SObjectField> accountFieldMap;

    private static List<String> filterPresentAccountFields(List<String> candidates) {
        if (accountFieldMap == null) {
            accountFieldMap = Schema.SObjectType.Account.fields.getMap();
        }
        List<String> present = new List<String>();
        for (String f : candidates) {
            if (accountFieldMap.containsKey(f.toLowerCase())) {
                present.add(f);
            }
        }
        return present;
    }
}
