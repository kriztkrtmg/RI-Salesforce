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
     *   Checks if the current user has Lead Admin Access permission.
     * @return Boolean indicating if user has Lead Admin Access.
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Boolean checkLeadAdminAccess() {
        List<PermissionSetAssignment> assignments = [
            SELECT Id
            FROM PermissionSetAssignment
            WHERE
                AssigneeId = :UserInfo.getUserId()
                AND PermissionSet.Name = 'RNG_Lead_Admin_Access'
                AND IsActive = TRUE
        ];
        return assignments != null && !assignments.isEmpty();
    }

    /**
     * @description
     *   Retrieves pipeline data for Policy records with Creation_Source__c = 'Lead Bank' based on provided filters and pagination.
     *   Performs FLS/CRUD checks and returns Policy records for LWC to transform.
     * @param params Query parameters including search term, ownership, statuses, page size, and page number
     * @param category Category filter value
     * @param leadAdmin Whether user is a lead admin
     * @return List<VRNA__Policy__c> List of Policy records (LWC will handle transformation)
     */
    @AuraEnabled
    public static List<VRNA__Policy__c> getLeadBankPipelineData(
        RI_LeadBankPipelineExtractorDto params,
        String category,
        Boolean leadAdmin
    ) {
        try {
            return getLeadBankPipelineDataInternal(params, category, leadAdmin);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description REST-safe internal method for pipeline data retrieval
     */
    public static List<VRNA__Policy__c> getLeadBankPipelineDataInternal(
        RI_LeadBankPipelineExtractorDto params,
        String category,
        Boolean leadAdmin
    ) {
        if (params == null) {
            throw new RI_ServiceException(
                'No parameters provided to getLeadBankPipelineData. Please contact your administrator.'
            );
        }

        RI_LeadBankPipelineQueryService.validatePolicyAccess();

        List<VRNA__Policy__c> records = RI_LeadBankPipelineQueryService.executePipelineQuery(
            params,
            category,
            leadAdmin
        );

        // Lead_Bank_Tag__c formula field will be included in the query automatically
        return records;
    }

    /**
     * @description
     *   Retrieves counts for various pipeline ownership categories for the current user.
     *   Returns a map with keys: total, assigned, unassigned, claimed.
     * @param params Query parameters including search term, ownership, statuses, page size, and page number
     * @param category Category filter value
     * @param leadAdmin Whether user is a lead admin
     * @return Integer Count of matching records
     */
    @AuraEnabled
    public static Integer getLeadBankPipelineCounts(
        RI_LeadBankPipelineExtractorDto params,
        String category,
        Boolean leadAdmin
    ) {
        try {
            return getLeadBankPipelineCountsInternal(params, category, leadAdmin);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description REST-safe internal method for pipeline count retrieval
     */
    public static Integer getLeadBankPipelineCountsInternal(
        RI_LeadBankPipelineExtractorDto params,
        String category,
        Boolean leadAdmin
    ) {
        RI_LeadBankPipelineQueryService.validatePolicyAccess();

        Integer totalCount = RI_LeadBankPipelineQueryService.executePipelineCountQuery(params, category, leadAdmin);
        return totalCount;
    }

    /**
     * @description
     *   Assigns a lead (Policy) to a user by setting Lead_Assigned_To__c field.
     * @param params AssignLeadParams containing assignment details
     * @return Boolean indicating success.
     */
    @AuraEnabled
    public static Boolean assignLead(AssignLeadParams params) {
        try {
            return assignLeadInternal(params);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description
     *   REST-safe internal method to assign a lead using wrapper parameters.
     * @param params AssignLeadParams containing assignment details
     * @return Boolean indicating success.
     */
    public static Boolean assignLeadInternal(AssignLeadParams params) {
        if (params == null) {
            throw new RI_ServiceException('Assignment parameters are required.');
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new RI_ServiceException('You do not have permission to update Policy records.');
        }

        RI_LeadBankAssignmentService.validatePolicyUpdateAccess();
        RI_LeadBankAssignmentService.validateLeadAssignedToFieldAccess();

        try {
            VRNA__Policy__c policy = RI_LeadBankAssignmentService.getPolicyForAssignment(params.policyId);

            RI_LeadBankAssignmentService.AssignmentParams assignmentParams = new RI_LeadBankAssignmentService.AssignmentParams();
            assignmentParams.policyId = params.policyId;
            assignmentParams.assignedToUserId = params.assignedToUserId;
            assignmentParams.assignWindowDate = params.assignWindowDate;
            assignmentParams.assignType = params.assignType;
            RI_LeadBankAssignmentService.processAssignment(policy, assignmentParams);

            // Update policy assignment
            policy.Lead_Assigned_To__c = params.assignedToUserId;
            update policy;

            return true;
        } catch (RI_ServiceException e) {
            throw e;
        } catch (Exception e) {
            throw new RI_ServiceException('Error assigning lead: ' + e.getMessage());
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
        try {
            return claimLeadInternal(policyId);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description REST-safe internal method for claiming a lead
     */
    public static Boolean claimLeadInternal(Id policyId) {
        RI_LeadBankAssignmentService.validatePolicyUpdateAccess();
        RI_LeadBankAssignmentService.validateLeadAssignedToFieldAccess();
        RI_LeadBankClaimService.validateOwnerFieldAccess();

        try {
            Id currentUserId = UserInfo.getUserId();
            VRNA__Policy__c policy = RI_LeadBankClaimService.getPolicyForClaim(policyId);

            RI_LeadBankClaimService.verifyLeadAssignedToUser(policy, currentUserId);

            RI_LeadBankClaimService.updatePolicyOwnership(policy, currentUserId);

            // CAP submission status sync: mirror SF "claim" into the link row so
            // an outbound callback fires. Non-CAP policies have no link row and
            // throw AuraHandledException — swallow that, log everything else.
            try {
                RI_SubmissionStatusSyncService.recordTransition(policyId, 'Claimed');
            } catch (AuraHandledException ahe) {
                // policy isn't CAP-originated — no link row exists. Non-fatal.
                System.debug(LoggingLevel.WARN, 'recordTransition skipped: ' + ahe.getMessage());
            } catch (Exception ex) {
                System.debug(LoggingLevel.ERROR, 'recordTransition failed: ' + ex.getMessage());
            }

            return true;
        } catch (RI_ServiceException e) {
            throw e;
        } catch (Exception e) {
            throw new RI_ServiceException('Error claiming lead: ' + e.getMessage());
        }
    }
}
