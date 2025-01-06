@isTest
public class RI_PolicyChangeNonPayFollowUpEmail_TEST {
    @testSetup
    static void setupTestData() {
        // Create an Account Manager
        User accountManager = new User(
            FirstName = 'Renegade',
            LastName = 'Insurance',
            Email = 'donotreply@renegadeinsurance.com',
            Username = 'donotreply@renegadeinsurance.com',
            Alias = 'tam',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            LanguageLocaleKey = 'en_US',
            VRNA__Account_Manager__c = true,
            VRNA__Producer__c  = true
        );
        insert accountManager;
        
		Account accountEmployee = RI_TestUtility.createEmployeeAccount('Renegade Insurance', accountManager.Id);
		accountEmployee.Automated_Insured_Communication__c = true;
		accountEmployee.Type = 'Employee';
		accountEmployee.VRNA__Producers_User_Record__c = accountManager.Id;
		insert accountEmployee;

        // Create a test Account
        Account testAccount = new Account(
            Name = 'John Doe',
            VRNA__First_Name__c = 'John',
            Phone = '2345678901'
        );
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        // Create a test Contact
        Contact testContact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            AccountId = testAccount.Id,
            Email = 'john.doe@example.com'
        );
        insert testContact;

        // Create a test Billing Company
        Account billingCompany = RI_TestUtility.createCarrierAccount('Test Carrier');
        billingCompany.Carrier_Short_Name__c = 'TestCarrier';
        billingCompany.Insured_Short_Payment_Link__c = 'http://testlink.com';
        
        insert billingCompany;

        // Create a test Policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(
            VRNA__Account__c = testAccount.Id,
            VRNA__Policy_Number__c = 'P12345',
            VRNA__Policy_Type__c = 'Flood',
            VRNA__Cancellation_Date__c = Date.today().addDays(1),
            VRNA__Account_Manager__c = accountManager.Id,
            VRNA__Primary_Producer__c = accountManager.Id,
            VRNA__Status__c = 'Pending Cancellation',
            VRNA__Billing_Type__c = 'Direct',
            VRNA__Billing_Company__c = billingCompany.Id,
            CCV_Policy__c = false,
            VRNA__Effective_Date__c = Date.today().addDays(-3),
            VRNA__Expiration_Date__c = Date.today().addDays(6)
        );
        insert testPolicy;

        // Create a test Change Request Endorsement
        VRNA__Change_Request_Endorsement__c endorsement = new VRNA__Change_Request_Endorsement__c(
            VRNA__Policy__c = testPolicy.Id,
            VRNA__Status__c = 'Finished',
            VRNA__Is_Pushed__c = true,
            VRNA__Type__c = 'Cancellation',
            VRNA__Cancellation_Reason__c = 'Non-Payment',
            Types_of_Email_Sent__c = 'NP_FIRST',
            VRNA__Endorsement_Effective_Date__c  = Date.today().addDays(1)
        );
        insert endorsement;
    }

    @isTest
    static void testExecute() {
		// Retrieve an existing OrgWideEmailAddress
        OrgWideEmailAddress owea = [Select Id, Address from OrgWideEmailAddress where IsVerified = true AND Address = 'donotreply@renegadeinsurance.com'];
        System.assertNotEquals(null, owea, 'donotreply@renegadeinsurance.com OrgWideEmailAddress should exist.'); 
        
        Test.startTest();
        // Execute the schedulable class
        RI_PolicyChangeNonPaymentFollowUpEmail schedulableClass = new RI_PolicyChangeNonPaymentFollowUpEmail();
        schedulableClass.execute(null);

        // Assertions
        List<VRNA__Change_Request_Endorsement__c> updatedRecords = [
            SELECT Types_of_Email_Sent__c
            FROM VRNA__Change_Request_Endorsement__c
        ];
        System.assertEquals(1, updatedRecords.size(), 'PCH should be updated');
        System.assert(updatedRecords[0].Types_of_Email_Sent__c.contains('CF_1_DAY'), 'PCH should contain the CF_1_DAY');
        
        // Verify that an email was sent
        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(1, sentEmails.size(), 'One email should have been sent.');

        Test.stopTest();
    }
}