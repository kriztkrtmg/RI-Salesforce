/**
 * @description Test class for RI_PipelineBannerConfigController
 * @author      Christopher
 * @group       Pipeline Banner
 */
@IsTest
private class RI_PipelineBannerConfigController_TEST {
    @IsTest
    static void testGetActiveBannerConfigs() {
        Pipeline_Banner_Config__mdt mockConfig = (Pipeline_Banner_Config__mdt) JSON.deserialize(
            JSON.serialize(
                new Map<String, Object>{
                    'DeveloperName' => 'Prospect',
                    'Title__c' => 'Prospect Pipeline',
                    'Description__c' => 'Track all prospect policies and close sales fast.',
                    'Learn_More_URL__c' => 'https://example.com'
                }
            ),
            Pipeline_Banner_Config__mdt.class
        );
        RI_PipelineBannerConfigController.mockConfigs = new List<Pipeline_Banner_Config__mdt>{ mockConfig };

        Test.startTest();
        List<Pipeline_Banner_Config__mdt> configs = RI_PipelineBannerConfigController.getActiveBannerConfigs();
        Test.stopTest();

        System.assertEquals(1, configs.size(), 'Should return one mocked config');
        System.assertEquals('Prospect', configs[0].DeveloperName, 'DeveloperName should match');
        System.assertEquals('Prospect Pipeline', configs[0].Title__c, 'Title should match');
        System.assertEquals(
            'Track all prospect policies and close sales fast.',
            configs[0].Description__c,
            'Description should match'
        );
        System.assertEquals('https://example.com', configs[0].Learn_More_URL__c, 'URL should match');
    }
}
