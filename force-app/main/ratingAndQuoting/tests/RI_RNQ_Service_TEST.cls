@isTest
public class RI_RNQ_Service_TEST {
    
    @TestSetup
    static void setupData() {

        Account acct = RI_TestUtility.createAccount('Test Account1');
        insert acct;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__House__c = true;
        policy.VRNA__Agency__c = null;
        policy.VRNA__Branch__c = null;
        insert policy;
    }

    @isTest
    static void testGetLOBCarriers() {

        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(
            Renegade_Base_URL__c = 'https://test.renegade.com'
        );
        insert settings;

        Test.setMock(HttpCalloutMock.class, new RI_RNQ_ApiMock.CarrierHttpMock());

        Test.startTest();
        List<RI_LOBCarrier> carriers = RI_RNQ_Service.getLOBCarriers('HOME', 'GA');
        Test.stopTest();

        System.assertEquals(2, carriers.size(), 'Should return 2 carriers');
    }
    
    @isTest
    static void testQuoteRequestRecordBuilder() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Policy_Type__c FROM VRNA__Policy__c LIMIT 1];
        RI_RNQ_QuoteRequestDto dto = RI_TestUtility.createQuoteRequestDto(policy);
        
        Test.startTest();
        Quote_Request__c qr = RI_RNQ_Service.quoteRequestRecordBuilder(dto, acct.Id);
        Test.stopTest();
        
        System.assertEquals(policy.VRNA__Policy_Type__c, qr.Policy_Type__c, 'Policy type must be same for policy and quote request');   
    }
}