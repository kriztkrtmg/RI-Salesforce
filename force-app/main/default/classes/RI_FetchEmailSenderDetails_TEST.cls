@isTest
public class RI_FetchEmailSenderDetails_TEST {
	
    // Create User Profile
		private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
    
    @isTest
    static void testSenderDetailsHouseChecked() {
         
        User userAM = RI_TestUtility.createUser('Account', 'Manager', profileId);
        userAM.Email = 'am@example.com';
        userAM.VRNA__Account_Manager__c = TRUE;
        userAM.Id = null;
        insert userAM;
       

        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Account_Manager__c = userAM.Id,
            VRNA__House__c = true
        );
        insert policy;

        // Instantiate controller and set policyId
        RI_FetchEmailSenderDetailsController controller = new RI_FetchEmailSenderDetailsController();
        controller.policyId = policy.Id;

        // Verify senderName and senderEmail
        System.assertEquals('Account Manager', controller.senderName, 'Sender name should match the Account Manager');
        System.assertEquals('am@example.com', controller.senderEmail, 'Sender email should match the Account Manager');
    }
    
    @isTest
    static void testSenderDetailsHouseUncheckedSelfServiceProducer() {
        
        User userProducer = RI_TestUtility.createUser('Primary', 'Producer', profileId);
        userProducer.Email = 'primary_producer@example.com';
        userProducer.Id = null;
        insert userProducer;
        
        
        // Creating employee account of the respective producer
        Account empPrimaryProducer = new Account(
            Name = 'Employee Primary Producer',
            VRNA__Email__c  = 'pp@example.com',
            Type = 'Employee',
            Is_Self_Service_Producer__c = true,
            VRNA__Producers_User_Record__c = userProducer.Id
        );
        insert empPrimaryProducer;

        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Primary_Producer__c = userProducer.Id,
            VRNA__House__c = false
        );
        insert policy;

        // Instantiate controller and set policyId
        RI_FetchEmailSenderDetailsController controller = new RI_FetchEmailSenderDetailsController();
        controller.policyId = policy.Id;

        // Verify senderName and senderEmail
        System.assertEquals('Primary Producer', controller.senderName, 'Sender name should match the Primary Producer');
        System.assertEquals('primary_producer@example.com', controller.senderEmail, 'Sender email should match the Primary Producer');
    }
    
    @isTest
    static void testSenderDetailsHouseUncheckedNonSelfServiceProducer() {
        
        User userProducer = RI_TestUtility.createUser('Primary', 'Producer', profileId);
        userProducer.Email = 'primary_producer@example.com';
        userProducer.Id = null;
        insert userProducer;
        
        User userAccountManager = RI_TestUtility.createUser('Account', 'Manager', profileId);
        userAccountManager.Email = 'am2@example.com';
        userAccountManager.VRNA__Account_Manager__c = TRUE;
        userAccountManager.Id = null;
        insert userAccountManager;
        
        // Creating employee account of the respective producer
        Account empPrimaryProducer = new Account(
            Name = 'Employee Primary Producer',
            VRNA__Email__c  = 'pp@example.com',
            Type = 'Employee',
            Is_Self_Service_Producer__c = false,
            VRNA__Producers_User_Record__c = userProducer.Id
        );
        insert empPrimaryProducer;

        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Primary_Producer__c = userProducer.Id,
            VRNA__House__c = false,
            VRNA__Account_Manager__c = userAccountManager.Id
        );
        insert policy;

        // Instantiate controller and set policyId
        RI_FetchEmailSenderDetailsController controller = new RI_FetchEmailSenderDetailsController();
        controller.policyId = policy.Id;

        // Verify senderName and senderEmail
        System.assertEquals('Account Manager', controller.senderName, 'Sender name should match the Account Manager');
        System.assertEquals('am2@example.com', controller.senderEmail, 'Sender email should match the Account Manager');
    }
    
    @isTest
    static void testSenderDetailsNullPolicyId() {
        // Instantiate controller with no policyId
        RI_FetchEmailSenderDetailsController controller = new RI_FetchEmailSenderDetailsController();

        // Verify senderName and senderEmail are null
        System.assertEquals(null, controller.senderName, 'Sender name should be null when policyId is not set');
        System.assertEquals(null, controller.senderEmail, 'Sender email should be null when policyId is not set');
    }
}