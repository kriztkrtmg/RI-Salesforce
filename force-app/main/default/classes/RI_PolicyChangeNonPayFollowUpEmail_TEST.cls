@isTest
public class RI_PolicyChangeNonPayFollowUpEmail_TEST {

    @testSetup
    static void setup() {
        // Create necessary records for the test

        // Create an Account Manager
        User accountManager = new User(
            FirstName = 'Renegade',
            LastName = 'Insurance',
            Email = 'john.doe@example.com',
            Username = 'johndoe@example.com' + System.currentTimeMillis(),
            Alias = 'jdoe',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US',
            VRNA__Account_Manager__c = true
        );
        insert accountManager;

        // Create Account
        Account account = new Account(Name = 'Test Account');
        insert account;

        // Create a Policy
        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Account__c = account.Id,
            VRNA__Cancellation_Date__c = Date.today().addDays(1),
            VRNA__Billing_Type__c = 'Direct',
            VRNA__Agency_Business_Type__c = 'New Business',
            VRNA__Account_Manager__c = accountManager.Id,
            Policy_Term__c = '12',
            VRNA__Effective_Date__c = Date.today().addDays(-3),
            VRNA__Expiration_Date__c = Date.today().addDays(6)
        );
        insert policy;

        // Create VRNA__Change_Request_Endorsement__c record
        VRNA__Change_Request_Endorsement__c endorsement = new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Type__c = 'Cancellation',
            VRNA__Cancellation_Reason__c = 'Non-Payment',
            Types_of_Email_Sent__c = 'NP_FIRST',
            VRNA__Endorsement_Effective_Date__c  = Date.today().addDays(1)
        );
        insert endorsement;


        // Create Contact
        Contact contact = new Contact(
            AccountId = account.Id,
            LastName = 'Smith',
            Email = 'contact@example.com'
        );
        insert contact;
    }

    @isTest
    static void testExecuteMethod() {
        
        //User adminUser = RI_TestUtility.createAdminUser();
		//adminUser.VRNA__Account_Manager__c = true;
		//adminUser.VRNA__Producer__c = true;
		//update adminUser;
        
        //System.runAs(adminUser) {

        
            // Retrieve an existing OrgWideEmailAddress
            OrgWideEmailAddress owea = [Select Id, Address from OrgWideEmailAddress where IsVerified = true AND Address = 'donotreply@renegadeinsurance.com'];
            System.assertNotEquals(null, owea, 'dilip.ale@renegadeinsurance.com OrgWideEmailAddress should exist.');
    
            // Schedule the job to test the execute method
            Test.startTest();
            String jobId = System.schedule('Test RI_PolicyChangeNonPaymentFollowUpEmail Job', 
                '0 0 0 15 * ?', new RI_PolicyChangeNonPaymentFollowUpEmail());
            Test.stopTest();
    
            // Verify results
            List<VRNA__Change_Request_Endorsement__c> endorsements = [
                SELECT Types_of_Email_Sent__c 
                FROM VRNA__Change_Request_Endorsement__c
                WHERE VRNA__Status__c = 'Finished'
            ];
    
            System.assertEquals(1, endorsements.size());
            System.assert(endorsements[0].Types_of_Email_Sent__c.contains('NP_1_DAY'), 
                'Email type should have been updated to include NP_1_DAY.');
    
            // Verify that an email was sent
            List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
            System.assertEquals(1, sentEmails.size(), 'One email should have been sent.');
       // }
    }
}