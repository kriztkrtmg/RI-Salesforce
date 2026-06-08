/**
 * @description CRUD service for the Policy REST mirror.
 *              Pairs with RI_PolicyRestApi (POST/GET/DELETE) and reuses
 *              RI_PolicyPatchService for PATCH (including child collections).
 *
 *              POST creates the VRNA__Policy__c shell only; coverages, drivers,
 *              and vehicles are managed through the existing PATCH sub-resources
 *              (/policies/{id}/coverages, /drivers, /vehicles).
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.CyclomaticComplexity, PMD.CognitiveComplexity')
public without sharing class RI_PolicyApiService {
    @TestVisible
    private static final Integer DEFAULT_LIMIT = 50;
    @TestVisible
    private static final Integer MAX_LIMIT = 200;
    private static final String SOFT_DELETE_STATUS = 'Cancelled';

    // CCV policies are filtered out of every read path. They can still be written
    // via the submission ingest (CCV_Policy__c flag), but the API never lists or
    // reads them back.
    @TestVisible
    private static final String CCV_EXCLUDE_FILTER = '(CCV_Policy__c = FALSE OR CCV_Policy__c = NULL)';

    private static final Map<String, String> LOB_TO_VRNA_TYPE = new Map<String, String>{
        'personal_auto' => 'Personal Auto',
        'homeowners' => 'Homeowners',
        'life' => 'Life',
        'commercial_auto' => 'Business Automobile',
        'bop' => 'BOP Liability',
        'general_liability' => 'General Liability',
        'commercial_property' => 'Commercial Property',
        'workers_compensation' => 'Worker\'s Compensation',
        'umbrella' => 'Commercial Umbrella',
        // Renamed from 'trucking' (now a department code) to 'trucker' so the
        // LOB code stays singular and doesn't collide with the department.
        'trucker' => 'Truckers'
    };

    private static final Map<String, String> VRNA_TYPE_TO_LOB = buildInverseLobMap();

    // department code → set of allowed lineOfBusiness codes. The CAP wire
    // contract: department drives which LOBs are valid for a policy.
    private static final Map<String, Set<String>> DEPARTMENT_TO_LOBS = new Map<String, Set<String>>{
        'personal' => new Set<String>{ 'personal_auto', 'homeowners' },
        'commercial' => new Set<String>{
            'commercial_auto',
            'bop',
            'general_liability',
            'commercial_property',
            'workers_compensation',
            'umbrella'
        },
        // New department for trucking lines (was previously under 'commercial').
        'trucking' => new Set<String>{ 'trucker' },
        'benefits' => new Set<String>{ 'life' }
    };

    private static Map<String, Set<String>> activeValuesCache = new Map<String, Set<String>>();

    private static Map<String, String> buildInverseLobMap() {
        Map<String, String> inverse = new Map<String, String>();
        for (String code : LOB_TO_VRNA_TYPE.keySet()) {
            inverse.put(LOB_TO_VRNA_TYPE.get(code), code);
        }
        return inverse;
    }

    /**
     * @description Maps a VRNA__Policy_Type__c picklist label (e.g.
     *              `Personal Auto`) back to the CAP wire code (e.g.
     *              `personal_auto`). Returns null when the label is blank or
     *              not a recognised LOB.
     */
    public static String vrnaTypeToLob(String picklistLabel) {
        if (String.isBlank(picklistLabel)) {
            return null;
        }
        return VRNA_TYPE_TO_LOB.get(picklistLabel);
    }

    /**
     * @description Returns the set of allowed `lineOfBusiness` codes for a
     *              given `department` code. Returns null when the department
     *              is not recognised so callers can distinguish "unknown
     *              department" from "department has no LOBs".
     */
    public static Set<String> lobsForDepartment(String departmentCode) {
        if (String.isBlank(departmentCode)) {
            return null;
        }
        return DEPARTMENT_TO_LOBS.get(departmentCode.toLowerCase());
    }

    /**
     * @description True when `lineOfBusiness` is permitted under `department`.
     *              Used by RI_CapApiValidator for the cross-field rule.
     */
    public static Boolean isLobAllowedForDepartment(String departmentCode, String lineOfBusiness) {
        Set<String> allowed = lobsForDepartment(departmentCode);
        if (allowed == null || String.isBlank(lineOfBusiness)) {
            return false;
        }
        return allowed.contains(lineOfBusiness.toLowerCase());
    }

    /**
     * @description Synchronous Policy create. Body is the submission-style PolicyDTO.
     *              Conflicts on Legacy_PolicyId__c return 409.
     */
    public static VRNA__Policy__c create(String accountId, RI_CapPolicyDTO.PolicyDTO dto) {
        if (dto == null) {
            throw new RI_MissingParamException('Request body is required');
        }
        if (String.isBlank(accountId)) {
            throw new RI_MissingParamException('accountId is required');
        }
        if (String.isBlank(dto.policyId)) {
            throw new RI_MissingParamException('policy.policyId is required');
        }
        if (String.isBlank(dto.lineOfBusiness)) {
            throw new RI_MissingParamException('policy.lineOfBusiness is required');
        }
        if (existsByLegacyId(dto.policyId)) {
            throw new RI_ConflictException('Policy already exists with policyId=' + dto.policyId);
        }
        Id sfAccountId = resolveAccountId(accountId);

        VRNA__Policy__c p = new VRNA__Policy__c();
        p.Legacy_PolicyId__c = dto.policyId;
        p.VRNA__Account__c = sfAccountId;
        p.Creation_Source__c = RI_CapIngestService.POLICY_CREATION_SOURCE;
        p.VRNA__Primary_Producer__c = UserInfo.getUserId();

        applyPolicyFields(p, dto);

        try {
            Database.insert(p, true);
        } catch (DmlException ex) {
            // Restricted picklists can reject best-guess values that aren't valid for the
            // record-type. Strip the offending field(s) and retry once so the rest lands.
            if (ex.getMessage().contains('restricted picklist')) {
                stripRestrictedPicklists(p, ex.getMessage());
                Database.insert(p, true);
            } else {
                throw ex;
            }
        }
        // Persist child collections from the body (drivers, vehicles, coverages)
        // and mirror drivers/vehicles onto the underwriting schedule tables.
        // Each call is a no-op when the corresponding block is absent or empty,
        // so creating a "policy shell" without children still works.
        RI_PolicyPatchService.upsertCoverages(p, dto.policyId, dto.coverages);
        RI_PolicyPatchService.upsertDrivers(p, dto.policyId, dto.drivers);
        RI_PolicyPatchService.upsertVehicles(p, dto.policyId, dto.vehicles);
        return p;
    }

    public static VRNA__Policy__c read(String policyId) {
        if (String.isBlank(policyId)) {
            throw new RI_MissingParamException('policyId is required');
        }
        String trimmed = policyId.trim();
        // Accept either the external policy id (preferred) or the platform
        // internal id (15/18-char alphanumeric). The internal-id form is a
        // pragmatic fallback for integrators who only have that handle from
        // a related system.
        String whereClause = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? 'WHERE (Id = :policyId OR Legacy_PolicyId__c = :policyId) AND ' + CCV_EXCLUDE_FILTER + ' LIMIT 1'
            : 'WHERE Legacy_PolicyId__c = :policyId AND ' + CCV_EXCLUDE_FILTER + ' LIMIT 1';
        List<VRNA__Policy__c> found = querySelectPolicies(
            whereClause,
            new Map<String, Object>{ 'policyId' => trimmed }
        );
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Policy matches policyId=' + policyId);
        }
        return found[0];
    }

    /**
     * @description Returns every policy linked to an account. Used by the CAP
     *              GET endpoint to enrich the response with live policy state.
     *              Excludes CCV policies, same as read().
     */
    public static List<VRNA__Policy__c> findByAccountSfId(Id accountSfId) {
        if (accountSfId == null) {
            return new List<VRNA__Policy__c>();
        }
        return querySelectPolicies(
            'WHERE VRNA__Account__c = :accountSfId AND ' + CCV_EXCLUDE_FILTER + ' ORDER BY CreatedDate ASC',
            new Map<String, Object>{ 'accountSfId' => accountSfId }
        );
    }

    /**
     * @description Bulk variant — returns every CAP-visible policy linked to
     *              any of the given accounts. Used by RI_CapSearchService so
     *              the paged list/search can assemble full envelopes without
     *              per-row SOQL.
     */
    public static List<VRNA__Policy__c> findByAccountSfIds(Set<Id> accountSfIds) {
        if (accountSfIds == null || accountSfIds.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }
        return querySelectPolicies(
            'WHERE VRNA__Account__c IN :accountSfIds AND ' + CCV_EXCLUDE_FILTER + ' ORDER BY CreatedDate ASC',
            new Map<String, Object>{ 'accountSfIds' => accountSfIds }
        );
    }

    /**
     * @description Bulk-fetches policies by SF Id using the full read
     *              field-set. Used by RI_PolicyReadDTO to project the
     *              nested `supersededPolicy` / `priorPolicy` blocks (column-
     *              level details surfaced from VRNA__Superseded_By__c and
     *              VRNA__Prior_Expired_Policy__c). CCV exclusion is NOT
     *              applied here — nested references should resolve even
     *              when the related policy is a CCV record.
     */
    public static List<VRNA__Policy__c> findByPolicySfIds(Set<Id> policyIds) {
        if (policyIds == null || policyIds.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }
        return querySelectPolicies('WHERE Id IN :policyIds', new Map<String, Object>{ 'policyIds' => policyIds });
    }

    public static Map<String, Object> findAll(
        Integer queryLimit,
        Integer queryOffset,
        String accountId,
        String status,
        String lineOfBusiness,
        Boolean isActive
    ) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        // CCV policies are accepted on write (CCV_Policy__c=true) but never surfaced
        // on read (user policy decision).
        List<String> wheres = new List<String>{ CCV_EXCLUDE_FILTER };
        Map<String, Object> binds = new Map<String, Object>();
        if (String.isNotBlank(accountId)) {
            String trimmed = accountId.trim();
            if (RI_RestPathUtil.looksLikeInternalId(trimmed)) {
                wheres.add('VRNA__Account__c = :accountIdSf');
                binds.put('accountIdSf', trimmed);
            } else {
                wheres.add('Legacy_AccountId__c = :accountIdLegacy');
                binds.put('accountIdLegacy', trimmed);
            }
        }
        if (String.isNotBlank(status)) {
            wheres.add('VRNA__Status__c = :status');
            binds.put('status', status);
        }
        if (String.isNotBlank(lineOfBusiness)) {
            // Reject unknown LOB codes outright with a 400 instead of silently
            // querying for a non-existent picklist label and returning [] —
            // callers passing typos (e.g. "trucking" when they mean "trucker")
            // now learn the allowed set.
            String mapped = LOB_TO_VRNA_TYPE.get(lineOfBusiness.toLowerCase());
            if (mapped == null) {
                List<String> allowed = new List<String>(LOB_TO_VRNA_TYPE.keySet());
                allowed.sort();
                throw new RI_MissingParamException(
                    'Invalid lineOfBusiness "' + lineOfBusiness + '". Allowed values: ' + String.join(allowed, ', ')
                );
            }
            wheres.add('VRNA__Policy_Type__c = :lobValue');
            binds.put('lobValue', mapped);
        }
        if (isActive != null) {
            wheres.add('Active_Policy__c = :isActiveValue');
            binds.put('isActiveValue', isActive);
        }
        String whereClause = 'WHERE ' + String.join(wheres, ' AND ');

        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);
        List<VRNA__Policy__c> items = querySelectPolicies(
            whereClause + ' ORDER BY LastModifiedDate DESC LIMIT :queryLimit OFFSET :queryOffset',
            binds
        );
        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM VRNA__Policy__c ' + whereClause,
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
     * @description Soft-delete: sets VRNA__Status__c = 'Cancelled'. Hard delete is not exposed.
     */
    public static VRNA__Policy__c softDelete(String policyId) {
        VRNA__Policy__c p = read(policyId);
        p.VRNA__Status__c = SOFT_DELETE_STATUS;
        Database.update(p, true);
        return p;
    }

    @TestVisible
    private static Integer clampLimit(Integer requested) {
        if (requested == null || requested <= 0) {
            return DEFAULT_LIMIT;
        }
        return requested > MAX_LIMIT ? MAX_LIMIT : requested;
    }

    private static Boolean existsByLegacyId(String policyId) {
        return ![SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = :policyId LIMIT 1].isEmpty();
    }

    private static Id resolveAccountId(String accountId) {
        if (String.isBlank(accountId)) {
            throw new RI_ConflictException('No Account matches accountId=' + accountId);
        }
        String trimmed = accountId.trim();
        List<Account> found = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? [SELECT Id FROM Account WHERE Id = :trimmed OR Legacy_AccountId__c = :trimmed LIMIT 1]
            : [SELECT Id FROM Account WHERE Legacy_AccountId__c = :trimmed LIMIT 1];
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Account matches accountId=' + accountId);
        }
        return found[0].Id;
    }

    private static void applyPolicyFields(VRNA__Policy__c p, RI_CapPolicyDTO.PolicyDTO dto) {
        String lobKey = dto.lineOfBusiness == null ? '' : dto.lineOfBusiness.toLowerCase();
        if (LOB_TO_VRNA_TYPE.containsKey(lobKey)) {
            String candidate = LOB_TO_VRNA_TYPE.get(lobKey);
            if (isActivePicklistValue(VRNA__Policy__c.VRNA__Policy_Type__c, candidate)) {
                p.VRNA__Policy_Type__c = candidate;
            }
        }
        if (String.isNotBlank(dto.department)) {
            String dept = capitalize(dto.department);
            if (isActivePicklistValue(VRNA__Policy__c.VRNA__Department__c, dept)) {
                p.VRNA__Department__c = dept;
            }
        }
        p.VRNA__Effective_Date__c = parseDate(dto.effectiveDate);
        p.VRNA__Expiration_Date__c = parseDate(dto.expirationDate);
        if (String.isNotBlank(dto.policyNumber)) {
            p.VRNA__Policy_Number__c = dto.policyNumber;
        }
        p.VRNA__Status__c = String.isNotBlank(dto.status) ? dto.status : 'Submission to Underwriters';
        if (String.isNotBlank(dto.boundDate)) {
            p.VRNA__Date_First_Written__c = parseDate(dto.boundDate);
        }
        if (dto.premium != null && dto.premium.annual != null) {
            p.VRNA__Initial_Premium_Amount__c = dto.premium.annual;
        }
        if (dto.billing != null) {
            if (String.isNotBlank(dto.billing.frequency)) {
                String freq = capitalize(dto.billing.frequency);
                if (isActivePicklistValue(VRNA__Policy__c.VRNA__Billing_Frequency__c, freq)) {
                    p.VRNA__Billing_Frequency__c = freq;
                }
            }
            if (String.isNotBlank(dto.billing.type)) {
                String btype = capitalize(dto.billing.type);
                if (isActivePicklistValue(VRNA__Policy__c.VRNA__Billing_Type__c, btype)) {
                    p.VRNA__Billing_Type__c = btype;
                }
            }
        }
    }

    private static void stripRestrictedPicklists(VRNA__Policy__c p, String msg) {
        if (msg.contains('VRNA__Policy_Type__c')) {
            p.VRNA__Policy_Type__c = null;
        }
        if (msg.contains('VRNA__Department__c')) {
            p.VRNA__Department__c = null;
        }
        if (msg.contains('VRNA__Billing_Frequency__c')) {
            p.VRNA__Billing_Frequency__c = null;
        }
        if (msg.contains('VRNA__Billing_Type__c')) {
            p.VRNA__Billing_Type__c = null;
        }
        if (msg.contains('VRNA__Status__c')) {
            p.VRNA__Status__c = null;
        }
    }

    @TestVisible
    private static Boolean isActivePicklistValue(Schema.SObjectField field, String value) {
        if (String.isBlank(value) || field == null) {
            return false;
        }
        String cacheKey = String.valueOf(field);
        Set<String> values = activeValuesCache.get(cacheKey);
        if (values == null) {
            values = new Set<String>();
            for (Schema.PicklistEntry entry : field.getDescribe().getPicklistValues()) {
                if (entry.isActive()) {
                    values.add(entry.getValue());
                }
            }
            activeValuesCache.put(cacheKey, values);
        }
        return values.contains(value);
    }

    private static List<VRNA__Policy__c> querySelectPolicies(String tail, Map<String, Object> binds) {
        String soql =
            'SELECT Id, Legacy_PolicyId__c, Legacy_AccountId__c, VRNA__Account__c, ' +
            // Schema v2: surface RecordType.DeveloperName and Active_Policy__c
            // so the read DTO is symmetric with the POST request body fields
            // recordType and isActive.
            'RecordTypeId, RecordType.DeveloperName, Active_Policy__c, ' +
            'VRNA__Policy_Number__c, VRNA__Status__c, VRNA__Policy_Type__c, VRNA__Department__c, ' +
            'VRNA__Effective_Date__c, VRNA__Expiration_Date__c, VRNA__Date_First_Written__c, ' +
            'VRNA__Cancellation_Date__c, VRNA__Cancellation_Reason__c, ' +
            'VRNA__Initial_Premium_Amount__c, VRNA__Current_Annual_Premium__c, VRNA__Annualized_Premium__c, VRNA__Target_Premium__c, ' +
            'VRNA__Billing_Frequency__c, VRNA__Billing_Type__c, ' +
            'Payment_Type__c, Pay_Mode__c, Billed_Via_Broker__c, CCV_Policy__c, ' +
            'Renewal_Payment_Confirmed__c, ' +
            'VRNA__Agency__c, VRNA__Branch__c, VRNA__Agency_Code__c, VRNA__House__c, ' +
            'VRNA__Policy_Issuing_State_picklist__c, Limit_Category__c, ' +
            'Old_Producer__c, Agent_of_Record__c, ' +
            // Customer tier lives on the parent Account but feeds the renewal-
            // scoring loyalty modifier (per BRD-W02 §8.2a) — pull it via the
            // existing VRNA__Account__r relationship.
            'VRNA__Account__r.Customer_Tier__c, ' +
            // Server-derived renewal-scoring inputs (BRD-W02 §8.2a). Sourced
            // from existing SF columns plus a one-hop traversal of the prior
            // expired policy — see RI_PolicyReadDTO.fromRecord(...) for the
            // derivation formulas. No new SF picklist creation required.
            'Prior_Policy_Initial_Premium_Amount__c, Cross_Sell__c, Has_Winback_Prospect__c, ' +
            // Renewal-scoring premium traversals: both directions read the
            // originally-bound amount on the related policy. Prior =
            // backward-looking (renewalPriceIncreasePct); SupersededBy =
            // forward-looking (supersededPriceIncreasePct).
            'VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c, ' +
            'VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c, ' +
            'VRNA__Prior_Expired_Policy__r.Carrier_Related_Risk__c, ' +
            'VRNA__Prior_Expired_Policy__r.Claims_Related_Risk__c, ' +
            'VRNA__Primary_Producer__c, VRNA__Primary_Producer__r.Username, VRNA__Primary_Producer__r.Name, VRNA__Primary_Producer__r.Email, VRNA__Primary_Producer__r.Phone, VRNA__Primary_Producer__r.Eightx8_Agent_ID__c, VRNA__Primary_Producer__r.IsActive, ' +
            'VRNA__Account_Manager__c, VRNA__Account_Manager__r.Username, VRNA__Account_Manager__r.Name, VRNA__Account_Manager__r.Email, VRNA__Account_Manager__r.Phone, VRNA__Account_Manager__r.Eightx8_Agent_ID__c, VRNA__Account_Manager__r.IsActive, ' +
            'Customer_Service_Representative__c, Customer_Service_Representative__r.Username, Customer_Service_Representative__r.Name, Customer_Service_Representative__r.Email, Customer_Service_Representative__r.Phone, Customer_Service_Representative__r.Eightx8_Agent_ID__c, Customer_Service_Representative__r.IsActive, ' +
            'VRNA__Sub_Producer__c, VRNA__Sub_Producer__r.Legacy_AccountId__c, VRNA__Sub_Producer__r.Name, ' +
            'VRNA__Billing_Company__c, VRNA__Billing_Company__r.Legacy_AccountId__c, VRNA__Billing_Company__r.Name, ' +
            'VRNA__Issuing_Carrier__c, VRNA__Issuing_Carrier__r.Carrier_Short_Name__c, VRNA__Issuing_Carrier__r.Name, ' +
            'VRNA__Prior_Expired_Policy__c, VRNA__Prior_Expired_Policy__r.Legacy_PolicyId__c, VRNA__Prior_Expired_Policy__r.VRNA__Policy_Number__c, ' +
            'VRNA__Superseded_By__c, VRNA__Superseded_By__r.Legacy_PolicyId__c, VRNA__Superseded_By__r.VRNA__Policy_Number__c, ' +
            // OwnerId is polymorphic (User or Queue/Group); TYPEOF safely traverses the User case.
            // CreatedById is always User but we treat it the same for symmetry.
            'TYPEOF Owner WHEN User THEN Username, Name, Email END, OwnerId, ' +
            'CreatedById, CreatedBy.Username, CreatedBy.Name, CreatedBy.Email, ' +
            'Risk_Address__c, ' +
            'Renewal_Summary__c, Comparison_Summary__c, Policy_Summary__c, ' +
            'Risk_Category__c, ' +
            'Carrier_Related_Risk__c, Claims_Related_Risk__c, Coverage_Related_Risk__c, ' +
            'Documents_Related_Risk__c, Engagement_Related_Risk__c, Payment_Related_Risk__c, ' +
            'People_Related_Risk__c, Risk_Profile_Related_Risk__c, ' +
            'Creation_Source__c, ' +
            'CreatedDate, LastModifiedDate ' +
            'FROM VRNA__Policy__c ' +
            tail;
        return Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
    }

    private static Date parseDate(String iso) {
        if (String.isBlank(iso)) {
            return null;
        }
        try {
            return Date.valueOf(iso);
        } catch (Exception e) {
            return null;
        }
    }

    private static String capitalize(String s) {
        if (String.isBlank(s)) {
            return s;
        }
        return s.substring(0, 1).toUpperCase() + s.substring(1);
    }
}
