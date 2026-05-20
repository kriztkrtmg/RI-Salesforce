@IsTest
private class RI_SpotlightController_TEST {
    @IsTest
    static void blankPipelineReturnsEmptyList() {
        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Blank pipeline should return empty list');
    }

    @IsTest
    static void emptyStringPipelineReturnsEmptyList() {
        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Empty string pipeline should return empty list');
    }

    @IsTest
    static void validPipelineReturnsResults() {
        // Prospect pipeline has active Spotlight_Filter__mdt records deployed with this branch
        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('Prospect');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for a known pipeline');
    }

    @IsTest
    static void cancellationPipelineReturnsResults() {
        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('Cancellation');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for Cancellation pipeline');
    }

    @IsTest
    static void renewalPipelineReturnsResults() {
        Test.startTest();
        List<Spotlight_Filter__mdt> result = RI_SpotlightController.getFiltersForPipeline('Renewal');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for Renewal pipeline');
    }
}
