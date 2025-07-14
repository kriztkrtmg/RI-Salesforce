@isTest
public class RI_DetermineSenderReceiver_TEST {
    // Create User Profile
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    @isTest
    static void testDetermineSenderReceiverHousePolicy() {
        // Create test data
        User userAM = RI_TestUtility.createUser('Account', 'Manager', profileId);
        userAM.Email = 'am@example.com';
        userAM.VRNA__Account_Manager__c = true;
        userAM.Id = null;
        insert userAM;

        Account accountCustomer = RI_TestUtility.createAccount('Customer Account');
        accountCustomer.Automated_Insured_Communication__c = true;
        insert accountCustomer;

        Account accountEmployee = RI_TestUtility.createEmployeeAccount('Employee Account', userAM.Id);
        accountEmployee.Automated_Insured_Communication__c = true;
        accountEmployee.Type = 'Employee';
        accountEmployee.VRNA__Producers_User_Record__c = userAM.Id;
        insert accountEmployee;

        // Add branch with Insured_Communication__c = true
        Agency_Meta__c branch = new Agency_Meta__c(Agency_Name__c = 'Test Branch', Insured_Communication__c = true);
        insert branch;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Account_Manager__c = userAM.Id;
        policy.VRNA__House__c = true;
        policy.Related_Branch__c = branch.Id;
        insert policy;

        RI_DetermineSenderReceiver service = new RI_DetermineSenderReceiver();
        RI_DetermineSenderReceiver.Result result = service.determineSenderReceiver(policy.Id);

        // Assertions
        System.assertEquals(true, result.isReceiverAllowed, 'Receiver should be allowed for House Policy');
        System.assertNotEquals(null, result.finalSenderUser, 'Sender should not be null for House Policy');
        System.assertEquals(userAM.Id, result.finalSenderUser.Id, 'Sender should be the Account Manager');
    }

    @isTest
    static void testDetermineSenderReceiverSelfServiceProducer() {
        // Create test data
        User userAM = RI_TestUtility.createUser('Account', 'Manager', profileId);
        userAM.Email = 'am@example.com';
        userAM.VRNA__Account_Manager__c = true;
        userAM.Id = null;
        insert userAM;

        Account accountCustomer = RI_TestUtility.createAccount('Customer Account');
        accountCustomer.Automated_Insured_Communication__c = true;
        insert accountCustomer;

        User userProducer = RI_TestUtility.createUser('Primary', 'Producer', profileId);
        userProducer.Email = 'primary_producer@example.com';
        userProducer.Id = null;
        insert userProducer;

        Account accountEmployee = RI_TestUtility.createEmployeeAccount('Employee Account', userProducer.Id);
        accountEmployee.Automated_Insured_Communication__c = true;
        accountEmployee.Type = 'Employee';
        accountEmployee.Is_Self_Service_Producer__c = true;
        accountEmployee.VRNA__Producers_User_Record__c = userProducer.Id;
        insert accountEmployee;

        // Add branch with Insured_Communication__c = true
        Agency_Meta__c branch = new Agency_Meta__c(Agency_Name__c = 'Test Branch', Insured_Communication__c = true);
        insert branch;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Account_Manager__c = userAM.Id;
        policy.VRNA__Primary_Producer__c = userProducer.Id;
        policy.VRNA__House__c = false;
        policy.Related_Branch__c = branch.Id;
        insert policy;

        RI_DetermineSenderReceiver service = new RI_DetermineSenderReceiver();
        RI_DetermineSenderReceiver.Result result = service.determineSenderReceiver(policy.Id);

        // Assertions
        System.assertEquals(true, result.isReceiverAllowed, 'Receiver should be allowed for Self-Service Producer');
        System.assertNotEquals(null, result.finalSenderUser, 'Sender should not be null for Self-Service Producer');
        System.assertEquals(userProducer.Id, result.finalSenderUser.Id, 'Sender should be the Primary Producer');
    }

