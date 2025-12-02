/**
 * @description Test class for RI_PolicyFieldOptions
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_PolicyFieldOptions_TEST {
    @IsTest
    static void testGetFieldNames() {
        Test.startTest();
        List<String> fieldNames = RI_PolicyFieldOptions.getFieldNames();
        Test.stopTest();

        System.assertNotEquals(null, fieldNames, 'Field names should not be null');
        System.assert(fieldNames.size() > 0, 'Should return at least one field name');
        System.assert(fieldNames.contains('VRNA__Status__c'), 'Should contain Status field');
        System.assert(fieldNames.contains('VRNA__Effective_Date__c'), 'Should contain Effective Date field');
        System.assert(fieldNames.contains('VRNA__Primary_Producer__c'), 'Should contain Primary Producer field');
    }

    @IsTest
    static void testGetFieldOptions() {
        Test.startTest();
        List<Map<String, Object>> fieldOptions = RI_PolicyFieldOptions.getFieldOptions();
        Test.stopTest();

        System.assertNotEquals(null, fieldOptions, 'Field options should not be null');
        System.assert(fieldOptions.size() > 0, 'Should return at least one field option');

        // Verify field options have required properties
        Boolean foundStatusField = false;
        for (Map<String, Object> fieldOption : fieldOptions) {
            System.assert(fieldOption.containsKey('value'), 'Field option should have value');
            System.assert(fieldOption.containsKey('label'), 'Field option should have label');
            System.assert(fieldOption.containsKey('type'), 'Field option should have type');

            if (fieldOption.get('value') == 'VRNA__Status__c') {
                foundStatusField = true;
                System.assertEquals('VRNA__Status__c', fieldOption.get('value'), 'Status field value should match');
            }
        }
        System.assert(foundStatusField, 'Should contain Status field in options');
    }
}
