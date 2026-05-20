@IsTest
private class RI_RMCalloutServicesUtil_TEST {
    private static final String CODE_A = RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS;
    private static final String CODE_B = RI_RMTestDataFactory.CARRIER_CODE_NEPTUNE;

    @IsTest
    static void buildCarrierNodeBlankcodesReturnsempty() {
        Quote_Request__c qr = new Quote_Request__c(Carrier_Codes__c = null, Quick_Quote__c = true);
        System.assertEquals(0, RI_RMCalloutServicesUtil.buildCarrierNode(qr).size());
    }

    @IsTest
    static void buildCarrierNodeCsvcodesReturnsonepercode() {
        Quote_Request__c qr = new Quote_Request__c(
            Carrier_Codes__c = CODE_A + ', ' + CODE_B,
            Quick_Quote__c = true
        );
        List<Map<String, Object>> result = RI_RMCalloutServicesUtil.buildCarrierNode(qr);
        System.assertEquals(2, result.size());
        System.assertEquals(CODE_A, result[0].get('code'));
        System.assertEquals(false, result[0].get('fullQuote'));
        System.assertEquals(CODE_B, result[1].get('code'));
    }

    @IsTest
    static void buildCarrierNodeFullquoteFlagflips() {
        Quote_Request__c qr = new Quote_Request__c(Carrier_Codes__c = CODE_A, Quick_Quote__c = false);
        System.assertEquals(true, RI_RMCalloutServicesUtil.buildCarrierNode(qr)[0].get('fullQuote'));
    }

    @IsTest
    static void buildPrismCarrierNodeAttachesagentcredential() {
        Quote_Request__c qr = new Quote_Request__c(Carrier_Codes__c = CODE_A, Quick_Quote__c = true);
        Agent_Carrier_Credential__c c = new Agent_Carrier_Credential__c(
            Username__c = 'u', Password__c = 'cipher', Sub_Code__c = '1'
        );
        Map<String, Agent_Carrier_Credential__c> creds = new Map<String, Agent_Carrier_Credential__c>{
            CODE_A => c
        };
        List<Map<String, Object>> result = RI_RMCalloutServicesUtil.buildPrismCarrierNode(qr, creds);
        System.assertEquals(1, result.size());
        Map<String, Object> ac = (Map<String, Object>) result[0].get('agentCredential');
        System.assertNotEquals(null, ac);
        System.assertEquals('u', ac.get('username'));
    }

    @IsTest
    static void buildPrismCarrierNodeNullcredentialmapSafe() {
        Quote_Request__c qr = new Quote_Request__c(Carrier_Codes__c = CODE_A, Quick_Quote__c = true);
        List<Map<String, Object>> result = RI_RMCalloutServicesUtil.buildPrismCarrierNode(qr, null);
        System.assertEquals(1, result.size());
        System.assert(!result[0].containsKey('agentCredential'));
    }

    @IsTest
    static void buildAddressNodeNopropertyandnoaccountReturnsempty() {
        Quote_Request__c qr = new Quote_Request__c();
        System.assertEquals(0, RI_RMCalloutServicesUtil.buildAddressNode(qr).size());
    }
}