    @isTest
    static void testDetermineSenderReceiverNotSelfServiceProducer() {
        // Create test data
        User userAM = RI_TestUtility.createUser('Account', 'Manager', profileId);
        userAM.Email = 'am@example.com';
        userAM.VRNA__Account_Manager__c = true;
        userAM.Id = null;
        insert userAM;

        Account accountCustomer = RI_TestUtility.createAccount('Customer Account');
        accountCustomer.Automated_Insured_Communication__c = true;
        insert accountCustomer;

        User userProducer = RI_TestUtility.createUser('Primary', 'Producer', profileId);
        userProducer.Email = 'primary_producer@example.com';
        userProducer.Id = null;
        insert userProducer;

        Account accountEmployee = RI_TestUtility.createEmployeeAccount('Employee Account', userProducer.Id);
        accountEmployee.Automated_Insured_Communication__c = true;
        accountEmployee.Type = 'Employee';
        accountEmployee.Is_Self_Service_Producer__c = false;
        accountEmployee.VRNA__Producers_User_Record__c = userProducer.Id;
        insert accountEmployee;

        // Add branch with Insured_Communication__c = true
        Agency_Meta__c branch = new Agency_Meta__c(Agency_Name__c = 'Test Branch', Insured_Communication__c = true);
        insert branch;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Account_Manager__c = userAM.Id;
        policy.VRNA__Primary_Producer__c = userProducer.Id;
        policy.VRNA__House__c = false;
        policy.Related_Branch__c = branch.Id;
        insert policy;

        RI_DetermineSenderReceiver service = new RI_DetermineSenderReceiver();
        RI_DetermineSenderReceiver.Result result = service.determineSenderReceiver(policy.Id);

        // Assertions
        System.assertEquals(true, result.isReceiverAllowed, 'Receiver should be allowed for NotSelf-Service Producer');
        System.assertNotEquals(null, result.finalSenderUser, 'Sender should not be null for NotSelf-Service Producer');
        System.assertEquals(userAM.Id, result.finalSenderUser.Id, 'Sender should be the Account Manager');
    }

    @isTest
    static void testDetermineSenderReceiverInvalidPolicyId() {
        RI_DetermineSenderReceiver service = new RI_DetermineSenderReceiver();
        try {
            service.determineSenderReceiver(null);
            System.assert(false, 'Expected exception for null PolicyId');
        } catch (Exception e) {
            System.assertEquals('PolicyId cannot be null', e.getMessage(), 'Exception message should match');
        }
    }

    @isTest
    static void testDetermineSenderReceiverNoEligibleReceiver() {
        // Create test data
        User userAM = RI_TestUtility.createUser('Account', 'Manager', profileId);
        userAM.Email = 'am@example.com';
        userAM.VRNA__Account_Manager__c = true;
        userAM.Id = null;
        insert userAM;

        Account accountCustomer = RI_TestUtility.createAccount('Customer Account');
        accountCustomer.Automated_Insured_Communication__c = false;
        insert accountCustomer;

        User userProducer = RI_TestUtility.createUser('Primary', 'Producer', profileId);
        userProducer.Email = 'primary_producer@example.com';
        userProducer.Id = null;
        insert userProducer;

        Account accountEmployee = RI_TestUtility.createEmployeeAccount('Employee Account', userProducer.Id);
        accountEmployee.Automated_Insured_Communication__c = true;
        accountEmployee.Type = 'Employee';
        accountEmployee.Is_Self_Service_Producer__c = false;
        accountEmployee.VRNA__Producers_User_Record__c = userProducer.Id;
        insert accountEmployee;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Account_Manager__c = userAM.Id;
        policy.VRNA__Primary_Producer__c = userProducer.Id;
        policy.VRNA__House__c = false;
        insert policy;

        RI_DetermineSenderReceiver service = new RI_DetermineSenderReceiver();
        RI_DetermineSenderReceiver.Result result = service.determineSenderReceiver(policy.Id);

        // Assertions
        System.assertEquals(false, result.isReceiverAllowed, 'Receiver should not be allowed if criteria do not match');
        System.assertEquals(null, result.finalSenderUser, 'Sender should be null if receiver is not allowed');
    }
}
