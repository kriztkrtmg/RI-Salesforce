@IsTest
private class RI_RNQ_QueryHelper_TEST {

    @TestSetup
    static void setupData() {

        Account acct = RI_TestUtility.createAccount('Test Account1');
        acct.ShippingStreet = 'Street1';
        acct.ShippingPostalCode = '10101';
        acct.ShippingStateCode = 'GA';
        
        Account carrierAcct = RI_TestUtility.createCarrierAccount('Test CarrierAccount1');
        List<Account> accountsToInsert = new List<Account>{ acct, carrierAcct };
        insert accountsToInsert;
        
        Property__c property = RI_TestUtility.createProperty(acct.Id);
        property.Property_Street__c = 'Street1';
        property.Property_Postal_Code__c = '10101';
        property.Property_State__c = 'GA';
        insert property;
        
        Carrier_Attribute__c carrierAttribute = RI_TestUtility.createCarrierAttribute(carrierAcct.Id, 'SAFECO', 'Homeowners', 'GA');
        insert carrierAttribute;
    }

    @IsTest
    static void testGetCarrierAttributeBaseQuery() {
        Test.startTest();
        String query = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();
        System.assert(query.startsWith('SELECT Carrier__c'), 'Query should start with SELECT');
        Test.stopTest();
    }

    @IsTest
    static void testFetchCarrierAttributesWithFilter() {
        RI_RNQ_CarrierAttributeDto dto = new RI_RNQ_CarrierAttributeDto();
        dto.stateCode = 'GA';
        dto.policyType = 'Homeowners';
        dto.carrierCodes = new List<String>{ 'SAFECO' };
        dto.policyDepartment = 'Personal';
        dto.raterAvailable = true;

        String baseQuery = RI_RNQ_QueryHelper.getCarrierAttributeBaseQuery();
        Test.startTest();
        List<Carrier_Attribute__c> result = RI_RNQ_QueryHelper.fetchCarrierAttributes(dto, baseQuery);
        System.assertNotEquals(0, result.size(), 'Expected at least one carrier attribute result');
        Test.stopTest();
    }

    @IsTest
    static void testGetFirstHeaderLabel() {
        String lob = 'HOME';
        Test.startTest();
        String label = RI_RNQ_QueryHelper.getFirstHeaderLabel(lob);
        System.assert(String.isNotBlank(label), 'Label should not be blank');
        Test.stopTest();
    }

    @IsTest
    static void testGetPropertyAssetFromAccount() {
        Account acct = [SELECT Id FROM Account LIMIT 1];
        Test.startTest();
        Id propertyId = RI_RNQ_QueryHelper.getPropertyAssetFromAccount(acct.Id);
        System.assertNotEquals(null, propertyId, 'Property ID should not be null');
        Test.stopTest();
    }

    @IsTest
    static void testGetPropertyAssetFromAccountNullAccount() {
        Test.startTest();
        Id result = RI_RNQ_QueryHelper.getPropertyAssetFromAccount(null);
        System.assertEquals(null, result);
        Test.stopTest();
    }
}