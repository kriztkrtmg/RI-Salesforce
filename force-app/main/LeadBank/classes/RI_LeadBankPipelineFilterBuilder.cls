/**
 * @description Utility class for building filter conditions for Lead Bank Pipeline queries
 * @author Renegade AI
 * @group Lead Bank
 */
public class RI_LeadBankPipelineFilterBuilder {
    /**
     * @description Wrapper class for ownership filter parameters
     */
    public class OwnershipFilterParams {
        /** @description Ownership filter value */
        public String ownership { get; set; }
        /** @description Current user ID */
        public Id userId { get; set; }
        /** @description Whether user has admin access */
        public Boolean hasLeadAdminAccess { get; set; }
        /** @description List to add conditions to */
        public List<String> whereClauses { get; set; }
    }
    /**
     * @description Builds the base WHERE clause for Lead Bank pipeline queries
     * Note: Both Lead Bank and Renegade Website policies should show
     * regardless of status changes (Pre-Qualification → Quoting → Proposal → Written Sold)
     * - Renegade Website: Must have Is_Lead_Bank__c = true
     * - Lead Bank: Identified by Creation_Source__c = 'Lead Bank' (no Is_Lead_Bank__c check needed)
     * @return String Base WHERE clause condition
     */
    public static String buildBaseWhereClause() {
        return '(((VRNA__Account__r.VRNA__Referral_Source__c = \'Renegade Website\' ' +
            'AND Is_Lead_Bank__c = true) ' +
            'OR  ( Creation_Source__c = \'Customer Onboarding\' AND VRNA__Account__r.Creation_Source__c = \'Customer Onboarding\' ) ' +
            'OR Creation_Source__c = \'Lead Bank\') ' +
            'AND CCV_Policy__c = false ' +
            'AND (NOT RecordType.DeveloperName LIKE \'%LOB%\'))';
    }

    /**
     * @description Builds record type filter condition based on category
     *
     * Scenarios:
     * - Admin Unassigned: Only Prospective record types (no Written)
     * - Admin Assigned: Prospective + Written (exclude Written from Remarket/renewals)
     * - User Assigned: Only Prospective record types with Pre-Qualification status
     * - User Claimed: Prospective + Written (exclude Written from Remarket/renewals)
     *
     * To exclude Written from Remarket: Written policies must have VRNA__Prior_Expired_Policy__c = null
     * (If Prior_Expired_Policy is not null, it means the policy is a renewal/remarket, not a new lead)
     *
     * @param category Category filter value ('assigned', 'claimed', 'unassigned')
     * @param hasLeadAdminAccess Whether user has admin access
     * @param whereClauses List to add conditions to
     */
    public static void buildRecordTypeCondition(
        String category,
        Boolean hasLeadAdminAccess,
        List<String> whereClauses
    ) {
        // For "unassigned" category or "User Assigned" category: only Prospective record types with Pre-Qualification status
        if (category == 'unassigned' || (category == 'assigned' && !hasLeadAdminAccess)) {
            whereClauses.add(
                'RecordType.DeveloperName LIKE \'Prospective%\' AND VRNA__Status__c IN (\'Pre-Qualification\')'
            );
        } else {
            // For "assigned" (admin) and "claimed" categories: Prospective + Written record types
            // BUT: Exclude Written policies that are renewals/remarkets (have Prior_Expired_Policy)
            // This ensures we only show "new" Written policies from Lead Bank/Renegade Website,
            // not second-term policies that originated from Remarket
            whereClauses.add(
                '(RecordType.DeveloperName LIKE \'Prospective%\' OR ' +
                '(RecordType.DeveloperName LIKE \'Written%\' AND VRNA__Prior_Expired_Policy__c = null))'
            );
        }
    }

