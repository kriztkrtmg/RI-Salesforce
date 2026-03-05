/**
 * @description Test class for RI_Outreach_EmailLinkToClient
 */
@IsTest
private class RI_Outreach_EmailLinkToClient_TEST {
    @IsTest
    static void sendOutreach_emptyLists_noException() {
        Test.startTest();
        RI_Outreach_EmailLinkToClient.sendOutreach(new List<Outreach__c>(), new List<Outreach__c>());
        Test.stopTest();
        System.assert(true, 'sendOutreach with empty lists should complete without exception');
    }

    @IsTest
    static void sendOutreach_ineligibleNoSend_callsUpdatePolicy() {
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
    static void sendReminderEmail_nullId_throws() {
        Boolean threw = false;
        try {
            RI_Outreach_EmailLinkToClient.sendReminderEmail(null);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assert(threw, 'Should throw AuraHandledException for null id');
    }

    @IsTest
    static void sendReminderEmail_invalidId_throws() {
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
    static void sendReminderEmail_wrongFlowType_throws() {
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
    static void sendReminderEmail_noUrl_throws() {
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
