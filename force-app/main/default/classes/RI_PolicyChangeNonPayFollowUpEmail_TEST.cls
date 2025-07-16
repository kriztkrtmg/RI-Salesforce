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
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1]
            .Id,
            LanguageLocaleKey = 'en_US',
            VRNA__Account_Manager__c = true,
            VRNA__Producer__c = true
        );
        insert accountManager;

        Account accountEmployee = RI_TestUtility.createEmployeeAccount('Renegade Insurance', accountManager.Id);
        accountEmployee.Automated_Insured_Communication__c = true;
        accountEmployee.Type = 'Employee';
        accountEmployee.VRNA__Producers_User_Record__c = accountManager.Id;
        insert accountEmployee;

        // Create a test Account
        Account testAccount = new Account(Name = 'John Doe', VRNA__First_Name__c = 'John', Phone = '2345678901');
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

        // Create Agency/Branch with Insured Communication enabled
        Agency_Meta__c testBranch = new Agency_Meta__c(Agency_Name__c = 'Test Branch', Insured_Communication__c = true);
        insert testBranch;

        List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();

        // Create a test Policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false);
        testPolicy.Id = null;
        testPolicy.VRNA__Policy_Number__c = 'P12345';
        testPolicy.VRNA__Policy_Type__c = 'Flood';
        testPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(1);
        testPolicy.VRNA__Account_Manager__c = accountManager.Id;
        testPolicy.VRNA__Primary_Producer__c = accountManager.Id;
        testPolicy.VRNA__Billing_Type__c = 'Direct';
        testPolicy.VRNA__Billing_Company__c = billingCompany.Id;
        testPolicy.CCV_Policy__c = false;
        testPolicy.VRNA__Effective_Date__c = Date.today().addDays(-3);
        testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(6);
        testPolicy.Related_Branch__c = testBranch.Id;
        testPolicies.add(testPolicy);

        // Create a test Policy
        VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false);
        testPolicy1.Id = null;
        testPolicy1.VRNA__Policy_Number__c = 'P12346';
        testPolicy1.VRNA__Policy_Type__c = 'Personal Auto';
        testPolicy1.VRNA__Cancellation_Date__c = Date.today().addDays(1);
        testPolicy1.VRNA__Account_Manager__c = accountManager.Id;
        testPolicy1.VRNA__Primary_Producer__c = accountManager.Id;
        testPolicy1.VRNA__Billing_Type__c = 'Direct';
        testPolicy1.VRNA__Billing_Company__c = billingCompany.Id;
        testPolicy1.CCV_Policy__c = false;
        testPolicy1.VRNA__Effective_Date__c = Date.today().addDays(-3);
        testPolicy1.VRNA__Expiration_Date__c = Date.today().addDays(6);
        testPolicy1.Payment_Type__c = 'Mortgagee Pay';
        testPolicy1.Pay_Mode__c = 'Autopay';
        testPolicy1.Related_Branch__c = testBranch.Id;
        testPolicies.add(testPolicy1);

        // Create a test Policy
        VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false);
        testPolicy2.Id = null;
        testPolicy2.VRNA__Policy_Number__c = 'P12347';
        testPolicy2.VRNA__Policy_Type__c = 'Personal Auto';
        testPolicy2.VRNA__Cancellation_Date__c = Date.today().addDays(1);
        testPolicy2.VRNA__Account_Manager__c = accountManager.Id;
        testPolicy2.VRNA__Primary_Producer__c = accountManager.Id;
        testPolicy2.VRNA__Billing_Type__c = 'Direct';
        testPolicy2.VRNA__Billing_Company__c = billingCompany.Id;
        testPolicy2.CCV_Policy__c = false;
        testPolicy2.VRNA__Effective_Date__c = Date.today().addDays(-3);
        testPolicy2.VRNA__Expiration_Date__c = Date.today().addDays(6);
        testPolicy2.Payment_Type__c = 'Mortgagee Pay';
        testPolicy2.Pay_Mode__c = 'Autopay';
        testPolicy2.Related_Branch__c = testBranch.Id;
        testPolicies.add(testPolicy2);

        insert testPolicies;

        List<VRNA__Change_Request_Endorsement__c> testEndorsements = new List<VRNA__Change_Request_Endorsement__c>();

        // Create a test Change Request Endorsement
        testEndorsements.add(RI_TestUtility.createEndorsement(testPolicy.Id));

        // Create a test Change Request Endorsement
        testEndorsements.add(RI_TestUtility.createEndorsement(testPolicy1.Id));

        // Create a test Change Request Endorsement
        VRNA__Change_Request_Endorsement__c endorsement1 = RI_TestUtility.createEndorsement(testPolicy2.Id);
        endorsement1.VRNA__Endorsement_Effective_Date__c = Date.today().addDays(5);
        testEndorsements.add(endorsement1);

        insert testEndorsements;
    }

    @isTest
    static void testNonPayFollowupEmailAndSms() {
        // Retrieve an existing OrgWideEmailAddress
        OrgWideEmailAddress owea = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE IsVerified = TRUE AND Address = 'donotreply@renegadeinsurance.com'
        ];
        System.assertNotEquals(null, owea, 'donotreply@renegadeinsurance.com OrgWideEmailAddress should exist.');

        Test.startTest();
        // Execute the schedulable class
        RI_PolicyChangeNonPaymentFollowUpEmail schedulableClass = new RI_PolicyChangeNonPaymentFollowUpEmail();
        schedulableClass.execute(null);

        // Assertions
        // Verify that an email was sent
        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(3, sentEmails.size(), 'Three emails should have been sent.');

        // Verify that SMS was sent
        List<TwilioSF__Message__c> sentSMS = [SELECT Id FROM TwilioSF__Message__c];
        System.assertEquals(3, sentSMS.size(), 'Three SMS should have been sent.');

        // Verify that events were created
        List<Event> createdEvents = [SELECT Id FROM Event];
        System.assertEquals(3, createdEvents.size(), 'Three Events should have been created.');

        Test.stopTest();
    }
}
