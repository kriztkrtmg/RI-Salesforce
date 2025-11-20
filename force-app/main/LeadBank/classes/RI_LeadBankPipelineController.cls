/**
 * @description
 *   Controller for Lead Bank Pipeline operations. Provides methods for retrieving pipeline data,
 *   counts, and handling assign/claim actions for Policy records with Creation_Source__c = 'Lead Bank'.
 *   Includes FLS/CRUD checks and supports filtering, pagination, and secure query construction.
 */
public with sharing class RI_LeadBankPipelineController {
    /**
     * @description
     *   Query parameter wrapper for pipeline data retrieval. Used for passing filter and pagination options from LWC.
     *   Contains search term, ownership, statuses, page size, and page number.
     */
    public class LeadBankPipelineQueryParams {
        /** @description Search term to filter records by email, name, or phone */
        @AuraEnabled
        public String searchTerm { get; set; }
        /** @description Ownership filter (e.g., 'all', 'assigned', 'unassigned') */
        @AuraEnabled
        public String ownership { get; set; }
        /** @description List of status values to filter records */
        @AuraEnabled
        public List<String> statuses { get; set; }
        /** @description Number of records per page for pagination */
        @AuraEnabled
        public Integer pageSize { get; set; }
        /** @description Current page number for pagination */
        @AuraEnabled
        public Integer pageNumber { get; set; }
    }

    /**
     * @description
     *   Checks if the current user has Lead Admin Access permission.
     * @return Boolean indicating if user has Lead Admin Access.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    @AuraEnabled
    public static Boolean checkLeadAdminAccess() {
        try {
            List<PermissionSetAssignment> assignments = [
                SELECT Id
                FROM PermissionSetAssignment
                WHERE
                    AssigneeId = :UserInfo.getUserId()
                    AND PermissionSet.Name = 'RNG_Lead_Admin_Access'
                    AND IsActive = TRUE
                LIMIT 1
            ];
            return !assignments.isEmpty();
        } catch (Exception e) {
            return false;
        }
    }

    /**
     * @description
     *   Retrieves pipeline data for Policy records with Creation_Source__c = 'Lead Bank' based on provided filters and pagination.
     *   Performs FLS/CRUD checks and returns a list of maps for LWC consumption.
     * @param params Query parameters including search term, ownership, statuses, page size, and page number.
     * @return List of maps representing pipeline records.
     */
    @AuraEnabled
    public static List<Map<String, Object>> getLeadBankPipelineData(LeadBankPipelineQueryParams params) {
        if (params == null) {
            throw new AuraHandledException(
                'No parameters provided to getLeadBankPipelineData. Please contact your administrator.'
            );
        }

        // CRUD check
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }

        Integer limitVal = params.pageSize != null && params.pageSize > 0 ? params.pageSize : 50;
        Integer offsetVal = (params.pageNumber != null &&
            params.pageNumber > 0
            ? (params.pageNumber - 1) * limitVal
            : 0);

        List<VRNA__Policy__c> records = runPipelineQuery(
            params.searchTerm,
            params.ownership,
            params.statuses,
            limitVal,
            offsetVal
        );

        List<Map<String, Object>> mappedResults = mapResults(records);
        return mappedResults;
    }

    /**
     * @description
     *   Retrieves counts for various pipeline ownership categories for the current user.
     *   Returns a map with keys: total, assigned, unassigned.
     * @return Map of ownership counts.
     */
    @AuraEnabled
    public static Map<String, Integer> getLeadBankPipelineCounts() {
        // CRUD check for query
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }

        Id userId = UserInfo.getUserId();
        Map<String, Integer> counts = new Map<String, Integer>{ 'total' => 0, 'assigned' => 0, 'unassigned' => 0 };

        // Check if user has Lead Admin Access
        Boolean hasLeadAdminAccess = checkLeadAdminAccess();

        // Base WHERE clause for Lead Bank policies
        String baseWhere = 'Creation_Source__c = \'Lead Bank\'';

        if (hasLeadAdminAccess) {
            // Lead Admins see counts for ALL Lead Bank policies
            counts.put('total', Database.countQuery('SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere));
            counts.put(
                'assigned',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere + ' AND Lead_Assigned_To__c != null'
                )
            );
            counts.put(
                'unassigned',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere + ' AND Lead_Assigned_To__c = null'
                )
            );
        } else {
            // Regular users see only their assigned leads + unassigned
            counts.put(
                'assigned',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere + ' AND Lead_Assigned_To__c = :userId'
                )
            );
            counts.put(
                'unassigned',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere + ' AND Lead_Assigned_To__c = null'
                )
            );
            counts.put('total', counts.get('assigned') + counts.get('unassigned'));
        }

        return counts;
    }

    /**
     * @description
     *   Runs the main pipeline query for Lead Bank policies.
     *   Handles pagination and uses secure query construction.
     */
    private static List<VRNA__Policy__c> runPipelineQuery(
        String searchTerm,
        String ownership,
        List<String> statuses,
        Integer limitVal,
        Integer offsetVal
    ) {
        List<String> whereClauses = new List<String>();
        Id userId = UserInfo.getUserId();
        Boolean hasLeadAdminAccess = checkLeadAdminAccess();

        // Base filter: Only Lead Bank policies
        whereClauses.add('Creation_Source__c = \'Lead Bank\'');

        // Handle ownership-based filtering
        if (String.isNotBlank(ownership)) {
            addOwnershipWhereClauses(ownership, userId, hasLeadAdminAccess, whereClauses);
        } else {
            // Default behavior based on admin access
            if (hasLeadAdminAccess) {
                // Admins default to unassigned view
                whereClauses.add('Lead_Assigned_To__c = null');
            } else {
                // Regular users default to assigned view
                whereClauses.add('Lead_Assigned_To__c = :userId');
            }
        }

        // Handle status filtering
        if (statuses != null && !statuses.isEmpty()) {
            List<String> quotedStatuses = new List<String>();
            for (String status : statuses) {
                quotedStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            whereClauses.add('VRNA__Status__c IN (' + String.join(quotedStatuses, ',') + ')');
        }

        // Handle search term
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

        String query =
            'SELECT Id, Name, VRNA__Account__c, VRNA__Account__r.Name, ' +
            'VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, VRNA__Account__r.VRNA__Cell_Phone__c, ' +
            'VRNA__Account__r.VRNA__Referral_Source__c, ' +
            'VRNA__Policy_Type__c, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Target_Premium__c, ' +
            'VRNA__Policy_Issuing_State_picklist__c, Lead_Assigned_To__c, Lead_Assigned_To__r.Name, ' +
            'CreatedDate, VRNA__Account__r.ShippingStateCode, OwnerId, Owner.Name ' +
            'FROM VRNA__Policy__c';

        if (!whereClauses.isEmpty()) {
            query += ' WHERE ' + String.join(whereClauses, ' AND ');
        }

        query += ' ORDER BY CreatedDate DESC LIMIT ' + limitVal + ' OFFSET ' + offsetVal;

        return Database.query(query);
    }

    /**
     * @description
     *   Helper method to add ownership-based WHERE clauses
     */
    private static void addOwnershipWhereClauses(
        String ownership,
        Id userId,
        Boolean hasLeadAdminAccess,
        List<String> whereClauses
    ) {
        switch on ownership {
            when 'assigned' {
                if (hasLeadAdminAccess) {
                    // Admins see all assigned leads
                    whereClauses.add('Lead_Assigned_To__c != null');
                } else {
                    // Regular users see only their assigned leads
                    whereClauses.add('Lead_Assigned_To__c = :userId');
                }
            }
            when 'unassigned' {
                // Both admins and regular users see unassigned leads
                whereClauses.add('Lead_Assigned_To__c = null');
            }
            when 'unclaimed' {
                // For producers, "unclaimed" is the same as "unassigned" (available to claim)
                whereClauses.add('Lead_Assigned_To__c = null');
            }
        }
    }

    /**
     * @description
     *   Maps Policy records to maps for LWC consumption
     */
    private static List<Map<String, Object>> mapResults(List<VRNA__Policy__c> records) {
        List<Map<String, Object>> results = new List<Map<String, Object>>();

        for (VRNA__Policy__c policy : records) {
            Map<String, Object> recordMap = new Map<String, Object>{
                'Id' => policy.Id,
                'Name' => policy.Name,
                'accountName' => policy.VRNA__Account__r?.Name,
                'accountId' => policy.VRNA__Account__c,
                'email' => policy.VRNA__Account__r?.VRNA__Email__c,
                'phone' => policy.VRNA__Account__r?.Phone ?? policy.VRNA__Account__r?.VRNA__Cell_Phone__c,
                'policyType' => policy.VRNA__Policy_Type__c,
                'Status__c' => policy.VRNA__Status__c,
                'Effective_Date__c' => policy.VRNA__Effective_Date__c,
                'targetPremium' => policy.VRNA__Target_Premium__c,
                'riskState' => policy.VRNA__Policy_Issuing_State_picklist__c ??
                    policy.VRNA__Account__r?.ShippingStateCode,
                'assignedTo' => policy.Lead_Assigned_To__c,
                'assignedToName' => policy.Lead_Assigned_To__r?.Name,
                'ReferralSource' => policy.VRNA__Account__r?.VRNA__Referral_Source__c,
                'ownerName' => policy.Owner?.Name,
                'createdDate' => policy.CreatedDate
            };
            results.add(recordMap);
        }

        return results;
    }
}
