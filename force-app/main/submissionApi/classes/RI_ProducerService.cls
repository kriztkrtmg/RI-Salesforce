/**
 * @description Read-only service backing the Producer REST mirror.
 *              Producer = User where VRNA__Producer__c = true. External
 *              callers identify a producer by Username (unique on User).
 *              Salesforce User Ids are not exposed.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_ProducerService {
    @TestVisible
    private static final Integer DEFAULT_LIMIT = 50;
    @TestVisible
    private static final Integer MAX_LIMIT = 200;

    public static User read(String username) {
        if (String.isBlank(username)) {
            throw new RI_MissingParamException('username is required');
        }
        String trimmed = username.trim();
        // Producers are keyed on Username. Also accept the platform internal
        // id as a fallback so integrators can resolve a User by either form.
        String whereClause = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? 'WHERE (Id = :username OR Username = :username) AND VRNA__Producer__c = true LIMIT 1'
            : 'WHERE Username = :username AND VRNA__Producer__c = true LIMIT 1';
        List<User> found = querySelect(whereClause, new Map<String, Object>{ 'username' => trimmed });
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Producer matches username=' + username);
        }
        return found[0];
    }

    public static Map<String, Object> findAll(Integer queryLimit, Integer queryOffset, Boolean activeOnly) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>{ 'VRNA__Producer__c = true' };
        Map<String, Object> binds = new Map<String, Object>();
        if (activeOnly == true) {
            wheres.add('IsActive = true');
        }
        String whereClause = 'WHERE ' + String.join(wheres, ' AND ');

        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);
        List<User> items = querySelect(
            whereClause + ' ORDER BY LastModifiedDate DESC LIMIT :queryLimit OFFSET :queryOffset',
            binds
        );
        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM User ' + whereClause,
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

    private static List<User> querySelect(String tail, Map<String, Object> binds) {
        String soql =
            'SELECT Id, Username, FirstName, LastName, Name, Email, Phone, MobilePhone, ' +
            'IsActive, Title, Department, ' +
            'VRNA__Producer__c, ' +
            'CreatedDate, LastModifiedDate ' +
            'FROM User ' +
            tail;
        return Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
    }
}
