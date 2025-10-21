/**
 * @description       : Main entry point for Cancellation Pipeline data extraction
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 08-05-2025
 * @last modified by  : Sumee
 **/

public without sharing class RI_CancellationPipelineExtractor {
    /**
     * @description Retrieves paginated cancellation pipeline data with optional tag filtering and search functionality
     * @param params RI_CancellationPipelineExtractorDto DTO containing all filtering and pagination parameters
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */

    @AuraEnabled
    public static List<VRNA__Policy__c> getCancellationPipelineData(RI_CancellationPipelineExtractorDto params) {
        try {
            return RI_CancellationPipelineQueryService.queryPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets total count of policies matching filter criteria
     * @param params RI_CancellationPipelineExtractorDto DTO containing all filtering parameters
     * @return Integer Total count of matching policies
     */

    @AuraEnabled
    public static Integer getCancellationPipelineCount(RI_CancellationPipelineExtractorDto params) {
        // Count policies using service
        try {
            return RI_CancellationPipelineQueryService.countPolicies(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error counting policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets cancellation pipeline counter data for the counter bar
     * @param params RI_CancellationPipelineExtractorDto DTO containing filtering parameters (optional)
     * @return Map<String, Object> Counter data including saved percentage, policy counts, and premium totals
     */

    @AuraEnabled
    public static Map<String, Object> getCancellationPipelineCounterData(RI_CancellationPipelineExtractorDto params) {
        try {
            return RI_CancellationPipelineQueryService.getCancellationPipelineCounterData(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading counter data: ' + e.getMessage());
        }
    }

    /**
     * @description Sends portal link emails to insured contacts for selected policies
     * @param policyIds List of policy IDs to send portal links for
     * @return RI_BulkActionResult Result object containing success/failure details for each policy
     */
    @AuraEnabled
    public static RI_BulkActionResult sendPortalLinks(List<String> policyIds) {
        try {
            return RI_PolicyPipelineBulkActionService.sendPortalLinks(policyIds);
        } catch (Exception e) {
            throw new AuraHandledException('Error sending portal links: ' + e.getMessage());
        }
    }
}
