/**
 * @description Helper class for address-related operations
 * This class provides methods to build Google address payloads,
 * translate address data, and format street addresses.
 * 
 * @author            : Tridev Rai
 * @group             : Address Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public class RI_AddressHelpers {
    /**
     * @description Set of street types
     */
    public static final Set<String> STREET_TYPES = new Set<String>{
        'avenue', 'circle', 'court', 'close', 'crescent',
        'drive', 'east', 'estate', 'gardens', 'grove', 'lane', 'north', 'parkway',
        'place', 'point', 'road', 'south', 'square', 'street', 'way', 'west', 'yard'
    };
    /**
     * @description Map of street types to their abbreviated forms
     */
    public static final Map<String, String> STREET_TYPE_MAPPINGS = new Map<String, String>{
        'avenue' => 'ave',
        'circle' => 'cir',
        'close' => 'cl',
        'court' => 'ct',
        'crescent' => 'cres',
        'drive' => 'dr',
        'east' => 'e',
        'estate' => 'es',
        'gardens' => 'gar',
        'grove' => 'gr',
        'lane' => 'ln',
        'north' => 'n',
        'parkway' => 'pkwy',
        'place' => 'pl',
        'point' => 'pt',
        'road' => 'rd',
        'south' => 's',
        'square' => 'sq',
        'street' => 'st',
        'way' => 'way',
        'west' => 'w',
        'yard' => 'yd'
    };

    /**
     * @description Builds a Google address payload from a Google API response
     * @param detailsResponse The Google API response containing address details
     * @return Map<String, String> Map of address components
     */
    public static Map<String, String> buildGoogleAddressPayload(RI_GoogleApiResponseClasses.GoogleDetailsResponse detailsResponse){
        List<RI_GoogleApiResponseClasses.AddressComponent> components = detailsResponse.result.address_components;
        Map<String, String> result = new Map<String, String>();
        String streetNumber = '';
        String streetName = '';
        String aptNumber = '';
        //We have to do this loop way because the components are not returned in the same way every time.
        for(RI_GoogleApiResponseClasses.AddressComponent comp : components){
            if(comp.types.contains('postal_code')){
                result.put('postalCode', comp.long_name);
            }else if(comp.types.contains('country')){
                result.put('country', comp.short_name);
            }else if(comp.types.contains('administrative_area_level_1')){
                result.put('stateCode', comp.short_name);
            }else if(comp.types.contains('administrative_area_level_2')){
                result.put('county', comp.long_name.replace('County', '').trim());
            }else if(comp.types.contains('locality')){
                result.put('city', comp.long_name);
            }else if(comp.types.contains('street_number')){
                streetNumber = comp.long_name;
            }else if(comp.types.contains('route')){
                streetName = comp.long_name;
            }else if(comp.types.contains('subpremise')){
                aptNumber = comp.long_name.toUppercase();
            }
        }
        if(String.isNotBlank(aptNumber)){
            streetName += 'Unit ' + aptNumber; //Google removes the word UNIT for search
        }
        result.put('street', streetNumber + ' ' + streetName);
        if (detailsResponse.result.geometry != null) {
            result.put('latitude', String.valueOf(detailsResponse.result.geometry.location.lat));
            result.put('longitude', String.valueOf(detailsResponse.result.geometry.location.lng));
        }
        return result;
    }

    /**
     * @description Pulls address data from an object with a given prefix
     * @param obj The SObject to pull address data from
     * @param prefix The prefix to use for the address data
     * @return Map<String, String> Map of address components
     */
    public static Map<String, String> pullAddressFromObjectWithPrefix(SObject obj, String prefix){
        // added the Shipping address for the metdata prefix type
        Map<String, String> response = new Map<String, String>();
        switch on prefix {
            when 'Mailing' {
                response.put('street', String.valueOf(obj.get('MailingStreet')));
                response.put('stateCode', String.valueOf(obj.get('MailingStateCode')));
                response.put('postalCode', String.valueOf(obj.get('MailingPostalCode')));
                response.put('country', String.valueOf(obj.get('MailingCountryCode')));
                response.put('city', String.valueOf(obj.get('MailingCity')));
            }
            when 'Shipping' {
                response.put('street', String.valueOf(obj.get('ShippingStreet')));
                response.put('stateCode', String.valueOf(obj.get('ShippingStateCode')));
                response.put('postalCode', String.valueOf(obj.get('ShippingPostalCode')));
                response.put('country', String.valueOf(obj.get('ShippingCountryCode')));
                response.put('city', String.valueOf(obj.get('ShippingCity')));
                response.put('county', String.valueOf(obj.get('Mailing_County__c')));
            }
            when 'Other' {
                response.put('street', String.valueOf(obj.get('OtherStreet')));
                response.put('stateCode', String.valueOf(obj.get('OtherStateCode')));
                response.put('postalCode', String.valueOf(obj.get('OtherPostalCode')));
                response.put('country', String.valueOf(obj.get('OtherCountryCode')));
                response.put('city', String.valueOf(obj.get('OtherCity')));
                response.put('county', String.valueOf(obj.get('Mailing_County__c')));
            }
            when 'Billing' {
                response.put('street', String.valueOf(obj.get('BillingStreet')));
                response.put('stateCode', String.valueOf(obj.get('BillingStateCode')));
                response.put('postalCode', String.valueOf(obj.get('BillingPostalCode')));
                response.put('country', String.valueOf(obj.get('BillingCountryCode')));
                response.put('city', String.valueOf(obj.get('BillingCity')));
                response.put('county', String.valueOf(obj.get('Mailing_County__c')));
            }
            when 'Property' {
                response.put('street', String.valueOf(obj.get('Property_Street__c')));
                response.put('stateCode', String.valueOf(obj.get('Property_State__c')));
                response.put('postalCode', String.valueOf(obj.get('Property_Postal_Code__c')));
                response.put('country', String.valueOf(obj.get('Property_Country__c')));
                response.put('city', String.valueOf(obj.get('Property_City__c')));
                response.put('county', String.valueOf(obj.get('Property_County__c')));
                response.put('id', String.valueOf(obj.get('Id')));
            }
            when else {
                response.put('street', String.valueOf(obj.get('Street')));
                response.put('stateCode', String.valueOf(obj.get('StateCode')));
                response.put('postalCode', String.valueOf(obj.get('PostalCode')));
                response.put('country', String.valueOf(obj.get('CountryCode')));
                response.put('city', String.valueOf(obj.get('City')));
                response.put('county', String.valueOf(obj.get('Mailing_County__c')));
            }
        }
        return response;
    }

    /**
     * @description Translates address data from a payload to a map of address components
     * @param addressData The address data to translate
     * @return Map<String, Object> Map of address components
     */
    public static Map<String, Object> translateFromPayload(Map<String, Object> addressData){
        return new Map<String, Object>{
            'street' => addressData.get('line1'),
            'city' => addressData.get('city'),
            'stateCode' => addressData.get('stateOrProvinceCode'),
            'postalCode' => addressData.get('postalCode'),
            'county' => addressData.get('county'),
            'country' => 'US'
        };
    }

    /**
     * @description Builds a formatted street address by replacing street types with their abbreviated forms
     * @param street The street address to format
     * @return String The formatted street address
     */
    public static String buildFormattedStreet(String street) {
        String formattedStreet;
        List<String> streetValues = street.split(' ');
        for (String streetVal : streetValues) {
            String updatedStreetVal;
            if (STREET_TYPES.contains(streetVal.replaceAll('[^a-zA-Z0-9\\s+]', '').toLowerCase())) {
                updatedStreetVal = STREET_TYPE_MAPPINGS.get(streetVal.replaceAll('[^a-zA-Z0-9\\s+]', '').toLowerCase());
            } else {
                updatedStreetVal = streetVal.replaceAll('[^a-zA-Z0-9\\s+]', '');
            }
            if (formattedStreet != null) {
                formattedStreet = formattedStreet + ' ' + updatedStreetVal;
            } else {
                formattedStreet = updatedStreetVal;
            }
        }
        return formattedStreet;
    }
}