    /**
     * @description Builds ownership-based WHERE clauses using wrapper parameters
     * @param params OwnershipFilterParams containing filter details
     */
    private static void buildOwnershipConditions(OwnershipFilterParams params) {
        if (String.isBlank(params.ownership)) {
            // Default behavior based on admin access
            if (params.hasLeadAdminAccess) {
                params.whereClauses.add('Lead_Assigned_To__c = null');
            } else {
                params.whereClauses.add('Lead_Assigned_To__c = :userId');
            }
            return;
        }

        switch on params.ownership {
            when 'assigned' {
                if (params.hasLeadAdminAccess) {
                    params.whereClauses.add('Lead_Assigned_To__c != null');
                } else {
                    params.whereClauses.add('Lead_Assigned_To__c = :userId AND OwnerId != :userId');
                }
            }
            when 'unassigned' {
                params.whereClauses.add('Lead_Assigned_To__c = null');
            }
            when 'claimed' {
                if (params.hasLeadAdminAccess) {
                    params.whereClauses.add('Lead_Assigned_To__c != null AND OwnerId = Lead_Assigned_To__c');
                } else {
                    params.whereClauses.add('Lead_Assigned_To__c = :userId AND OwnerId = :userId');
                }
            }
        }
    }

    /**
     * @description Adds user ownership filter for non-admin users on unassigned views
     * @param ownership Effective ownership value
     * @param hasLeadAdminAccess Whether user has admin access
     * @param whereClauses List to add conditions to
     */
    public static void addUserOwnershipFilter(String ownership, Boolean hasLeadAdminAccess, List<String> whereClauses) {
        if (!hasLeadAdminAccess && ownership == 'unassigned') {
            whereClauses.add('(OwnerId = :userId OR Lead_Assigned_To__c = :userId)');
        }
    }

    /**
     * @description Builds user-specific condition based on category and admin access
     * @param category Category filter value
     * @param hasLeadAdminAccess Whether user has admin access
     * @param whereClauses List to add conditions to
     */
    public static void buildUserCondition(String category, Boolean hasLeadAdminAccess, List<String> whereClauses) {
        Id userId = UserInfo.getUserId();
        if (hasLeadAdminAccess) {
            if (category == 'assigned') {
                whereClauses.add('Lead_Assigned_To__c != null');
            } else if (category == 'unassigned') {
                whereClauses.add('Lead_Assigned_To__c = null');
            }
        } else {
            if (category == 'assigned') {
                whereClauses.add('(Lead_Assigned_To__c = \'' + userId + '\' AND OwnerId != \'' + userId + '\')');
            } else if (category == 'claimed') {
                whereClauses.add('(Lead_Assigned_To__c = \'' + userId + '\' AND OwnerId = \'' + userId + '\')');
            }
        }
    }

