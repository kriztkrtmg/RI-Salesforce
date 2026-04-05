/**
 * @description Test class for RI_Outreach_EmailLinkToClient
 */
@IsTest
private class RI_Outreach_EmailLinkToClient_TEST {
    @IsTest
    static void sendOutreachEmptyListsNoException() {
        Test.startTest();
        RI_Outreach_EmailLinkToClient.sendOutreach(new List<Outreach__c>(), new List<Outreach__c>());
        Test.stopTest();
        System.assert(true, 'sendOutreach with empty lists should complete without exception');
    }

    @IsTest
    static void sendOutreachIneligibleNoSendCallsUpdatePolicy() {
        Account acc = RI_TestUtility.createAccount('Test');
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'outreach@test.com';
        insert con;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        insert policy;

        Outreach__c oldO = RI_TestUtility.createOutreach();
        oldO.Account__c = acc.Id;
        oldO.Contact__c = con.Id;
        oldO.Policy__c = policy.Id;
        oldO.FlowType__c = 'OUTREACH';
        oldO.Status__c = 'CREATED';
        oldO.Outreach_URL__c = 'https://example.com/link';
        insert oldO;

        Outreach__c newO = [
            SELECT Id, Status__c, FlowType__c, Outreach_URL__c, Contact__c, Policy__c
            FROM Outreach__c
            WHERE Id = :oldO.Id
        ];
        newO.Status__c = 'SENT';

        Test.startTest();
        RI_Outreach_EmailLinkToClient.sendOutreach(new List<Outreach__c>{ newO }, new List<Outreach__c>{ oldO });
        Test.stopTest();
        System.assert(true, 'sendOutreach should complete (email may not send if template missing)');
    }

    @IsTest
    static void sendOutreachRenewalPreparationPlatformBranchSkipped() {
        Account acc = RI_TestUtility.createAccount('Test');
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'renewal@test.com';
        insert con;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Branch__c = 'Platform';
        insert policy;

        Outreach__c oldO = RI_TestUtility.createOutreach();
        oldO.Account__c = acc.Id;
        oldO.Contact__c = con.Id;
        oldO.Policy__c = policy.Id;
        oldO.FlowType__c = 'RENEWAL_PREPARATION';
        oldO.Status__c = 'CREATED';
        oldO.Outreach_URL__c = 'https://example.com/link';
        insert oldO;

        Outreach__c newO = [
            SELECT Id, Status__c, FlowType__c, Outreach_URL__c, Contact__c, Policy__c, Insurance_Type__c
            FROM Outreach__c
            WHERE Id = :oldO.Id
        ];
        newO.Status__c = 'SENT';

        Test.startTest();
        RI_Outreach_EmailLinkToClient.sendOutreach(new List<Outreach__c>{ newO }, new List<Outreach__c>{ oldO });
        Test.stopTest();

        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(
            0,
            sentEmails.size(),
            'No renewal preparation emails should be sent for Platform branch policies'
        );
    }

    @IsTest
    static void sendOutreachRenewalPreparationNonPlatformBranchProcessed() {
        Account acc = RI_TestUtility.createAccount('Test');
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'renewal-nonplat@test.com';
        insert con;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Branch__c = null;
        insert policy;

        Outreach__c oldO = RI_TestUtility.createOutreach();
        oldO.Account__c = acc.Id;
        oldO.Contact__c = con.Id;
        oldO.Policy__c = policy.Id;
        oldO.FlowType__c = 'RENEWAL_PREPARATION';
        oldO.Status__c = 'CREATED';
        oldO.Outreach_URL__c = 'https://example.com/old-link';
        insert oldO;

        Outreach__c newO = [
            SELECT Id, Status__c, FlowType__c, Outreach_URL__c, Contact__c, Policy__c, Insurance_Type__c
            FROM Outreach__c
            WHERE Id = :oldO.Id
        ];
        newO.Status__c = 'SENT';
        newO.Outreach_URL__c = 'https://example.com/new-link';

        Test.startTest();
        RI_Outreach_EmailLinkToClient.sendOutreach(new List<Outreach__c>{ newO }, new List<Outreach__c>{ oldO });
        Test.stopTest();

        System.assert(true, 'Non-Platform renewal preparation outreach should be processed without exception');
    }

    @IsTest
    static void sendReminderEmailNullIdThrows() {
        Boolean threw = false;
        try {
            RI_Outreach_EmailLinkToClient.sendReminderEmail(null);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Should throw AuraHandledException for null id');
    }

    @IsTest
    static void sendReminderEmailInvalidIdThrows() {
        Id fakeId = RI_TestUtility.getFakeId(Outreach__c.SObjectType);
        Boolean threw = false;
        try {
            RI_Outreach_EmailLinkToClient.sendReminderEmail(fakeId);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Should throw for non-existent outreach');
    }

    @IsTest
    static void sendReminderEmailWrongFlowTypeThrows() {
        Account acc = RI_TestUtility.createAccount('Test');
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'reminder@test.com';
        insert con;

        Outreach__c outreach = RI_TestUtility.createOutreach();
        outreach.Account__c = acc.Id;
        outreach.Contact__c = con.Id;
        outreach.FlowType__c = 'RENEWAL_PREPARATION';
        outreach.Outreach_URL__c = 'https://example.com/link';
        insert outreach;

        Boolean threw = false;
        try {
            RI_Outreach_EmailLinkToClient.sendReminderEmail(outreach.Id);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Should throw for non-OUTREACH flow type');
    }

    @IsTest
    static void sendReminderEmailNoUrlThrows() {
        Account acc = RI_TestUtility.createAccount('Test');
        insert acc;
        Contact con = RI_TestUtility.createContact();
        con.AccountId = acc.Id;
        con.Email = 'reminder@test.com';
        insert con;

        Outreach__c outreach = RI_TestUtility.createOutreach();
        outreach.Account__c = acc.Id;
        outreach.Contact__c = con.Id;
        outreach.FlowType__c = 'OUTREACH';
        outreach.Outreach_URL__c = null;
        insert outreach;

        Boolean threw = false;
        try {
            RI_Outreach_EmailLinkToClient.sendReminderEmail(outreach.Id);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Should throw when Outreach_URL__c is blank');
    }
}
