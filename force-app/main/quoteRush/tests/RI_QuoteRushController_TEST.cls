@IsTest
public class RI_QuoteRushController_TEST {
    @TestSetup
    static void setupData() {
        RI_QuoteRush__c settings = new RI_QuoteRush__c(
            Username__c = 'testuser',
            Password__c = 'testpassword',
            Api_Url__c = 'https://test.quoterush.com/api',
            Importer_Url__c = 'https://test.quoterush.com/importer'
        );
        insert settings;

        Account acct = RI_TestUtility.createAccount('Test Account1');
        insert acct;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__House__c = true;
        policy.VRNA__Policy_Type__c = 'Homeowners';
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

    @IsTest
    static void testGetLeadInfoSuccess() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Policy_Type__c, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
        policy.QuoteRush_LeadId__c = 12345;
        update policy;

        RI_QuoteRushDTO.LeadInfoWrapper wrapper = new RI_QuoteRushDTO.LeadInfoWrapper();
        wrapper.accountId = policy.VRNA__Account__c;
        wrapper.policyId = policy.Id;
        wrapper.policyType = policy.VRNA__Policy_Type__c;
        wrapper.leadId = policy.QuoteRush_LeadId__c != null ? Integer.valueOf(policy.QuoteRush_LeadId__c) : null;

        Test.setMock(HttpCalloutMock.class, new RI_QuoteRushApiMock_TEST.GetLeadInfoHttpMock());

        Test.startTest();
        Boolean leadInfoStatus = RI_QuoteRushController.syncQuoteRushLeadInfo(wrapper);
        Test.stopTest();

        System.assertEquals(true, leadInfoStatus, 'Expected successive lead info response.');
    }
}
