/**
 * @description       : Main entry point for Policy Pipeline data extraction
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 06-02-2025
 * @last modified by  : Sankalpa KC
 **/
public without sharing class RI_PolicyPipelineExtractor {
    /**
     * @description Retrieves paginated policy pipeline data with optional tag filtering and search functionality
     * @param params RI_PolicyPipelineExtractorDto DTO containing all filtering and pagination parameters
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    @AuraEnabled
    public static List<VRNA__Policy__c> getPolicyPipelineData(RI_PolicyPipelineExtractorDto params) {
        try {
            return RI_PolicyPipelineQueryService.queryPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets total count of policies matching filter criteria
     * @param params RI_PolicyPipelineCountDto DTO containing all filtering parameters
     * @return Integer Total count of matching policies
     */
    @AuraEnabled
    public static Integer getPolicyPipelineCount(RI_PolicyPipelineExtractorDto params) {
        // Count policies using service
        try {
            return RI_PolicyPipelineQueryService.countPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error counting policies: ' + e.getMessage());
        }
    }

    /**
     * @description Creates follow up tasks for the given policies
     * @param requestDto RI_FollowUpTaskDto DTO containing all follow up task details
     */
    @AuraEnabled
    public static void createFollowUp(RI_FollowUpTaskDto requestDto) {
        try {
            validateFollowUpRequest(requestDto);
            RI_PolicyPipelineBulkActionService.createFollowUpTasks(requestDto);
        } catch (Exception e) {
            throw new AuraHandledException('Error creating follow up: ' + e.getMessage());
        }
    }

    /**
     * @description Marks policies as lost
     * @param requestDto RI_MarkAsLostDto DTO containing all mark as lost details
     */
    @AuraEnabled
    public static void markAsLost(List<RI_MarkAsLostDto> requestDto) {
        try {
            RI_PolicyPipelineBulkActionService.markAsLost(requestDto);
        } catch (Exception e) {
            throw new AuraHandledException('Error marking policies as lost: ' + e.getMessage());
        }
    }

    /**
     * @description Retrieves total opportunity data including counts and premium values
     * @return Map<String, Object> Map containing total opportunity statistics
     */
     @AuraEnabled
     public static Map<String, Object> getTotalOpportunityData() {
         try {
             return RI_PolicyPipelineQueryService.getTotalOpportunityData();
         } catch (Exception e) {
             throw new AuraHandledException('Error getting total opportunity data: ' + e.getMessage());
         }
     }

    /**
     * @description Validates the follow up request
     * @param requestDto RI_FollowUpTaskDto DTO containing all follow up task details
     */
    private static void validateFollowUpRequest(RI_FollowUpTaskDto requestDto) {
        if (String.isBlank(requestDto.subject)) {
            throw new HandledException('Subject is required');
        }

        if (String.isBlank(requestDto.followUpDate)) {
            throw new HandledException('Follow up date is required');
        }

        if (String.isBlank(requestDto.priority)) {
            throw new HandledException('Priority is required');
        }
        if (requestDto.policyIds == null || requestDto.policyIds.isEmpty()) {
            throw new HandledException('At least one policy is required');
        }
    }
}
