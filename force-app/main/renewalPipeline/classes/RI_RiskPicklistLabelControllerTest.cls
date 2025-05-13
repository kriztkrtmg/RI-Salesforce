/**
 * @description       : This class is used to test the RI_RiskPicklistLabelController class
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-13-2025
 * @last modified by  : Sumee
**/
@isTest
public class RI_RiskPicklistLabelControllerTest {
    @isTest
    static void testGetPicklistLabels() {
        // List of your risk field API names
        List<String> fieldApiNames = new List<String>{
            'Coverage_Related_Risk__c',
            'Risk_Profile_Related_Risk__c',
            'Carrier_Related_Risk__c',
            'Claims_Related_Risk__c',
            'Documents_Related_Risk__c',
            'Engagement_Related_Risk__c',
            'Payment_Related_Risk__c',
            'People_Related_Risk__c'
        };

        // Call the method
        Test.startTest();
        Map<String, Map<String, String>> result = RI_RiskPicklistLabelController.getPicklistLabels(fieldApiNames);
        Test.stopTest();

        // Assert the result is not null and has the correct number of fields
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(fieldApiNames.size(), result.size(), 'Should return a map entry for each field');

        // Optionally, check that each field has a map (even if empty)
        for (String fieldApi : fieldApiNames) {
            System.assert(result.containsKey(fieldApi), 'Result should contain field: ' + fieldApi);
            System.assertNotEquals(null, result.get(fieldApi), 'Field map should not be null for: ' + fieldApi);
        }
    }
}