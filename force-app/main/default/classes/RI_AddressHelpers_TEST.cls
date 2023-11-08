@IsTest
public class RI_AddressHelpers_TEST {
    
    @IsTest
    static void shouldReturnGoogleAddressPayload() {
        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = RI_TestUtility.getMockedDetailsResponse();
        
        Map<String, String> addressMap = RI_AddressHelpers.buildGoogleAddressPayload(response);
        System.assertEquals(8, addressMap.size(), 'Should return map of address components of size 8.');
        System.assertEquals('010 Unit 420', addressMap.get('street'), 'Should return street as combination of street and apartment number');
        
    }

    @IsTest
    static void shouldReturnAddressMapFromObject() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;
        
        Id prospectivePlRecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName().get('Prospective_PL').getRecordTypeId();

        Property__c property = new Property__c();;
        property.Property_Street__c  = 'My Street';
        property.Property_State__c  = 'GA';
        property.Property_Postal_Code__c  = '00100';
        property.Property_City__c  = 'Dangerous';
        property.Property_County__c  = 'Red Light';
        property.Property_Country__c   = 'USA';
        property.Account__c = account.Id;
        insert property;

        Contact contact = RI_TestUtility.createContact();
        contact.Id = null;
        insert contact;

        Map<String,String> addressMap = RI_AddressHelpers.pullAddressFromObjectWithPrefix(property, 'Property');
        System.assertEquals(7, addressMap.size(), 'Should return address map of size 7.');
        System.assertEquals('Red Light', addressMap.get('county'), 'Should return county as `Red Light`.');

        Map<String,String> emptyAddressMap = RI_AddressHelpers.pullAddressFromObjectWithPrefix(contact, 'Mailing');
        System.assert(emptyAddressMap.get('county') == null, 'Should not return county for Mailing type.');

    }

    @IsTest
    static void shouldTranslateFromPayload() {
        Map<String,String> addressData = new Map<String,String>();
        addressData.put('line1', 'Local Street');

        Map<String,Object> addressMap = RI_AddressHelpers.translateFromPayload(addressData);
        System.assertEquals('Local Street', addressMap.get('street'), 'Should return street from line1.');
        System.assertEquals('US', addressMap.get('country'), 'Should return country as US.');
        System.assert(addressMap.get('city') == null, 'Should not return city from address data.');

    }

    @IsTest
    static void shouldBuildFormattedStreet() {
        String street = '123 South East Dangerous Road';

        String formattedStreet = RI_AddressHelpers.buildFormattedStreet(street);
        System.assertEquals('123 s e Dangerous rd', formattedStreet, 'Should return formatted street.');

    }
    
}