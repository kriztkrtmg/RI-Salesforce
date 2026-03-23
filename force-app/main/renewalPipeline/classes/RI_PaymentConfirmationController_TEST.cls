/**
 * @description Test class for RI_PaymentConfirmationController
 * @group Renewal Pipeline
 **/
@IsTest
private class RI_PaymentConfirmationController_TEST {
    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        User testUser;
        System.runAs(adminUser) {
            Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;
            testUser = RI_TestUtility.createUser('Test', 'User', profileId);
            testUser.VRNA__Account_Manager__c = true;
            testUser.VRNA__Producer__c = true;
            testUser.Id = null;
            insert testUser;
            Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
            insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = permSetId);
        }
        System.runAs(testUser) {
            Account testAccount = RI_TestUtility.createAccount('Payment Confirmation Test Account');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            insert testAccount;
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Written_PL')
                .getRecordTypeId();
            testPolicy.VRNA__Status__c = 'New';
            testPolicy.VRNA__Effective_Date__c = Date.today();
            testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(365);
            testPolicy.VRNA__Branch__c = 'Platform';
            testPolicy.VRNA__Department__c = 'Personal';
            insert testPolicy;
        }
    }

    @IsTest
    static void getHistory_empty() {
        Id policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        Test.startTest();
        List<Map<String, Object>> history = RI_PaymentConfirmationController.getPaymentConfirmationHistory(policyId);
        Test.stopTest();
        System.assertNotEquals(null, history, 'History should not be null');
        System.assertEquals(0, history.size(), 'History should be empty before any save');
    }

    @IsTest
    static void saveAndGetHistory() {
        Id policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        Test.startTest();
        RI_PaymentConfirmationController.savePaymentConfirmation(policyId, true, 'Payment verified via EFT.');
        List<Map<String, Object>> history = RI_PaymentConfirmationController.getPaymentConfirmationHistory(policyId);
        Test.stopTest();
        System.assertEquals(1, history.size(), 'Should have one history record');
        System.assertEquals(true, history[0].get('confirmed'), 'Should be confirmed');
        System.assertEquals('Payment verified via EFT.', history[0].get('notes'), 'Notes should match');
        VRNA__Policy__c p = [SELECT Renewal_Payment_Confirmed__c FROM VRNA__Policy__c WHERE Id = :policyId];
        System.assertEquals(true, p.Renewal_Payment_Confirmed__c, 'Policy flag should be updated');
    }

    @IsTest
    static void saveUnconfirmedWithNotes() {
        Id policyId = [SELECT Id FROM VRNA__Policy__c LIMIT 1].Id;
        Test.startTest();
        RI_PaymentConfirmationController.savePaymentConfirmation(
            policyId,
            false,
            'Awaiting payment — follow-up scheduled.'
        );
        List<Map<String, Object>> history = RI_PaymentConfirmationController.getPaymentConfirmationHistory(policyId);
        Test.stopTest();
        System.assertEquals(1, history.size());
        System.assertEquals(false, history[0].get('confirmed'));
        System.assert(history[0].get('notes').toString().contains('Awaiting payment'));
    }

    @IsTest
    static void getHistory_nullPolicyId() {
        Test.startTest();
        List<Map<String, Object>> history = RI_PaymentConfirmationController.getPaymentConfirmationHistory(null);
        Test.stopTest();
        System.assertNotEquals(null, history);
        System.assertEquals(0, history.size());
    }

    @IsTest
    static void saveRequiresPolicyId() {
        Boolean caught = false;
        Test.startTest();
        try {
            RI_PaymentConfirmationController.savePaymentConfirmation(null, true, '');
        } catch (AuraHandledException e) {
            caught = true;
        }
        Test.stopTest();
        System.assert(caught, 'Expected AuraHandledException when policyId is null');
    }
}
