@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_CalloutServicesUtil_TEST {
    
    private static final String SHIPPING_STREET = '1212 Musgrave Street';
    private static final String SHIPPING_CITY = 'Atlanta';
    private static final String SHIPPING_STATE_CODE = 'GA';
    private static final String SHIPPING_POSTAL_CODE = '30305';
    private static final String SHIPPING_COUNTRY_CODE = 'US';
    private static final String MAILING_COUNTY = 'Fulton';

    @isTest
    public static void givenAccountWithShippingAddress_WhenBuildAddressNode_ThenReturnAddress(){
        
        Account accountRecord = new Account(
        	Name = 'Account A',
            ShippingStreet = SHIPPING_STREET,
            ShippingCity = SHIPPING_CITY,
            ShippingStateCode = SHIPPING_STATE_CODE,
            ShippingPostalCode = SHIPPING_POSTAL_CODE,
            ShippingCountryCode = SHIPPING_COUNTRY_CODE,
            Mailing_County__c = MAILING_COUNTY
        );
        insert accountRecord;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountRecord.Id, null, false);
        insert policy;
        
        Quote_Request__c quoteRequest = new Quote_Request__c(
        	Policy__c = policy.Id
        );
        insert quoteRequest;
        
        quoteRequest = [SELECT Id, Policy__c, Property__c, Policy__r.VRNA__Account__c FROM Quote_Request__c WHERE Id =: quoteRequest.Id];
        
        Map<String, String> addressNode = RI_CalloutServicesUtil.buildAddressNode(quoteRequest);
        
        System.assertEquals(SHIPPING_STREET, addressNode.get('line1'), 'The street should be correct.');
        System.assertEquals(SHIPPING_CITY, addressNode.get('city'), 'The street should be correct.');
        System.assertEquals(SHIPPING_STATE_CODE, addressNode.get('stateOrProvinceCode'), 'The street should be correct.');
        System.assertEquals(SHIPPING_POSTAL_CODE, addressNode.get('postalCode'), 'The street should be correct.');
        System.assertEquals(MAILING_COUNTY, addressNode.get('county'), 'The street should be correct.');
    }
}