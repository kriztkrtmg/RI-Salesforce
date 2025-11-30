/**
 * @description Service class for executing Lead Bank Pipeline queries with proper security
 * @author Lead Bank Team
 * @group Lead Bank
 */
public without sharing class RI_LeadBankPipelineQueryService {
    private static final String POLICY_QUERY_FIELDS =
        'Id, Name, VRNA__Account__c, VRNA__Account__r.Name, ' +
        'VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, VRNA__Account__r.VRNA__Cell_Phone__c, ' +
        'VRNA__Account__r.VRNA__Referral_Source__c, ' +
        'VRNA__Policy_Type__c, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Target_Premium__c, ' +
        'VRNA__Policy_Issuing_State_picklist__c, Lead_Assigned_To__c, Lead_Assigned_To__r.Name, ' +
        'CreatedDate, VRNA__Account__r.ShippingStateCode, OwnerId, Owner.Name, Lead_Bank_Tag__c, LastModifiedDate, ' +
        'Lead_Bank__c, Lead_Bank__r.Assign_Window__c, VRNA__Department__c';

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
    // private static Integer validateLimit(Integer limitVal) {
    //     if (limitVal == null || limitVal <= 0 || limitVal > 10000) {
    //         return 25;
    //     }
    //     return limitVal;
    // }

    // /**
    //  * @description Validates and sanitizes pagination offset value
    //  * @param offsetVal Original offset value
    //  * @return Integer Validated offset value
    //  */
    // private static Integer validateOffset(Integer offsetVal) {
    //     if (offsetVal == null || offsetVal < 0 || offsetVal > 100000) {
    //         return 0;
    //     }
    //     return offsetVal;
    // }

    /**
     * @description Validates and sanitizes pagination values
     * @param limitVal Original limit value
     * @param offsetVal Original offset value
     * @return Map<String, Integer> Map containing validated limit and offset values
     */
    private static Map<String, Integer> validatePagination(Integer limitVal, Integer offsetVal) {
        Integer safeLimit = (limitVal != null && limitVal > 0 && limitVal <= 10000) ? limitVal : 25;
        Integer safeOffset = (offsetVal != null && offsetVal >= 0 && offsetVal <= 100000) ? offsetVal : 0;

        return new Map<String, Integer>{ 'limit' => safeLimit, 'offset' => safeOffset };
    }

    /**
     * @description Builds ORDER BY clause with validation
     * @param sortBy Sort by field
     * @param sortDirection Sort direction
     * @return String Complete ORDER BY clause with validation
     */
    private static String buildOrderByClause(String sortBy, String sortDirection) {
        // Whitelist of allowed sort fields (prevent SOQL injection)
        Set<String> allowedFields = new Set<String>{
            'CreatedDate',
            'VRNA__Effective_Date__c',
            'VRNA__Target_Premium__c'
        };

        // Validate sortBy - use default if invalid
        String validatedField = (String.isNotBlank(sortBy) && allowedFields.contains(sortBy)) ? sortBy : 'CreatedDate';

        // Validate sortDirection - only ASC or DESC allowed
        String validatedDirection = (String.isNotBlank(sortDirection) && sortDirection.toUpperCase() == 'ASC')
            ? 'ASC'
            : 'DESC';

        return ' ORDER BY ' + validatedField + ' ' + validatedDirection;
    }

    /**
     * @description Builds safe query string with validated pagination
     * @param whereClause WHERE clause string (already validated and escaped)
     * @param params Query parameters containing limitSize, offsetSize, sortBy, and sortDirection
     * @return String Complete safe query string
     */
    private static String buildSafeQuery(String whereClause, RI_LeadBankPipelineExtractorDto params) {
        // Validate pagination
        Map<String, Integer> pagination = validatePagination(params.limitSize, params.offsetSize);

        // Build ORDER BY clause with validation
        String orderByClause = buildOrderByClause(params.sortBy, params.sortDirection);

        return 'SELECT ' +
            POLICY_QUERY_FIELDS +
            ' FROM VRNA__Policy__c' +
            whereClause +
            orderByClause +
            ' LIMIT ' +
            pagination.get('limit') +
            ' OFFSET ' +
            pagination.get('offset');
    }
    /**
     * @description Executes count query for pipeline records
     * @param params Query parameters
     * @param category Category filter
     * @param leadAdmin Whether user is a lead admin
     * @return Integer Count of matching records
     */
    public static Integer executePipelineCountQuery(
        RI_LeadBankPipelineExtractorDto params,
        String category,
        Boolean leadAdmin
    ) {
        validatePolicyAccess();

        List<String> whereClauses = RI_LeadBankPipelineFilterBuilder.buildAllFilterConditions(
            params,
            category,
            leadAdmin
        );

        String whereClause = whereClauses.isEmpty() ? '' : ' WHERE ' + String.join(whereClauses, ' AND ');
        String query = buildCountQuery(whereClause);
        logger.info('executePipelineCountQuery query: ' + query);
        logger.saveLog();

        return Database.countQuery(query);
    }

    private static String buildCountQuery(String whereClause) {
        return 'SELECT COUNT() FROM VRNA__Policy__c ' + whereClause;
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
     * @param category Category filter
     * @param leadAdmin Whether user is a lead admin
     * @return List<VRNA__Policy__c> List of policy records
     */
    public static List<VRNA__Policy__c> executePipelineQuery(
        RI_LeadBankPipelineExtractorDto params,
        String category,
        Boolean leadAdmin
    ) {
        validatePolicyAccess();

        List<String> whereClauses = RI_LeadBankPipelineFilterBuilder.buildAllFilterConditions(
            params,
            category,
            leadAdmin
        );

        String whereClause = whereClauses.isEmpty() ? '' : ' WHERE ' + String.join(whereClauses, ' AND ');
        String query = buildSafeQuery(whereClause, params);

        logger.info('executePipelineQuery query: ' + query);
        logger.saveLog();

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
    public static Integer executeUserCountQuery(String baseWhere, Id userId, List<String> additionalConditions) {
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
            return 0;
        }
    }
}