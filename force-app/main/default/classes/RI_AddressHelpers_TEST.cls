@IsTest
public class RI_AddressHelpers_TEST {
    
    @IsTest
    static void shouldReturnGoogleAddressPayload() {
        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = getMockedDetailsResponse();
        
        Map<String, String> addressMap = RI_AddressHelpers.buildGoogleAddressPayload(response);
        System.assertEquals(8, addressMap.size(), 'Should return map of address components of size 8.');
        System.assertEquals('010 Unit 420', addressMap.get('street'), 'Should return street as combination of street and apartment number');
        
    }

    @IsTest
    static void shouldReturnAddressMapFromObject() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        Property__c property = new Property__c();
        property.Property_Street__c = 'My Street';
        property.Property_State__c = 'GA';
        property.Property_Postal_Code__c = '00100';
        property.Property_Country__c = 'USA';
        property.Property_City__c = 'Dangerous';
        property.Property_County__c = 'Red Light';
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

    private static RI_GoogleApiResponseClasses.GoogleDetailsResponse getMockedDetailsResponse() {
        RI_GoogleApiResponseClasses.AddressComponent postalCode = new RI_GoogleApiResponseClasses.AddressComponent();
        postalCode.types = new List<String>{'postal_code'};
        postalCode.long_name = '00100';

        RI_GoogleApiResponseClasses.AddressComponent country = new RI_GoogleApiResponseClasses.AddressComponent();
        country.types = new List<String>{'country'};
        country.short_name = 'USA';

        RI_GoogleApiResponseClasses.AddressComponent stateCode = new RI_GoogleApiResponseClasses.AddressComponent();
        stateCode.types = new List<String>{'administrative_area_level_1'};
        stateCode.short_name = 'GA';

        RI_GoogleApiResponseClasses.AddressComponent county = new RI_GoogleApiResponseClasses.AddressComponent();
        county.types = new List<String>{'administrative_area_level_2'};
        county.long_name = 'DANGEROUS Galli';

        RI_GoogleApiResponseClasses.AddressComponent city = new RI_GoogleApiResponseClasses.AddressComponent();
        city.types = new List<String>{'locality'};
        city.long_name = 'Famous';

        RI_GoogleApiResponseClasses.AddressComponent streetNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        streetNumber.types = new List<String>{'street_number'};
        streetNumber.long_name = '010';

        RI_GoogleApiResponseClasses.AddressComponent aptNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        aptNumber.types = new List<String>{'subpremise'};
        aptNumber.long_name = '420';

        List<RI_GoogleApiResponseClasses.AddressComponent> addressComponents = new List<RI_GoogleApiResponseClasses.AddressComponent>();
        addressComponents.add(postalCode);
        addressComponents.add(country);
        addressComponents.add(stateCode);
        addressComponents.add(county);
        addressComponents.add(city);
        addressComponents.add(streetNumber);
        addressComponents.add(aptNumber);

        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = new RI_GoogleApiResponseClasses.GoogleDetailsResponse();
        response.result = new RI_GoogleApiResponseClasses.ResultObj();
        response.result.address_components = addressComponents;
        response.result.geometry = new RI_GoogleApiResponseClasses.Geometry();
        response.result.geometry.location = new RI_GoogleApiResponseClasses.Location();
        response.result.geometry.location.lat = 0.0;
        response.result.geometry.location.lng = 0.0;

        return response;
    }
}