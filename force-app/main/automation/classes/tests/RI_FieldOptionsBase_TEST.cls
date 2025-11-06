/**
 * @description Test class for RI_FieldOptionsBase
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_FieldOptionsBase_TEST {
    @IsTest
    static void testAccountFieldOptions() {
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

    @IsTest
    static void testPolicyFieldOptions() {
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
