/**
 * @description Test class for RI_FeatureConfigService
 * @author Ranjan Koirala
 * @date 2026-03-24
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
@IsTest
private class RI_FeatureConfigService_TEST {
    private static final String FEATURE_NAME = 'Quote Assist';

    private static RI_Feature_Config__mdt buildConfig(
        String dept,
        Boolean deptAll,
        String lob,
        Boolean lobAll,
        String states,
        Boolean statesAll
    ) {
        RI_Feature_Config__mdt config = new RI_Feature_Config__mdt();
        config.Feature_Name__c = FEATURE_NAME;
        config.Enabled_Departments__c = dept;
        config.Enabled_For_All_Departments__c = deptAll;
        config.Enabled_LOBs__c = lob;
        config.Enabled_For_All_LOBs__c = lobAll;
        config.Enabled_States__c = states;
        config.Enabled_For_All_States__c = statesAll;
        return config;
    }

    // ========== Exact match (dept + LOB + state) ==========

    @IsTest
    static void testExactMatchEnabledState() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('Personal', false, 'Homeowners', false, 'FL, TX', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', 'FL');
        Test.stopTest();

        System.assertEquals(true, result, 'Should be enabled for exact dept + LOB + state match');
    }

    @IsTest
    static void testExactMatchDisabledState() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('Personal', false, 'Homeowners', false, 'FL, TX', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', 'GA');
        Test.stopTest();

        System.assertEquals(false, result, 'Should be disabled for state not in list');
    }

    // ========== Wildcard: all states ==========

    @IsTest
    static void testAllStatesEnabled() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('Personal', false, 'Homeowners', false, null, true)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', 'AK');
        Test.stopTest();

        System.assertEquals(true, result, 'Should be enabled when all states checkbox is checked');
    }

    // ========== Wildcard: all departments ==========

    @IsTest
    static void testAllDepartmentsWildcard() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig(null, true, 'Homeowners', false, 'FL', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(
            FEATURE_NAME,
            'Commercial',
            'Homeowners',
            'FL'
        );
        Test.stopTest();

        System.assertEquals(true, result, 'Should match any department when all departments is checked');
    }

    // ========== Wildcard: all LOBs ==========

    @IsTest
    static void testAllLOBsWildcard() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('Personal', false, null, true, 'FL', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Auto', 'FL');
        Test.stopTest();

        System.assertEquals(true, result, 'Should match any LOB when all LOBs is checked');
    }

    // ========== Full wildcard: all depts + all LOBs + all states ==========

    @IsTest
    static void testFullWildcard() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig(null, true, null, true, null, true)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Trucking', 'Flood', 'WY');
        Test.stopTest();

        System.assertEquals(true, result, 'Should match everything with full wildcard config');
    }

    // ========== Scoring priority: exact match wins over wildcard ==========

    @IsTest
    static void testExactMatchWinsOverWildcard() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig(null, true, null, true, 'GA', false),
            buildConfig('Personal', false, 'Homeowners', false, 'FL, TX', false)
        };

        Test.startTest();
        Boolean resultFL = RI_FeatureConfigService.isFeatureEnabledForState(
            FEATURE_NAME,
            'Personal',
            'Homeowners',
            'FL'
        );
        Boolean resultGA = RI_FeatureConfigService.isFeatureEnabledForState(
            FEATURE_NAME,
            'Personal',
            'Homeowners',
            'GA'
        );
        Test.stopTest();

        System.assertEquals(true, resultFL, 'Exact config has FL — should be enabled');
        System.assertEquals(false, resultGA, 'Exact config wins but does not have GA — should be disabled');
    }

    // ========== Scoring priority: dept match + LOB wildcard > full wildcard ==========

    @IsTest
    static void testDeptMatchPlusLobWildcard() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig(null, true, null, true, 'GA', false),
            buildConfig('Personal', false, null, true, 'FL, TX', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Auto', 'FL');
        Test.stopTest();

        System.assertEquals(true, result, 'Dept match + LOB wildcard should win over full wildcard');
    }

    // ========== No matching config ==========

    @IsTest
    static void testNoMatchingConfig() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('Personal', false, 'Homeowners', false, 'FL', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Commercial', 'Auto', 'FL');
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when no config matches dept + LOB');
    }

    // ========== No configs for feature ==========

    @IsTest
    static void testNoConfigsForFeature() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>();

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', 'FL');
        Test.stopTest();

        System.assertEquals(false, result, 'Should return false when no configs exist for feature');
    }

    // ========== Blank / null inputs ==========

    @IsTest
    static void testBlankFeatureName() {
        Test.startTest();
        Boolean resultBlank = RI_FeatureConfigService.isFeatureEnabledForState('', 'Personal', 'Homeowners', 'FL');
        Boolean resultNull = RI_FeatureConfigService.isFeatureEnabledForState(null, 'Personal', 'Homeowners', 'FL');
        Test.stopTest();

        System.assertEquals(false, resultBlank, 'Blank feature name should return false');
        System.assertEquals(false, resultNull, 'Null feature name should return false');
    }

    @IsTest
    static void testBlankState() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('Personal', false, 'Homeowners', false, 'FL', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', '');
        Test.stopTest();

        System.assertEquals(false, result, 'Blank state should return false when states are not wildcarded');
    }

    @IsTest
    static void testBlankStateWithAllStatesEnabled() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('Personal', false, 'Homeowners', false, null, true)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', '');
        Test.stopTest();

        System.assertEquals(true, result, 'Should return true when all states is checked regardless of blank state');
    }

    // ========== Case insensitivity ==========

    @IsTest
    static void testCaseInsensitiveMatching() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig('personal', false, 'homeowners', false, 'fl, tx', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', 'FL');
        Test.stopTest();

        System.assertEquals(true, result, 'Matching should be case-insensitive');
    }

    // ========== Multiple configs — LOB wildcard match ==========

    @IsTest
    static void testLobWildcardMatchOverFullWildcard() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig(null, true, null, true, 'NY', false),
            buildConfig(null, true, 'Homeowners', false, 'FL', false)
        };

        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(FEATURE_NAME, 'Personal', 'Homeowners', 'FL');
        Test.stopTest();

        System.assertEquals(true, result, 'Dept wildcard + LOB exact should win over full wildcard');
    }

    // ========== Config for different feature is ignored ==========

    @IsTest
    static void testDifferentFeatureIgnored() {
        RI_FeatureConfigService.mockConfigs = new List<RI_Feature_Config__mdt>{
            buildConfig(null, true, null, true, null, true)
        };
        // The mock config has Feature_Name__c = 'Quote Assist', querying a different feature
        Test.startTest();
        Boolean result = RI_FeatureConfigService.isFeatureEnabledForState(
            'Other Feature',
            'Personal',
            'Homeowners',
            'FL'
        );
        Test.stopTest();

        System.assertEquals(false, result, 'Config for a different feature should not match');
    }
}
