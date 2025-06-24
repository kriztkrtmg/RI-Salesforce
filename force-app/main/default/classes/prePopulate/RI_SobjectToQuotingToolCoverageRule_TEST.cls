@isTest
private class RI_SobjectToQuotingToolCoverageRule_TEST {
    @isTest
    static void testGetSObjectNameAndRespectiveFields() {
        // Call the method
        Map<String, Set<String>> result = RI_SobjectToQuotingToolCoverageRule.getSObjectNameAndRespectiveFields();

        // Verify the result
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(2, result.size(), 'Should contain 2 sObject types');

        // Verify PL_COVERAGE fields
        Set<String> plCoverageFields = result.get(RI_SobjectToQuotingToolCoverageRule.PL_COVERAGE);
        System.assertNotEquals(null, plCoverageFields, 'PL Coverage fields should not be null');
        System.assert(plCoverageFields.size() > 0, 'PL Coverage fields should not be empty');

        // Verify PL_VEHICLE_COVERAGE fields
        Set<String> plVehicleCoverageFields = result.get(RI_SobjectToQuotingToolCoverageRule.PL_VEHICLE_COVERAGE);
        System.assertNotEquals(null, plVehicleCoverageFields, 'PL Vehicle Coverage fields should not be null');
        System.assert(plVehicleCoverageFields.size() > 0, 'PL Vehicle Coverage fields should not be empty');
    }

    @isTest
    static void testGetFullCoverageFieldsToQuotingToolMappingRule() {
        // Call the method
        Map<String, String> result = RI_SobjectToQuotingToolCoverageRule.getFullCoverageFieldsToQuotingToolMappingRule();

        // Verify the result
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Mapping should not be empty');

        // Verify some specific mappings
        System.assertEquals(
            'SAGE_PLAUTO_COVERAGE_00015',
            result.get('VRNA__Medical_Expenses_Each_Person__c'),
            'Medical Payments mapping should be correct'
        );

        System.assertEquals(
            'SAGE_PLAUTO_COVERAGE_00005',
            result.get('VRNA__Vehicle_Comprehensive_DeductibleAmount__c'),
            'Vehicle Comprehensive mapping should be correct'
        );
    }

    @isTest
    static void testSanitizeKey() {
        // Test complex key
        String complexKey = 'VRNA__Bodily_Injury_Liability_Each_Person__c';
        String sanitizedComplexKey = RI_SobjectToQuotingToolCoverageRule.sanitizeKey(complexKey);
        System.assertEquals(
            'VRNA__Bodily_Injury_Liability_Each_Person__c,VRNA__Bodily_Injury_Liability_Each_Accident__c',
            sanitizedComplexKey,
            'Complex key should be sanitized correctly'
        );

        // Test regular key
        String regularKey = 'VRNA__Medical_Payments_Each_Person__c';
        String sanitizedRegularKey = RI_SobjectToQuotingToolCoverageRule.sanitizeKey(regularKey);
        System.assertEquals(regularKey, sanitizedRegularKey, 'Regular key should remain unchanged');
    }

    @isTest
    static void testStaticMappings() {
        // Verify PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE
        System.assertNotEquals(
            null,
            RI_SobjectToQuotingToolCoverageRule.PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE,
            'PL Coverage mapping should not be null'
        );
        System.assert(
            RI_SobjectToQuotingToolCoverageRule.PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.size() > 0,
            'PL Coverage mapping should not be empty'
        );

        // Verify PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE
        System.assertNotEquals(
            null,
            RI_SobjectToQuotingToolCoverageRule.PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE,
            'PL Vehicle Coverage mapping should not be null'
        );
        System.assert(
            RI_SobjectToQuotingToolCoverageRule.PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.size() > 0,
            'PL Vehicle Coverage mapping should not be empty'
        );

        // Verify COMPLEX_KEYS
        System.assertNotEquals(
            null,
            RI_SobjectToQuotingToolCoverageRule.COMPLEX_KEYS,
            'Complex keys mapping should not be null'
        );
        System.assertEquals(
            2,
            RI_SobjectToQuotingToolCoverageRule.COMPLEX_KEYS.size(),
            'Should have 2 complex key mappings'
        );
    }
}
