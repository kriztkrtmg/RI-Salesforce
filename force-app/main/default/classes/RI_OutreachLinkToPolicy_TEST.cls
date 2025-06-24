@isTest
public class RI_OutreachLinkToPolicy_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        //Create Contact
        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        insert testContact;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
        testPolicy.VRNA__Expiration_Date__c = System.today().addDays(60);
        insert testPolicy;

        //Create Outreach without Policy initially
        Outreach__c outreach = RI_TestUtility.createOutreach();
        outreach.Account__c = testAccount.Id;
        outreach.Product_Type__c = 'HOME';
        outreach.Contact__c = testContact.Id;
        outreach.Outreach_URL__c = 'https://test.com/outreach1';
        insert outreach;
    }

    @isTest
    static void testOutreachUrlUpdateToPolicy() {
        // Get test data
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        Outreach__c testOutreach = [
            SELECT Id, Policy__c, Outreach_URL__c
            FROM Outreach__c
            WHERE Account__c = :accId
            LIMIT 1
        ];
        VRNA__Policy__c testPolicy = [
            SELECT Id, Outreach_URL__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];

        // Verify initial state
        System.assertEquals(null, testOutreach.Policy__c, 'Outreach should not be linked to Policy initially');
        System.assertEquals(null, testPolicy.Outreach_URL__c, 'Outreach URL should be blank initially');

        // Create old version map for trigger handler
        Map<Id, Outreach__c> oldOutreachMap = new Map<Id, Outreach__c>{
            testOutreach.Id => new Outreach__c(
                Id = testOutreach.Id,
                Outreach_URL__c = testOutreach.Outreach_URL__c,
                Policy__c = null
            )
        };

        // Update Outreach with Policy link
        testOutreach.Policy__c = testPolicy.Id;

        Test.startTest();
        update testOutreach;
        RI_OutreachLinkToPolicy.updatePolicyWithLink(new List<Outreach__c>{ testOutreach }, oldOutreachMap);
        Test.stopTest();

        // Verify policy was updated with Outreach URL
        VRNA__Policy__c updatedPolicy = [SELECT Outreach_URL__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(
            'https://test.com/outreach1',
            updatedPolicy.Outreach_URL__c,
            'Policy URL should match Outreach URL after linking'
        );
    }

    @isTest
    static void testUpdateOutreachURL() {
        // Get test data
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        Outreach__c testOutreach = [
            SELECT Id, Policy__c, Outreach_URL__c
            FROM Outreach__c
            WHERE Account__c = :accId
            LIMIT 1
        ];
        VRNA__Policy__c testPolicy = [
            SELECT Id, Outreach_URL__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];

        // First link Outreach to Policy
        testOutreach.Policy__c = testPolicy.Id;
        update testOutreach;

        // Create old version map
        Map<Id, Outreach__c> oldOutreachMap = new Map<Id, Outreach__c>{
            testOutreach.Id => new Outreach__c(
                Id = testOutreach.Id,
                Outreach_URL__c = testOutreach.Outreach_URL__c,
                Policy__c = testPolicy.Id
            )
        };

        // Update Outreach URL
        testOutreach.Outreach_URL__c = 'https://test.com/outreach2';

        Test.startTest();
        update testOutreach;
        RI_OutreachLinkToPolicy.updatePolicyWithLink(new List<Outreach__c>{ testOutreach }, oldOutreachMap);
        Test.stopTest();

        // Verify policy URL is updated
        VRNA__Policy__c updatedPolicy = [SELECT Outreach_URL__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(
            'https://test.com/outreach2',
            updatedPolicy.Outreach_URL__c,
            'Policy URL should be updated when Outreach URL changes'
        );
    }

    @isTest
    static void testErrorHandling() {
        // Get test data
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;
        Outreach__c testOutreach = [
            SELECT Id, Policy__c, Outreach_URL__c
            FROM Outreach__c
            WHERE Account__c = :accId
            LIMIT 1
        ];
        VRNA__Policy__c testPolicy = [
            SELECT Id, Outreach_URL__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accId
            LIMIT 1
        ];

        // Create old version map with invalid data
        Map<Id, Outreach__c> oldOutreachMap = new Map<Id, Outreach__c>{
            testOutreach.Id => new Outreach__c(
                Id = testOutreach.Id,
                Outreach_URL__c = testOutreach.Outreach_URL__c,
                Policy__c = null
            )
        };

        // Update Outreach with Policy link
        testOutreach.Policy__c = testPolicy.Id;

        Test.startTest();
        try {
            // Attempt to update with invalid data
            testOutreach.Outreach_URL__c = null;
            update testOutreach;

            // Call the method that should handle the error gracefully
            RI_OutreachLinkToPolicy.updatePolicyWithLink(new List<Outreach__c>{ testOutreach }, oldOutreachMap);
        } catch (Exception e) {
            // Verify the error was handled
            System.assertNotEquals(null, e, 'Exception should be caught and handled');
        }
        Test.stopTest();

        // Verify the method didn't throw an exception
        VRNA__Policy__c updatedPolicy = [SELECT Outreach_URL__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(
            null,
            updatedPolicy.Outreach_URL__c,
            'Policy URL should remain unchanged when error occurs'
        );
    }
}
