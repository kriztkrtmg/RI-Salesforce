/**
 * @description       : Main entry point for Policy Pipeline data extraction 
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-02-2025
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
     * @description Gets total count of policies matching filter criteria and optional search string
     * @param tagFilter String tag filter to apply
     * @param searchTerm String search term to filter by
     * @return Integer Total count of matching policies
     */
    @AuraEnabled
    public static Integer getPolicyPipelineCount(String tagFilter, String searchTerm) {
        // Count policies using service
        try{
        return RI_PolicyPipelineQueryService.countPolicies(tagFilter, searchTerm);
        }catch(Exception e){
            throw new AuraHandledException('Error counting policies: ' + e.getMessage());
        }
    }
}
