/**
 * @description       : Test class for RI_AgentAcquisitionFormController
 * @author            : Binod
 * @last modified on  : 05-16-2025
 **/
@isTest
public class RI_AgentAcquisitionFormController_TEST {
    @testSetup
    static void setup() {
        // Create a test Use
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

        User user = RI_TestUtility.createUser('User1Test', 'User1Test', profileId);
        user.Id = null;
        user.Username = '11.test.user.11@yopmail.com';
        user.Email = '11.test.user.11@yopmail.com';
        user.VRNA__Agency__c = 'Renegade Insurance LLC';
        user.VRNA__Branch__c = 'Platform';
        insert user;

        // Create a test Account associated with the User
        Account account = RI_TestUtility.createAccount('Test Account');
        account.VRNA__Producers_User_Record__c = user.Id;
        insert account;

        // Create a test Contact associated with the Account
        Contact contact = RI_TestUtility.createContact();
        contact.AccountId = account.Id;
        insert contact;
    }

    @isTest
    static void testCreateAgentAcquisitionOutreachForm() {
        // Retrieve the test Account
        Account testAccount = [SELECT Id, VRNA__Producers_User_Record__c FROM Account LIMIT 1];

        // Call the private method indirectly by invoking getOrCreateAgentAcquisitionOutreachForm
        Test.startTest();
        RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(
            testAccount.VRNA__Producers_User_Record__c
        );
        Test.stopTest();

        // Assert that an Outreach__c record was created
        Outreach__c createdOutreach = [
            SELECT Id, Account__c, Contact__c, Product_Type__c, Insurance_Type__c, FlowType__c
            FROM Outreach__c
            WHERE Account__c = :testAccount.Id
        ];

        System.assertNotEquals(null, createdOutreach, 'Outreach record should have been created');
        System.assertEquals('AGENT_ACQUISITION_FORM', createdOutreach.Product_Type__c, 'Product_Type__c should match');
        System.assertEquals('DEFAULT', createdOutreach.Insurance_Type__c, 'Insurance_Type__c should match');
        System.assertEquals('AGENT_ACQUISITION', createdOutreach.FlowType__c, 'FlowType__c should match');
    }

    @isTest
    static void testGetOrCreateAgentAcquisitionOutreachForm() {
        // Retrieve the test User
        User testUser = [SELECT Id FROM User WHERE Email = '11.test.user.11@yopmail.com' LIMIT 1];

        // Call the method to create an Outreach__c record
        Test.startTest();
        Outreach__c result = RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(testUser.Id);
        Test.stopTest();

        // Assert that the Outreach__c record URL was returned
        Outreach__c createdOutreach = [
            SELECT Id, Outreach_URL__c
            FROM Outreach__c
            WHERE Account__c IN (SELECT Id FROM Account WHERE VRNA__Producers_User_Record__c = :testUser.Id)
        ];
        System.assertNotEquals(null, createdOutreach, 'Outreach record should have been created');
    }

    @isTest
    static void testNoUserIdProvided() {
        // Call the method with a null User Id
        Test.startTest();
        Outreach__c result = RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(null);
        Test.stopTest();

        // Assert that no record was created
        List<Outreach__c> outreaches = [SELECT Id FROM Outreach__c];
        System.assertEquals(0, outreaches.size(), 'No Outreach__c record should be created when UserId is null');
        System.assertEquals(null, result, 'The result should be null when UserId is null');
    }

    @isTest
    static void testCreateEmployeeAccount() {
        // Create a new User
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

        User newUser = RI_TestUtility.createUser('User22', 'User22', profileId);
        newUser.Id = null;
        newUser.Username = '22test.user.22@yopmail.com';
        newUser.Email = '22test.user.22@yopmail.com';
        insert newUser;

        // Call the private method indirectly
        Test.startTest();
        RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(newUser.Id);
        Test.stopTest();

        // Assert that a new Account was created
        Account createdAccount = [
            SELECT Id, VRNA__Producers_User_Record__c
            FROM Account
            WHERE VRNA__Producers_User_Record__c = :newUser.Id
        ];
        System.assertNotEquals(null, createdAccount, 'Account should have been created for the User');
        System.assertEquals(
            newUser.Id,
            createdAccount.VRNA__Producers_User_Record__c,
            'The Account should reference the User'
        );
    }

    @isTest
    static void testRemoveOutreach() {
        // Retrieve the test Account
        Account testAccount = [SELECT Id, VRNA__Producers_User_Record__c FROM Account LIMIT 1];

        // Call the private method indirectly by invoking getOrCreateAgentAcquisitionOutreachForm
        Test.startTest();
        RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(
            testAccount.VRNA__Producers_User_Record__c
        );
        Test.stopTest();

        // Assert that an Outreach__c record was created
        Outreach__c createdOutreach = [
            SELECT Id, IsRemoved__c
            FROM Outreach__c
            WHERE Account__c = :testAccount.Id
        ];

        System.assertNotEquals(null, createdOutreach, 'Outreach record should have been created');
        RI_AgentAcquisitionFormController.removeOutreach(createdOutreach.Id);
        Outreach__c removedOutreach = [
            SELECT Id, IsRemoved__c
            FROM Outreach__c
            WHERE Id = :createdOutreach.Id
        ];
        System.assertEquals(true, removedOutreach.IsRemoved__c, 'Outreach should be marked as removed');
    }

    @isTest
    static void testSendFollowUpEmail() {
        // Retrieve the test Account
        Account testAccount = [SELECT Id, VRNA__Producers_User_Record__c FROM Account LIMIT 1];

        // Call the private method indirectly by invoking getOrCreateAgentAcquisitionOutreachForm
        RI_AgentAcquisitionFormController.getOrCreateAgentAcquisitionOutreachForm(
            testAccount.VRNA__Producers_User_Record__c
        );

        // Assert that an Outreach__c record was created
        Outreach__c createdOutreach = [
            SELECT Id, IsRemoved__c
            FROM Outreach__c
            WHERE Account__c = :testAccount.Id
        ];

        Test.startTest();
        RI_AgentAcquisitionFormController.sendFollowUpEmail(createdOutreach.Id);
        Test.stopTest();

        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];

        System.assertEquals(1, sentEmails.size(), 'One email should have been sent');
    }
}
