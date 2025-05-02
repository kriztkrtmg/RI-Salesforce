/**
 * @description       : Main entry point for Policy Pipeline data extraction 
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 05-02-2025
 * @last modified by  : Sankalpa KC
**/
public class RI_PolicyPipelineExtractor {
    /**
     * @description Retrieves paginated policy pipeline data with optional tag filtering and search functionality
     * @param params RI_PolicyPipelineExtractorDto DTO containing all filtering and pagination parameters
     * @return List<VRNA__Policy__c> List of filtered and ordered policies
     */
    @AuraEnabled
    public static List<VRNA__Policy__c> getPolicyPipelineData(RI_PolicyPipelineExtractorDto params) {
        // Query and process policies using service
        return RI_PolicyPipelineQueryService.queryPolicies(params);
    }
    
    /**
     * @description Gets total count of policies matching filter criteria and optional search string
     * @param params RI_PolicyPipelineExtractorDto DTO containing all filtering parameters
     * @return Integer Total count of matching policies
     */
    @AuraEnabled
    public static Integer getPolicyPipelineCount(RI_PolicyPipelineExtractorDto params) {
        // Count policies using service
        return RI_PolicyPipelineQueryService.countPolicies(params);
    }
}
