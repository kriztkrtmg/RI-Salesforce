@IsTest
private class RI_SpotlightController_TEST {
    // Spotlight_Filter__mdt records are not deployed in source; tests inject in-memory
    // records via the controller's @TestVisible mockFilters seam.
    private static void installMockFilters() {
        RI_SpotlightController.mockFilters = new List<Spotlight_Filter__mdt>{
            new Spotlight_Filter__mdt(
                DeveloperName = 'Prospect_A',
                Pipeline__c = 'Prospect',
                Filter_Key__c = 'noActivity7Days',
                Is_Active__c = true,
                Priority_Order__c = 2
            ),
            new Spotlight_Filter__mdt(
                DeveloperName = 'Prospect_B',
                Pipeline__c = 'Prospect',
                Filter_Key__c = 'monolineCrossSell',
                Is_Active__c = true,
                Priority_Order__c = 1
            ),
            new Spotlight_Filter__mdt(
                DeveloperName = 'Prospect_Inactive',
                Pipeline__c = 'Prospect',
                Filter_Key__c = 'inactive',
                Is_Active__c = false,
                Priority_Order__c = 3
            ),
            new Spotlight_Filter__mdt(
                DeveloperName = 'Cancellation_A',
                Pipeline__c = 'Cancellation',
                Filter_Key__c = 'newNotices7Days',
                Is_Active__c = true,
                Priority_Order__c = 1
            ),
            new Spotlight_Filter__mdt(
                DeveloperName = 'Renewal_A',
                Pipeline__c = 'Renewal',
                Filter_Key__c = 'priceIncreaseAboveThreshold',
                Is_Active__c = true,
                Priority_Order__c = 1
            )
        };
    }

    @IsTest
    static void blankPipelineReturnsEmptyList() {
        installMockFilters();

        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Blank pipeline should return empty list');
    }

    @IsTest
    static void emptyStringPipelineReturnsEmptyList() {
        installMockFilters();

        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Empty string pipeline should return empty list');
    }

    @IsTest
    static void prospectPipelineReturnsActiveRecordsOnly() {
        installMockFilters();

        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('Prospect');
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Should return 2 active Prospect filters (inactive excluded)');
        Set<String> keys = new Set<String>();
        for (Spotlight_Filter__mdt f : result) {
            keys.add(f.Filter_Key__c);
        }
        System.assert(keys.contains('noActivity7Days'), 'Should include noActivity7Days');
        System.assert(keys.contains('monolineCrossSell'), 'Should include monolineCrossSell');
        System.assert(!keys.contains('inactive'), 'Inactive filter should be excluded');
    }

    @IsTest
    static void cancellationPipelineReturnsResults() {
        installMockFilters();

        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('Cancellation');
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return the single Cancellation filter');
        System.assertEquals('newNotices7Days', result[0].Filter_Key__c);
    }

    @IsTest
    static void renewalPipelineReturnsResults() {
        installMockFilters();

        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('Renewal');
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Should return the single Renewal filter');
        System.assertEquals('priceIncreaseAboveThreshold', result[0].Filter_Key__c);
    }

    @IsTest
    static void unknownPipelineReturnsEmptyList() {
        installMockFilters();

        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('NotAPipeline');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Unknown pipeline should return empty list');
    }
}
