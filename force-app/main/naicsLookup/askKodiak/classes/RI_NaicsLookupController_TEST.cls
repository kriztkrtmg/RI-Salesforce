/**
 * @description       : Test class for RI_NaicsLookupController
 * @author            : Arijeet
 * @last modified on  : 05-12-2025
**/
@isTest
private class RI_NaicsLookupController_TEST {
    @isTest
    static void testUpdateAccountNaics() {
        // Create test Account using RI_TestUtility
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;

        // Create test NAICS code record
        VRNA__SIC_NAICS_Code__c codeRec = new VRNA__SIC_NAICS_Code__c(Name = '123456', VRNA__Description__c = 'Test NAICS Description');
        insert codeRec;

        Test.startTest();
        RI_NaicsLookupController.updateAccountNaics(acc.Id, '123456');
        Test.stopTest();

        Account updated = [SELECT VRNA__NAICS_Code__c FROM Account WHERE Id = :acc.Id];
        System.assertEquals(codeRec.Id, updated.VRNA__NAICS_Code__c, 'NAICS code lookup should be set');
    }

    @isTest
    static void testGetAskKodiakCreds() {
        // Insert custom setting
        RI_AskKodiak_Creds__c creds = new RI_AskKodiak_Creds__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            API_Key__c = 'key123',
            API_Secret__c = 'secret456'
        );
        insert creds;

        Test.startTest();
        Map<String, String> result = RI_NaicsLookupController.getAskKodiakCreds();
        Test.stopTest();

        System.assertEquals('key123', result.get('apiKey'), 'API key should match');
        System.assertEquals('secret456', result.get('apiSecret'), 'API secret should match');
    }
} 