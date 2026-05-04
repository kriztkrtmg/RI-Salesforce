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
        'trucking' => 'Truckers'
    };

    private static Map<String, Set<String>> activeValuesCache = new Map<String, Set<String>>();

    /**
     * @description Synchronous Policy create. Body is the submission-style PolicyDTO.
     *              Conflicts on Legacy_PolicyId__c return 409.
     */
    public static VRNA__Policy__c create(String accountLegacyId, RI_SubmissionPolicyDTO.PolicyDTO dto) {
        if (dto == null) {
            throw new RI_MissingParamException('Request body is required');
        }
        if (String.isBlank(accountLegacyId)) {
            throw new RI_MissingParamException('accountLegacyId is required');
        }
        if (String.isBlank(dto.legacyPolicyId)) {
            throw new RI_MissingParamException('policy.legacyPolicyId is required');
        }
        if (String.isBlank(dto.lineOfBusiness)) {
            throw new RI_MissingParamException('policy.lineOfBusiness is required');
        }
        if (existsByLegacyId(dto.legacyPolicyId)) {
            throw new RI_ConflictException('Policy already exists with legacyPolicyId=' + dto.legacyPolicyId);
        }
        Id accountId = resolveAccountId(accountLegacyId);

        VRNA__Policy__c p = new VRNA__Policy__c();
        p.Legacy_PolicyId__c = dto.legacyPolicyId;
        p.Legacy_AccountId__c = accountLegacyId;
        p.VRNA__Account__c = accountId;
        p.Creation_Source__c = RI_SubmissionIngestService.POLICY_CREATION_SOURCE;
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
        return p;
    }

    public static VRNA__Policy__c read(String legacyPolicyId) {
        if (String.isBlank(legacyPolicyId)) {
            throw new RI_MissingParamException('legacyPolicyId is required');
        }
        List<VRNA__Policy__c> found = querySelectPolicies(
            'WHERE Legacy_PolicyId__c = :legacyPolicyId LIMIT 1',
            new Map<String, Object>{ 'legacyPolicyId' => legacyPolicyId }
        );
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Policy matches legacyPolicyId=' + legacyPolicyId);
        }
        return found[0];
    }

    public static Map<String, Object> findAll(
        Integer queryLimit,
        Integer queryOffset,
        String accountLegacyId,
        String status,
        String lineOfBusiness
    ) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>{ 'Legacy_PolicyId__c != NULL' };
        Map<String, Object> binds = new Map<String, Object>();
        if (String.isNotBlank(accountLegacyId)) {
            wheres.add('Legacy_AccountId__c = :accountLegacyId');
            binds.put('accountLegacyId', accountLegacyId);
        }
        if (String.isNotBlank(status)) {
            wheres.add('VRNA__Status__c = :status');
            binds.put('status', status);
        }
        if (String.isNotBlank(lineOfBusiness)) {
            String mapped = LOB_TO_VRNA_TYPE.get(lineOfBusiness.toLowerCase());
            String lobValue = mapped == null ? lineOfBusiness : mapped;
            wheres.add('VRNA__Policy_Type__c = :lobValue');
            binds.put('lobValue', lobValue);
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
    public static VRNA__Policy__c softDelete(String legacyPolicyId) {
        VRNA__Policy__c p = read(legacyPolicyId);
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

    private static Boolean existsByLegacyId(String legacyPolicyId) {
        return ![SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = :legacyPolicyId LIMIT 1].isEmpty();
    }

    private static Id resolveAccountId(String legacyAccountId) {
        List<Account> found = [SELECT Id FROM Account WHERE Legacy_AccountId__c = :legacyAccountId LIMIT 1];
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Account matches legacyAccountId=' + legacyAccountId);
        }
        return found[0].Id;
    }

    private static void applyPolicyFields(VRNA__Policy__c p, RI_SubmissionPolicyDTO.PolicyDTO dto) {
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
            'VRNA__Policy_Number__c, VRNA__Status__c, VRNA__Policy_Type__c, VRNA__Department__c, ' +
            'VRNA__Effective_Date__c, VRNA__Expiration_Date__c, VRNA__Date_First_Written__c, ' +
            'VRNA__Initial_Premium_Amount__c, VRNA__Billing_Frequency__c, VRNA__Billing_Type__c, ' +
            'VRNA__Primary_Producer__c, Submission_Id__c, Creation_Source__c, ' +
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
