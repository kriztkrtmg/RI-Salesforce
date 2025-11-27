/**
 * @description Test class for RI_AccountFieldOptions
 * @author Binod Mishra
 */
@IsTest
private class RI_AccountFieldOptions_TEST {
    @IsTest
    static void testGetFieldNames() {
        Test.startTest();
        List<String> fieldNames = RI_AccountFieldOptions.getFieldNames();
        Test.stopTest();

        System.assertNotEquals(null, fieldNames, 'Field names should not be null');
        System.assert(fieldNames.size() > 0, 'Should return at least one field name');
        System.assert(fieldNames.contains('Name'), 'Should contain Name field');
        System.assert(fieldNames.contains('Type'), 'Should contain Type field');
        System.assert(fieldNames.contains('Industry'), 'Should contain Industry field');
        System.assert(fieldNames.contains('VRNA__Primary_Producer__c'), 'Should contain Primary Producer field');
        System.assert(fieldNames.contains('CL_Account_Manager__c'), 'Should contain CL Account Manager field');
    }

    @IsTest
    static void testGetFieldOptions() {
        Test.startTest();
        List<Map<String, Object>> fieldOptions = RI_AccountFieldOptions.getFieldOptions();
        Test.stopTest();

        System.assertNotEquals(null, fieldOptions, 'Field options should not be null');
        System.assert(fieldOptions.size() > 0, 'Should return at least one field option');

        // Verify field options have required properties
        Boolean foundNameField = false;
        for (Map<String, Object> fieldOption : fieldOptions) {
            System.assert(fieldOption.containsKey('value'), 'Field option should have value');
            System.assert(fieldOption.containsKey('label'), 'Field option should have label');
            System.assert(fieldOption.containsKey('type'), 'Field option should have type');

            if (fieldOption.get('value') == 'Name') {
                foundNameField = true;
                System.assertEquals('Name', fieldOption.get('value'), 'Name field value should match');
            }
        }
        System.assert(foundNameField, 'Should contain Name field in options');
    }
}
