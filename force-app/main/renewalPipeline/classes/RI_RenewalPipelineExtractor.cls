/**
 * @description       : Main entry point for Renewal Pipeline data extraction
 * @author            : Sumee
 * @group             :
 * @last modified on  : 05-06-2025
 * @last modified by  : Sumee
 **/
public without sharing class RI_RenewalPipelineExtractor {
    /**
     * @description Retrieves paginated renewal pipeline data with optional renewal tag filtering and search functionality
     * @param params RI_RenewalPipelineExtractorDto DTO containing all filtering and pagination parameters
     * @param category String category of the renewal pipeline data to fetch
     * @return List<VRNA__Policy__c> List of filtered and ordered renewal policies
     */
    @AuraEnabled
    public static List<VRNA__Policy__c> getRenewalPipelineData(RI_RenewalPipelineExtractorDto params, String category) {
        try {
            return RI_RenewalPipelineQueryService.queryRenewals(params, category);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading renewal policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets total count of renewal policies matching filter criteria
     * @param params RI_RenewalPipelineExtractorDto DTO containing all filtering parameters
     * @param category String category of the renewal pipeline data to fetch
     * @return Integer Total count of matching renewal policies
     */
    @AuraEnabled
    public static Integer getRenewalPipelineCount(RI_RenewalPipelineExtractorDto params, String category) {
        try {
            return RI_RenewalPipelineQueryService.countRenewals(params, category);
        } catch (Exception e) {
            throw new AuraHandledException('Error counting renewal policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets renewal pipeline counter data for the counter bar
     * @param params RI_RenewalPipelineExtractorDto DTO containing filtering parameters (optional)
     * @return Map<String, Object> Counter data including saved percentage, expiring data, and stage counts
     */
    @AuraEnabled
    public static Map<String, Object> getRenewalPipelineCounterData(RI_RenewalPipelineExtractorDto params) {
        try {
            return RI_RenewalPipelineQueryService.getRenewalPipelineCounterData(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading renewal pipeline counter data: ' + e.getMessage());
        }
    }

    /**
     * @description Sends portal link emails to insured contacts for selected renewal policies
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
