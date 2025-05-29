@IsTest
public class RI_QuoteRushController_TEST {
    @TestSetup
    static void setupData() {
        RI_QuoteRush__c setting = RI_TestUtility.createQuoteRushCustomSetting();
        insert setting;

        Account acct = RI_TestUtility.createAccount('Test Account1');
        insert acct;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__House__c = true;
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        insert policy;
    }

    @IsTest
    static void testCreateLeadId() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.CreateLeadHttpMock());

        Test.startTest();
        Integer leadId = RI_QuoteRushController.getQuoteRushLeadId(acct.Id);
        Test.stopTest();

        System.assertEquals(99999, leadId, 'Expected 99999 as LeadId from QuoteRush.');
    }

    @IsTest
    static void testCreateLeadIdInvalid() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.CreateLeadHttpMockInvalid());

        Test.startTest();
        Integer leadId = RI_QuoteRushController.getQuoteRushLeadId(acct.Id);
        Test.stopTest();

        System.assertEquals(
            null,
            leadId,
            'Expected leadId to be null because the provided value could not be converted to an integer.'
        );
    }

    @IsTest
    static void testCreateLeadIdInvalidStatus() {
        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.CreateLeadHttpMockInvalidStatus());

        Test.startTest();
        Integer leadId = RI_QuoteRushController.getQuoteRushLeadId(acct.Id);
        Test.stopTest();

        System.assertEquals(null, leadId, 'Expected leadId to be null because of non 200 response status.');
    }
}
