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

    /**
     * @description Creates an Account from a submission-shaped DTO.
     *              Conflicts on Legacy_AccountId__c return 409.
     */
    public static Account create(RI_SubmissionDTO.AccountDTO dto, RI_SubmissionDTO.BusinessDTO biz) {
        if (dto == null) {
            throw new RI_MissingParamException('Request body is required');
        }
        if (String.isBlank(dto.legacyAccountId)) {
            throw new RI_MissingParamException('account.legacyAccountId is required');
        }
        if (existsByLegacyId(dto.legacyAccountId)) {
            throw new RI_ConflictException('Account already exists with legacyAccountId=' + dto.legacyAccountId);
        }
        Account acct = new Account(Legacy_AccountId__c = dto.legacyAccountId);
        RI_SubmissionIngestService.applyAccountFields(acct, dto, biz);
        Database.insert(acct, true);
        return acct;
    }

    /**
     * @description Returns a single Account keyed by Legacy_AccountId__c.
     *              Throws RI_ConflictException (treated as 404 by caller) if absent.
     */
    public static Account read(String legacyAccountId) {
        if (String.isBlank(legacyAccountId)) {
            throw new RI_MissingParamException('legacyAccountId is required');
        }
        List<Account> found = querySelectAccounts(
            'WHERE Legacy_AccountId__c = :legacyAccountId LIMIT 1',
            new Map<String, Object>{ 'legacyAccountId' => legacyAccountId }
        );
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Account matches legacyAccountId=' + legacyAccountId);
        }
        return found[0];
    }

    /**
     * @description Returns a paginated list of Accounts.
     * @param queryLimit page size (default 50, max 200)
     * @param queryOffset row offset (default 0)
     * @param status optional Customer_Status__c filter
     * @return Map with `items` (List<Account>) and `totalCount` (Integer)
     */
    public static Map<String, Object> findAll(Integer queryLimit, Integer queryOffset, String status) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>{ 'Legacy_AccountId__c != NULL' };
        Map<String, Object> binds = new Map<String, Object>();
        if (String.isNotBlank(status)) {
            wheres.add('Customer_Status__c = :status');
            binds.put('status', status);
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
    public static Account softDelete(String legacyAccountId) {
        Account acct = read(legacyAccountId);
        acct.Customer_Status__c = SOFT_DELETE_STATUS;
        Database.update(acct, true);
        return acct;
    }

    @TestVisible
    private static Boolean existsByLegacyId(String legacyAccountId) {
        return ![SELECT Id FROM Account WHERE Legacy_AccountId__c = :legacyAccountId LIMIT 1].isEmpty();
    }

    @TestVisible
    private static Integer clampLimit(Integer requested) {
        if (requested == null || requested <= 0) {
            return DEFAULT_LIMIT;
        }
        return requested > MAX_LIMIT ? MAX_LIMIT : requested;
    }

    private static List<Account> querySelectAccounts(String tail, Map<String, Object> binds) {
        String soql =
            'SELECT Id, Name, Legacy_AccountId__c, Phone, ' +
            'VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, VRNA__Birthdate__c, ' +
            'Customer_Status__c, VRNA__Referral_Source__c, VRAS__Payment_Preference__c, ' +
            'Agency__c, Branch__c, Creation_Source__c, ' +
            'VRNA__D_B_A__c, VRNA__Federal_TaxID__c, VRNA__Organization_Type__c, ' +
            'ShippingStreet, ShippingCity, ShippingStateCode, ShippingPostalCode, ShippingCountryCode, ' +
            'BillingStreet, BillingCity, BillingStateCode, BillingPostalCode, BillingCountryCode, ' +
            'CreatedDate, LastModifiedDate ' +
            'FROM Account ' +
            tail;
        return Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
    }
}
