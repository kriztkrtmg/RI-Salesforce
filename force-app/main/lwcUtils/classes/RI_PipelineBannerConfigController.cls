/**
 * @description Controller for pipeline info banner configuration.
 *              Fetches active Pipeline_Banner_Config__mdt records for LWC consumption.
 * @author      Christopher
 * @group       Pipeline Banner
 */
public with sharing class RI_PipelineBannerConfigController {
    @TestVisible
    private static List<Pipeline_Banner_Config__mdt> mockConfigs;

    /**
     * @description Retrieves all active pipeline banner configurations
     * @return List<Pipeline_Banner_Config__mdt> Active banner configs
     */
    @AuraEnabled(cacheable=true)
    public static List<Pipeline_Banner_Config__mdt> getActiveBannerConfigs() {
        if (Test.isRunningTest() && mockConfigs != null) {
            return mockConfigs;
        }
        return [
            SELECT DeveloperName, Title__c, Description__c, Learn_More_URL__c
            FROM Pipeline_Banner_Config__mdt
            WHERE Is_Active__c = TRUE
            ORDER BY DeveloperName ASC
        ];
    }
}
