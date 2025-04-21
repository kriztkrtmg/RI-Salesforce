@isTest
public class RI_RNQ_Controller_TEST {
    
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
    static void testGetLobFromPolicyType() {
        String result = RI_RNQ_Controller.getLobFromPolicyType('Homeowners');
        System.assertEquals('HOME', result, 'Expected LOB for Homeowners to be HOME');
    }
    
    @isTest
    static void testGetCarriersForStateAndLOB() {
        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(
            Renegade_Base_URL__c = 'https://test.renegade.com'
        );
        insert settings;

        Test.setMock(HttpCalloutMock.class, new RI_RNQ_ApiMock.CarrierHttpMock());

        Test.startTest();
        List<RI_CarrierWrapper> carriers = RI_RNQ_Controller.getCarriersForStateAndLOB('HOME', 'FL');
        Test.stopTest();

        System.assertEquals(2, carriers.size(), 'Should return 2 carriers');
    }
    
    @isTest
    static void testGetCarrierAttribute() {
        RI_RNQ_CarrierAttributeDto dto = RI_TestUtility.createCarrierAttributeDto();
        
        Test.startTest();
        List<Carrier_Attribute__c> result = RI_RNQ_Controller.getCarrierAttribute(dto);
        Test.stopTest();
        
        System.assertEquals(0, result.size(), 'Expected no carrier attributes to be returned');
    }
    
    @isTest
    static void testSavePolicyEffectiveDate() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Agency__c, VRNA__Branch__c FROM VRNA__Policy__c LIMIT 1];
        
        Test.startTest();
        RI_RNQ_Controller.savePolicyEffectiveDate(policy.Id, Date.today());
        Test.stopTest();

        VRNA__Policy__c updated = [SELECT VRNA__Effective_Date__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(Date.today(), updated.VRNA__Effective_Date__c);
    }
    
    @isTest
    static void testCreateQuoteRequestRecord() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Policy_Type__c FROM VRNA__Policy__c LIMIT 1];
        RI_RNQ_QuoteRequestDto dto = RI_TestUtility.createQuoteRequestDto(policy);
        
        Test.startTest();
        Id qrId = RI_RNQ_Controller.createQuoteRequestRecord(dto, acct.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, qrId, 'Quote_Request__c record should be created.');   
    }

}