/**
 * @description Read-only service backing the Sub-Producer REST mirror.
 *              Sub-producer = a User joined to an Agency__c via Agency_Member__c.
 *              External callers identify a sub-producer by the User's Username.
 *              Salesforce Ids (User, Agency, Account) are not exposed.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_SubProducerService {
    @TestVisible
    private static final Integer DEFAULT_LIMIT = 50;
    @TestVisible
    private static final Integer MAX_LIMIT = 200;

    public static List<Agency_Member__c> read(String username) {
        if (String.isBlank(username)) {
            throw new RI_MissingParamException('username is required');
        }
        String trimmed = username.trim();
        // Sub-producers are keyed on the linked User's Username. Also accept the
        // platform internal id (User Id) as a fallback.
        String whereClause = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? 'WHERE (User__c = :username OR User__r.Username = :username)'
            : 'WHERE User__r.Username = :username';
        List<Agency_Member__c> found = querySelect(whereClause, new Map<String, Object>{ 'username' => trimmed });
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Sub-Producer matches username=' + username);
        }
        return found;
    }

    public static Map<String, Object> findAll(
        Integer queryLimit,
        Integer queryOffset,
        String externalAgencyId,
        Boolean activeOnly
    ) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>{ 'User__c != NULL' };
        Map<String, Object> binds = new Map<String, Object>();
        if (String.isNotBlank(externalAgencyId)) {
            wheres.add('Agency__r.External_Agency_Id__c = :externalAgencyId');
            binds.put('externalAgencyId', externalAgencyId);
        }
        if (activeOnly == true) {
            wheres.add('Active_Status__c = \'Active\'');
        }
        String whereClause = 'WHERE ' + String.join(wheres, ' AND ');

        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);
        List<Agency_Member__c> items = querySelect(
            whereClause + ' ORDER BY LastModifiedDate DESC LIMIT :queryLimit OFFSET :queryOffset',
            binds
        );
        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM Agency_Member__c ' + whereClause,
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

    @TestVisible
    private static Integer clampLimit(Integer requested) {
        if (requested == null || requested <= 0) {
            return DEFAULT_LIMIT;
        }
        return requested > MAX_LIMIT ? MAX_LIMIT : requested;
    }

    private static List<Agency_Member__c> querySelect(String tail, Map<String, Object> binds) {
        String soql =
            'SELECT Id, Active_Status__c, Agency_Member_Role__c, ' +
            'Primary_Producer__c, Primary_Producer__r.Username, ' +
            'Onboarding_Date__c, Offboarding_Date__c, ' +
            'User__c, User__r.Username, User__r.FirstName, User__r.LastName, User__r.Name, ' +
            'User__r.Email, User__r.Phone, User__r.MobilePhone, User__r.IsActive, User__r.Title, ' +
            'Agency__c, Agency__r.Name, Agency__r.External_Agency_Id__c, Agency__r.Agency_Status__c, ' +
            'Employee_Record_Account__c, Employee_Record_Account__r.VRNA__Vendor_Type__c, ' +
            'CreatedDate, LastModifiedDate ' +
            'FROM Agency_Member__c ' +
            tail;
        return Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
    }
}
