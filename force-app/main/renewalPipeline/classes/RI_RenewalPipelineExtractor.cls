/**
 * @description       : Main entry point for Renewal Pipeline data extraction
 * @author            : Sumee
 * @group             :
 * @last modified on  : 05-06-2025
 * @last modified by  : Sumee
 **/
public without sharing class RI_RenewalPipelineExtractor {
    private static final Set<String> VALID_FILTER_CATEGORIES = new Set<String>{
        'Stage',
        'Tag',
        'Risk Flag',
        'Risk Category'
    };

    /**
     * @description Retrieves paginated renewal pipeline data with optional renewal tag filtering and search functionality
     * @param params RI_RenewalPipelineExtractorDto DTO containing all filtering and pagination parameters
     * @return List<VRNA__Policy__c> List of filtered and ordered renewal policies
     */
    @AuraEnabled
    public static List<VRNA__Policy__c> getRenewalPipelineData(RI_RenewalPipelineExtractorDto params) {
        try {
            return RI_RenewalPipelineQueryService.queryRenewals(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error loading renewal policies: ' + e.getMessage());
        }
    }

    /**
     * @description Gets total count of renewal policies matching filter criteria
     * @param params RI_RenewalPipelineExtractorDto DTO containing all filtering parameters
     * @return Integer Total count of matching renewal policies
     */
    @AuraEnabled
    public static Integer getRenewalPipelineCount(RI_RenewalPipelineExtractorDto params) {
        try {
            return RI_RenewalPipelineQueryService.countRenewals(params);
        } catch (Exception e) {
            throw new AuraHandledException('Error counting renewal policies: ' + e.getMessage());
        }
    }
}
