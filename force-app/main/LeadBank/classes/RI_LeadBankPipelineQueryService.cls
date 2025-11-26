/**
 * @description Service class for executing Lead Bank Pipeline queries with proper security
 * @author Renegade AI
 * @group Lead Bank
 */
public without sharing class RI_LeadBankPipelineQueryService {
    private static final String POLICY_QUERY_FIELDS =
        'Id, Name, VRNA__Account__c, VRNA__Account__r.Name, ' +
        'VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, VRNA__Account__r.VRNA__Cell_Phone__c, ' +
        'VRNA__Account__r.VRNA__Referral_Source__c, ' +
        'VRNA__Policy_Type__c, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Target_Premium__c, ' +
        'VRNA__Policy_Issuing_State_picklist__c, Lead_Assigned_To__c, Lead_Assigned_To__r.Name, ' +
        'CreatedDate, VRNA__Account__r.ShippingStateCode, OwnerId, Owner.Name, Tag__c, LastModifiedDate, ' +
        'Lead_Bank__r.Assign_Window__c, VRNA__Department__c';

    /**
     * @description Validates CRUD access to Policy object
     */
    public static void validatePolicyAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }
    }

    /**
     * @description Validates and sanitizes pagination limit value
     * @param limitVal Original limit value
     * @return Integer Validated limit value
     */
    private static Integer validateLimit(Integer limitVal) {
        if (limitVal == null || limitVal <= 0 || limitVal > 10000) {
            return 25;
        }
        return limitVal;
    }

    /**
     * @description Validates and sanitizes pagination offset value
     * @param offsetVal Original offset value
     * @return Integer Validated offset value
     */
    private static Integer validateOffset(Integer offsetVal) {
        if (offsetVal == null || offsetVal < 0 || offsetVal > 100000) {
            return 0;
        }
        return offsetVal;
    }

    /**
     * @description Builds safe query string with validated pagination
     * @param whereClause WHERE clause string (already validated and escaped)
     * @param limitVal Validated limit value
     * @param offsetVal Validated offset value
     * @return String Complete safe query string
     */
    private static String buildSafeQuery(String whereClause, Integer limitVal, Integer offsetVal) {
        Integer safeLimit = validateLimit(limitVal);
        Integer safeOffset = validateOffset(offsetVal);
        String limitStr = String.valueOf(safeLimit);
        String offsetStr = String.valueOf(safeOffset);
        return 'SELECT ' + POLICY_QUERY_FIELDS + ' FROM VRNA__Policy__c' +
            whereClause +
            ' ORDER BY CreatedDate DESC LIMIT ' + limitStr + ' OFFSET ' + offsetStr;
    }

    /**
     * @description Builds safe count query string
     * @param whereClause WHERE clause string (already validated and escaped)
     * @return String Complete safe count query string
     */
    private static String buildSafeCountQuery(String whereClause) {
        return 'SELECT COUNT() FROM VRNA__Policy__c WHERE ' + whereClause;
    }

    /**
     * @description Executes the main pipeline query
     * @param params Query parameters
     * @param limitVal Query limit (validated integer)
     * @param offsetVal Query offset (validated integer)
     * @return List<VRNA__Policy__c> List of policy records
     */
    public static List<VRNA__Policy__c> executePipelineQuery(
        RI_LeadBankPipelineController.LeadBankPipelineQueryParams params,
        Integer limitVal,
        Integer offsetVal
    ) {
        validatePolicyAccess();

        Id userId = UserInfo.getUserId();
        Boolean hasLeadAdminAccess = RI_LeadBankPipelineController.checkLeadAdminAccess();

        List<String> whereClauses = RI_LeadBankPipelineFilterBuilder.buildAllFilterConditions(
            params,
            userId,
            hasLeadAdminAccess
        );

        String whereClause = whereClauses.isEmpty() ? '' : ' WHERE ' + String.join(whereClauses, ' AND ');
        String query = buildSafeQuery(whereClause, limitVal, offsetVal);

        return Database.query(query);
    }

    /**
     * @description Builds and executes count query for admin users
     * @param baseWhere Base WHERE clause (static, safe string - already validated)
     * @param additionalCondition Additional condition to append (static, safe string - already validated)
     * @return Integer Count of records
     */
    public static Integer executeAdminCountQuery(String baseWhere, String additionalCondition) {
        validatePolicyAccess();
        List<String> conditions = new List<String>{ baseWhere };
        if (String.isNotBlank(additionalCondition)) {
            conditions.add(additionalCondition);
        }
        String whereClause = String.join(conditions, ' AND ');
        String query = buildSafeCountQuery(whereClause);
        try {
            return Database.countQuery(query);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in executeAdminCountQuery: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Query: ' + query);
            return 0;
        }
    }

    /**
     * @description Builds and executes count query for regular users
     * @param baseWhere Base WHERE clause (static, safe string - already validated)
     * @param userId User ID (safe - comes from UserInfo.getUserId())
     * @param additionalConditions Additional conditions with :userId placeholder (static strings - already validated)
     * @return Integer Count of records
     */
    public static Integer executeUserCountQuery(
        String baseWhere,
        Id userId,
        List<String> additionalConditions
    ) {
        validatePolicyAccess();
        List<String> conditions = new List<String>{ baseWhere };
        if (additionalConditions != null && !additionalConditions.isEmpty()) {
            // Replace :userId bind variable with actual userId value
            // Database.query() with dynamic SOQL doesn't support bind variables
            String userIdStr = '\'' + String.escapeSingleQuotes(String.valueOf(userId)) + '\'';
            for (String condition : additionalConditions) {
                // Replace all occurrences of :userId in the condition
                String replacedCondition = condition.replace(':userId', userIdStr);
                conditions.add(replacedCondition);
            }
        }
        String whereClause = String.join(conditions, ' AND ');
        String query = buildSafeCountQuery(whereClause);
        try {
            return Database.countQuery(query);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in executeUserCountQuery: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Query: ' + query);
            return 0;
        }
    }
}