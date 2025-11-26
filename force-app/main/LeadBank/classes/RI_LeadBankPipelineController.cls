/**
 * @description
 *   Controller for Lead Bank Pipeline operations. Provides methods for retrieving pipeline data,
 *   counts, and handling assign/claim actions for Policy records with Creation_Source__c = 'Lead Bank'.
 *   Includes FLS/CRUD checks and supports filtering, pagination, and secure query construction.
 */
public without sharing class RI_LeadBankPipelineController {
    /**
     * @description
     *   Wrapper class for assign lead parameters
     */
    public class AssignLeadParams {
        /** @description Policy ID to assign */
        @AuraEnabled
        public Id policyId { get; set; }
        /** @description User ID to assign the lead to */
        @AuraEnabled
        public Id assignedToUserId { get; set; }
        /** @description Assignment window date */
        @AuraEnabled
        public Date assignWindowDate { get; set; }
        /** @description Type of assignment ('assign' or 're-assign') */
        @AuraEnabled
        public String assignType { get; set; }
    }

    /**
     * @description
     *   Wrapper class for mapping results parameters
     */
    public class MapResultsParams {
        /** @description List of Policy records to map */
        public List<VRNA__Policy__c> records { get; set; }
        /** @description Current user ID */
        public Id currentUserId { get; set; }
        /** @description Whether the user has admin access */
        public Boolean hasAdminAccess { get; set; }
        /** @description Map indicating if accounts have multiple policies */
        public Map<Id, Boolean> accountHasMultiplePolicies { get; set; }
    }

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
        /** @description Effective date from filter */
        @AuraEnabled
        public String effectiveDateFromFilter { get; set; }
        /** @description Effective date to filter */
        @AuraEnabled
        public String effectiveDateToFilter { get; set; }
        /** @description Added date (CreatedDate) from filter */
        @AuraEnabled
        public String addedDateFromFilter { get; set; }
        /** @description Added date (CreatedDate) to filter */
        @AuraEnabled
        public String addedDateToFilter { get; set; }
        /** @description LOB (Policy Type) filter */
        @AuraEnabled
        public List<String> lobFilter { get; set; }
        /** @description Risk State filter */
        @AuraEnabled
        public List<String> riskStateFilter { get; set; }
        /** @description Tag filter */
        @AuraEnabled
        public List<String> tagFilter { get; set; }
        /** @description Status filter (different from statuses - used in more filters) */
        @AuraEnabled
        public List<String> statusFilter { get; set; }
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
    @AuraEnabled
    public static Boolean checkLeadAdminAccess() {
        try {
            // CRUD check before SOQL query
            if (!Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
                return false;
            }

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
     * @param params Query parameters including search term, ownership, statuses, page size, and page number
     * @return List<Map<String, Object>> List of maps representing pipeline records
     */
    @AuraEnabled
    public static List<Map<String, Object>> getLeadBankPipelineData(LeadBankPipelineQueryParams params) {
        if (params == null) {
            throw new AuraHandledException(
                'No parameters provided to getLeadBankPipelineData. Please contact your administrator.'
            );
        }

        RI_LeadBankPipelineQueryService.validatePolicyAccess();

        Integer limitVal = params.pageSize != null && params.pageSize > 0 ? params.pageSize : 25;
        Integer offsetVal = (params.pageNumber != null &&
            params.pageNumber > 0
            ? (params.pageNumber - 1) * limitVal
            : 0);

        List<VRNA__Policy__c> records = RI_LeadBankPipelineQueryService.executePipelineQuery(
            params,
            limitVal,
            offsetVal
        );

        Id currentUserId = UserInfo.getUserId();
        Boolean hasAdminAccess = checkLeadAdminAccess();

        // Get account IDs to check for Bundle Lead (multiple policies per account)
        Set<Id> accountIds = new Set<Id>();
        for (VRNA__Policy__c policy : records) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }

        // Query for accounts with multiple Lead Bank policies (Bundle Lead check)
        RI_LeadBankPipelineQueryService.validatePolicyAccess();
        Map<Id, Boolean> accountHasMultiplePolicies = RI_LeadBankAccountService.getAccountsWithMultiplePolicies(accountIds);

        RI_LeadBankPipelineMappingService.MappingParams mappingParams = new RI_LeadBankPipelineMappingService.MappingParams();
        mappingParams.records = records;
        mappingParams.currentUserId = currentUserId;
        mappingParams.hasAdminAccess = hasAdminAccess;
        mappingParams.accountHasMultiplePolicies = accountHasMultiplePolicies;

        List<Map<String, Object>> mappedResults = RI_LeadBankPipelineMappingService.mapPolicyRecords(mappingParams);
        return mappedResults;
    }

    /**
     * @description
     *   Retrieves counts for various pipeline ownership categories for the current user.
     *   Returns a map with keys: total, assigned, unassigned, claimed.
     * @return Map<String, Integer> Map of ownership counts with keys: total, assigned, unassigned, claimed
     */
    @AuraEnabled
    public static Map<String, Integer> getLeadBankPipelineCounts() {
        RI_LeadBankPipelineQueryService.validatePolicyAccess();

        Id userId = UserInfo.getUserId();
        Map<String, Integer> counts = new Map<String, Integer>{
            'total' => 0,
            'assigned' => 0,
            'unassigned' => 0,
            'claimed' => 0
        };

        Boolean hasLeadAdminAccess = checkLeadAdminAccess();
        String baseWhere = RI_LeadBankPipelineFilterBuilder.buildBaseWhereClause();

        if (hasLeadAdminAccess) {
            Map<String, Integer> adminCounts = RI_LeadBankPipelineCountService.calculateAdminCounts(baseWhere);
            counts.putAll(adminCounts);
        } else {
            Map<String, Integer> userCounts = RI_LeadBankPipelineCountService.calculateUserCounts(baseWhere, userId);
            counts.putAll(userCounts);
        }

        return counts;
    }


    /**
     * @description
     *   Assigns a lead (Policy) to a user by setting Lead_Assigned_To__c field.
     * @param params AssignLeadParams containing assignment details
     * @return Boolean indicating success.
     */
    @AuraEnabled
    public static Boolean assignLead(AssignLeadParams params) {
        if (params == null) {
            throw new AuraHandledException('Assignment parameters are required.');
        }
        return assignLeadInternal(params);
    }

    /**
     * @description
     *   Internal method to assign a lead using wrapper parameters.
     * @param params AssignLeadParams containing assignment details
     * @return Boolean indicating success.
     */
    private static Boolean assignLeadInternal(AssignLeadParams params) {
        RI_LeadBankAssignmentService.validatePolicyUpdateAccess();
        RI_LeadBankAssignmentService.validateLeadAssignedToFieldAccess();

        try {
            VRNA__Policy__c policy = RI_LeadBankAssignmentService.getPolicyForAssignment(params.policyId);
            RI_LeadBankAssignmentService.verifyLeadBankPolicy(policy);

            RI_LeadBankAssignmentService.AssignmentParams assignmentParams = new RI_LeadBankAssignmentService.AssignmentParams();
            assignmentParams.policyId = params.policyId;
            assignmentParams.assignedToUserId = params.assignedToUserId;
            assignmentParams.assignWindowDate = params.assignWindowDate;
            assignmentParams.assignType = params.assignType;
            RI_LeadBankAssignmentService.processAssignment(policy, assignmentParams);

            // Update policy assignment
            if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                throw new AuraHandledException('You do not have permission to update Policy records.');
            }
            policy.Lead_Assigned_To__c = params.assignedToUserId;
            update policy;

            return true;
        } catch (Exception e) {
            throw new AuraHandledException('Error assigning lead: ' + e.getMessage());
        }
    }

    /**
     * @description
     *   Claims a lead (Policy) by updating both Lead_Assigned_To__c and OwnerId to the current user.
     *   Similar to underwriting claimSubmission - changes ownership from original owner to claiming user.
     * @param policyId The Policy ID to claim.
     * @return Boolean indicating success.
     */
    @AuraEnabled
    public static Boolean claimLead(Id policyId) {
        RI_LeadBankAssignmentService.validatePolicyUpdateAccess();
        RI_LeadBankAssignmentService.validateLeadAssignedToFieldAccess();
        RI_LeadBankClaimService.validateOwnerFieldAccess();

        try {
            Id currentUserId = UserInfo.getUserId();
            VRNA__Policy__c policy = RI_LeadBankClaimService.getPolicyForClaim(policyId);

            RI_LeadBankAssignmentService.verifyLeadBankPolicy(policy);
            RI_LeadBankClaimService.verifyLeadAssignedToUser(policy, currentUserId);

            RI_LeadBankClaimService.updatePolicyOwnership(policy, currentUserId);

            return true;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming lead: ' + e.getMessage());
        }
    }
}