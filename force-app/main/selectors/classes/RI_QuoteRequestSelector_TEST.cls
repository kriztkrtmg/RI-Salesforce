/**
 * @description Test class for RI_QuoteRequestSelector.
 *              Covers getRequestById and getRequestsForPolicy with
 *              positive, negative, and mocked-data scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_QuoteRequestSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('QuoteRequest Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        Quote_Request__c qr = RI_TestUtility.createQuoteRequest();
        qr.Policy__c = policy.Id;
        insert qr;
    }

    @isTest
    static void testGetRequestByIdPositive() {
        Quote_Request__c qr = [SELECT Id FROM Quote_Request__c LIMIT 1];

        Test.startTest();
        List<Quote_Request__c> result = RI_QuoteRequestSelector.getRequestById(qr.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 quote request by Id');
        System.assertEquals(qr.Id, result[0].Id, 'Quote request Id mismatch');
    }

    @isTest
    static void testGetRequestByIdNotFound() {
        RI_QuoteRequestSelector.mockedData = new List<Quote_Request__c>();

        Test.startTest();
        List<Quote_Request__c> result = RI_QuoteRequestSelector.getRequestById(
            RI_TestUtility.getFakeId(Quote_Request__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 quote requests for fake Id');
    }

    @isTest
    static void testGetRequestsForPolicyPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        List<Quote_Request__c> result = RI_QuoteRequestSelector.getRequestsForPolicy(policy.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 quote request for policy');
        System.assertEquals(policy.Id, result[0].Policy__c, 'Policy Id mismatch on quote request');
    }

    @isTest
    static void testGetRequestsForPolicyNoResults() {
        Account account = RI_TestUtility.createAccount('Empty Quote Policy Account');
        insert account;
        VRNA__Policy__c emptyPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert emptyPolicy;

        Test.startTest();
        List<Quote_Request__c> result = RI_QuoteRequestSelector.getRequestsForPolicy(emptyPolicy.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 quote requests for policy with none');
    }

    @isTest
    static void testGetRequestsForPolicyWithMockedData() {
        Quote_Request__c mockQr = new Quote_Request__c(
            Carrier_Codes__c = 'MOCK_CARRIER',
            Line_of_Business_Type__c = 'AUTO'
        );
        RI_QuoteRequestSelector.mockedData = new List<Quote_Request__c>{ mockQr };

        Test.startTest();
        List<Quote_Request__c> result = RI_QuoteRequestSelector.getRequestsForPolicy(
            RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked quote request');
        System.assertEquals('MOCK_CARRIER', result[0].Carrier_Codes__c, 'Carrier code mismatch');
    }

    @isTest
    static void testGetRequestsForPolicyBulk() {
        Account account = RI_TestUtility.createAccount('Bulk QuoteRequest Account');
        insert account;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        List<Quote_Request__c> requests = new List<Quote_Request__c>();
        for (Integer i = 0; i < 200; i++) {
            Quote_Request__c qr = RI_TestUtility.createQuoteRequest();
            qr.Policy__c = policy.Id;
            requests.add(qr);
        }
        RI_QuoteRequestSelector.mockedData = requests;

        Test.startTest();
        List<Quote_Request__c> result = RI_QuoteRequestSelector.getRequestsForPolicy(policy.Id);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 mocked quote requests');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
