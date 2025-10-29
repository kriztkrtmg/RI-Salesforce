/**
 * @description Test class for RI_CarrierLookupController
 * @author Salesforce
 * @version 1.0
 * @since 2025
 */
@IsTest
private class RI_CarrierLookupController_TEST {
    /**
     * @description Test carrier account lookup with correct RecordType (Carrier_Broker_Billing_Company)
     * Test carrier account lookup with correct RecordType (Carrier_Broker_Billing_Company)
     */
    @IsTest
    static void testLookupCarrierAccountWithCorrectRecordType() {
        // Arrange - Get existing RecordType or use default
        List<RecordType> carrierRecordTypes = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account' AND DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];

        if (carrierRecordTypes.isEmpty()) {
            return;
        }

        // Create test Account with correct RecordType
        Account testAccount = new Account(Name = 'Test Insurance Carrier', RecordTypeId = carrierRecordTypes[0].Id);
        insert testAccount;

        // Act
        Test.startTest();
        String result = RI_CarrierLookupController.lookupCarrierAccount('Test Insurance Carrier');
        Test.stopTest();

        // Assert
        System.assertEquals(
            testAccount.Id,
            result,
            'Should return the correct Account ID when RecordType matches Carrier_Broker_Billing_Company'
        );
    }

    /**
     * @description Test carrier account lookup with incorrect RecordType (should not find account)
     * Test carrier account lookup with incorrect RecordType (should not find account)
     */
    @IsTest
    static void testLookupCarrierAccountWithIncorrectRecordType() {
        // Arrange - Create Account with default RecordType (not Carrier_Broker_Billing_Company)
        Account testAccount = new Account(Name = 'Test Insurance Company');
        insert testAccount;

        // Act
        Test.startTest();
        String result = RI_CarrierLookupController.lookupCarrierAccount('Test Insurance Company');
        Test.stopTest();

        // Assert
        System.assertEquals(
            null,
            result,
            'Should return null when Account does not have Carrier_Broker_Billing_Company RecordType'
        );
    }
}
