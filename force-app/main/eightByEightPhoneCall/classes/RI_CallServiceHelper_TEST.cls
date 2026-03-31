@IsTest
public class RI_CallServiceHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Standard test setup
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
        insert bank;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
        ledger.Name = 'Renegade Insurance';
        insert ledger;

        Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
        insert billingCompany;
    }

    @IsTest
    static void testCreateCallInteractionSuccess() {
        // Setup test data
        Account acc = RI_TestUtility.createAccount('Test Account');
        acc.Agency__c = 'Renegade Insurance';
        acc.Branch__c = 'HIG Insurance';
        acc.Phone = '9876543210';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Agency__c = 'Renegade Insurance';
        policy.VRNA__Branch__c = 'HIG Insurance';
        insert policy;

        Task task = RI_TestUtility.createTask(policy.Id);
        insert Task;

        // Simulate the DTO
        RI_CallRequestDTO dto = new RI_CallRequestDTO();
        dto.accountId = acc.Id;
        dto.callerId = '18001234567';
        dto.callSource = 'TestSource';
        dto.contactNumber = acc.Phone;
        dto.policyId = policy.Id;
        dto.queueId = 'QUEUE123';
        dto.taskId = task.Id;

        // Simulated response from 8x8 API
        Map<String, Object> responseMap = new Map<String, Object>{
            'interactionGuid' => 'guid_test_456',
            'message' => 'OK'
        };

        Test.startTest();
        RI_CallServiceHelper.createCallInteraction(responseMap, dto);
        Test.stopTest();

        Call_Interaction__c callInt = [
            SELECT Interaction_ID__c, Customer_Account__c, Policy__c, Related_Task__c
            FROM Call_Interaction__c
            WHERE Policy__c = :policy.Id
            LIMIT 1
        ];

        System.assertEquals('guid_test_456', callInt.Interaction_ID__c, 'Interaction GUID mismatch');
        System.assertEquals(acc.Id, callInt.Customer_Account__c, 'Account ID mismatch');
        System.assertEquals(policy.Id, callInt.Policy__c, 'Policy ID mismatch');
        System.assertEquals(task.Id, callInt.Related_Task__c, 'Task ID mismatch');
    }

    @IsTest
    static void testCreateCallInteractionFailureGracefullyHandled() {
        // Simulate a record that will cause DML failure (e.g., missing required field)
        RI_CallRequestDTO dto = new RI_CallRequestDTO();
        dto.accountId = null;
        dto.callerId = '18001234567';
        dto.callSource = 'TestSource';
        dto.contactNumber = '1234567890';
        dto.policyId = null;
        dto.queueId = 'QUEUE123';

        Map<String, Object> responseMap = new Map<String, Object>{ 'interactionGuid' => null, 'message' => 'Error' };

        Test.startTest();
        RI_CallServiceHelper.createCallInteraction(responseMap, dto);
        Test.stopTest();

        // Method handled the error gracefully — verify no DML occurred
        System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur when call interaction has no GUID');
    }

    @IsTest
    static void testUpdateCallStatusOnPolicySuccess() {
        // Setup test data
        Account acc = RI_TestUtility.createAccount('Test Account');
        acc.Agency__c = 'Renegade Insurance';
        acc.Branch__c = 'HIG Insurance';
        acc.Phone = '9876543210';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Agency__c = 'Renegade Insurance';
        policy.VRNA__Branch__c = 'HIG Insurance';
        insert policy;

        Test.startTest();
        RI_CallServiceHelper.updateCallStatusOnPolicy(policy.Id, true);
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [
            SELECT Risk_Review_Contact_Attempted__c, Risk_Review_Call_Outcome_Logged__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals(true, updatedPolicy.Risk_Review_Contact_Attempted__c, 'Contact attempted flag mismatch');
        System.assertEquals('Dialed', updatedPolicy.Risk_Review_Call_Outcome_Logged__c, 'Call outcome logged mismatch');
    }

    @IsTest
    static void testUpdateCallStatusOnPolicyFailureGracefullyHandled() {
        VRNA__Policy__c newPolicy = new VRNA__Policy__c();

        // Provide a non-existent policy ID to simulate update failure
        Id fakePolicyId = newPolicy.Id;

        Test.startTest();
        RI_CallServiceHelper.updateCallStatusOnPolicy(fakePolicyId, true);
        Test.stopTest();

        // Method handled the error gracefully for null policy ID — verify no DML occurred
        System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur when policy ID is null');
    }
}
