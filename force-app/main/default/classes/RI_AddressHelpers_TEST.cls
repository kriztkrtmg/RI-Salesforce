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
        
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Homeowners';
        policy.RecordTypeId = prospectivePlRecordTypeId;
        insert policy;

        VRNA__PL_Schedule__c property = new VRNA__PL_Schedule__c();
        property.VRNA__Location_PhysicalAddress_LineOne__c = 'My Street';
        property.VRNA__Location_PhysicalAddress_StateOrProvince__c = 'GA';
        property.VRNA__Location_PhysicalAddress_PostalCode__c = '00100';
        property.VRNA__Location_PhysicalAddress_CityName__c = 'Dangerous';
        property.VRNA__Location_PhysicalAddress_CountyName__c = 'Red Light';
        property.VRNA__Policy__c = policy.Id;
        insert property;

        Contact contact = RI_TestUtility.createContact();
        contact.Id = null;
        insert contact;

        Map<String,String> addressMap = RI_AddressHelpers.pullAddressFromObjectWithPrefix(property, 'Property');
        System.assertEquals(6, addressMap.size(), 'Should return address map of size 7.');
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