    /**
     * @description Builds status filter conditions
     * @param statuses List of status values to filter
     * @param whereClauses List to add conditions to
     */
    public static void buildStatusConditions(List<String> statuses, List<String> whereClauses) {
        if (statuses != null && !statuses.isEmpty()) {
            List<String> quotedStatuses = new List<String>();
            for (String status : statuses) {
                quotedStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            whereClauses.add('VRNA__Status__c IN (' + String.join(quotedStatuses, ',') + ')');
        }
    }

    /**
     * @description Builds effective date filter conditions
     * @param effectiveDateFrom Start date filter (YYYY-MM-DD format)
     * @param effectiveDateTo End date filter (YYYY-MM-DD format)
     * @param whereClauses List to add conditions to
     */
    public static void buildEffectiveDateConditions(
        String effectiveDateFrom,
        String effectiveDateTo,
        List<String> whereClauses
    ) {
        if (String.isNotBlank(effectiveDateFrom)) {
            whereClauses.add('VRNA__Effective_Date__c >= ' + effectiveDateFrom);
        }
        if (String.isNotBlank(effectiveDateTo)) {
            whereClauses.add('VRNA__Effective_Date__c <= ' + effectiveDateTo);
        }
    }

    /**
     * @description Builds added date (CreatedDate) filter conditions
     * @param addedDateFrom Start date filter (YYYY-MM-DD format)
     * @param addedDateTo End date filter (YYYY-MM-DD format)
     * @param whereClauses List to add conditions to
     */
    public static void buildAddedDateConditions(String addedDateFrom, String addedDateTo, List<String> whereClauses) {
        if (String.isNotBlank(addedDateFrom)) {
            whereClauses.add('CreatedDate >= ' + addedDateFrom + 'T00:00:00.000Z');
        }
        if (String.isNotBlank(addedDateTo)) {
            whereClauses.add('CreatedDate <= ' + addedDateTo + 'T23:59:59.999Z');
        }
    }

    /**
     * @description Builds list-based filter conditions (LOB, Risk State, Tag, Status)
     * @param filterValues List of filter values
     * @param fieldName Field API name to filter on
     * @param whereClauses List to add conditions to
     */
    public static void buildListFilterConditions(
        List<String> filterValues,
        String fieldName,
        List<String> whereClauses
    ) {
        if (filterValues != null && !filterValues.isEmpty()) {
            List<String> quotedValues = new List<String>();
            for (String value : filterValues) {
                quotedValues.add('\'' + String.escapeSingleQuotes(value) + '\'');
            }
            whereClauses.add(fieldName + ' IN (' + String.join(quotedValues, ',') + ')');
        }
    }

    /**
     * @description Builds risk state filter condition (checks both Policy and Account fields)
     * @param riskStateFilter List of risk state values
     * @param whereClauses List to add conditions to
     */
    public static void buildRiskStateConditions(List<String> riskStateFilter, List<String> whereClauses) {
        if (riskStateFilter != null && !riskStateFilter.isEmpty()) {
            List<String> quotedRiskStateFilters = new List<String>();
            for (String riskState : riskStateFilter) {
                quotedRiskStateFilters.add('\'' + String.escapeSingleQuotes(riskState) + '\'');
            }
            whereClauses.add(
                '(VRNA__Policy_Issuing_State_picklist__c IN (' +
                    String.join(quotedRiskStateFilters, ',') +
                    ') OR VRNA__Account__r.ShippingStateCode IN (' +
                    String.join(quotedRiskStateFilters, ',') +
                    '))'
            );
        }
    }

    /**
     * @description Builds search term filter condition
     * @param searchTerm Search term to filter by
     * @param whereClauses List to add conditions to
     */
    public static void buildSearchConditions(String searchTerm, List<String> whereClauses) {
        if (String.isNotBlank(searchTerm)) {
            String safeSearchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
            whereClauses.add(
                '(VRNA__Account__r.Name LIKE \'' +
                    safeSearchPattern +
                    '\' OR ' +
                    'VRNA__Account__r.VRNA__Email__c LIKE \'' +
                    safeSearchPattern +
                    '\' OR ' +
                    'VRNA__Account__r.Phone LIKE \'' +
                    safeSearchPattern +
                    '\' OR ' +
                    'VRNA__Account__r.VRNA__Cell_Phone__c LIKE \'' +
                    safeSearchPattern +
                    '\')'
            );
        }
    }

    /**
     * @description Builds all filter conditions from query parameters
     * @param params Query parameters
     * @param category Category filter value
     * @param hasLeadAdminAccess Whether user has admin access
     * @return List<String> List of WHERE clause conditions
     */
    public static List<String> buildAllFilterConditions(
        RI_LeadBankPipelineExtractorDto params,
        String category,
        Boolean hasLeadAdminAccess
    ) {
        List<String> whereClauses = new List<String>();
        Id userId = UserInfo.getUserId();

        // Base filter
        whereClauses.add(buildBaseWhereClause());

        // Record type condition (conditional based on category)
        buildRecordTypeCondition(category, hasLeadAdminAccess, whereClauses);

        // Ownership conditions
        OwnershipFilterParams ownershipParams = new OwnershipFilterParams();
        ownershipParams.ownership = params.ownership;
        ownershipParams.userId = userId;
        ownershipParams.hasLeadAdminAccess = hasLeadAdminAccess;
        ownershipParams.whereClauses = whereClauses;
        // buildOwnershipConditions(ownershipParams);
        buildUserCondition(category, hasLeadAdminAccess, whereClauses);
        // addUserOwnershipFilter(category, hasLeadAdminAccess, whereClauses);

        // Status filters
        buildStatusConditions(params.statuses, whereClauses);
        buildListFilterConditions(params.statusFilter, 'VRNA__Status__c', whereClauses);

        // Date filters
        buildEffectiveDateConditions(params.effectiveDateFromFilter, params.effectiveDateToFilter, whereClauses);
        buildAddedDateConditions(params.addedDateFromFilter, params.addedDateToFilter, whereClauses);

        // List filters
        buildListFilterConditions(params.lobFilter, 'VRNA__Policy_Type__c', whereClauses);
        buildRiskStateConditions(params.riskStateFilter, whereClauses);
        buildListFilterConditions(params.tagFilter, 'Lead_Bank_Tag__c', whereClauses);
        buildListFilterConditions(params.departmentFilter, 'VRNA__Department__c', whereClauses);

        // Search term
        buildSearchConditions(params.searchTerm, whereClauses);

        return whereClauses;
    }
}
