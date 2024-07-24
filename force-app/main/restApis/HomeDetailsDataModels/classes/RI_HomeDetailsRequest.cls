@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_HomeDetailsRequest {
    public String typeCode,
        line1,
        line2,
        city,
        county,
        stateOrProvinceCode,
        postalCode,
        countryCode;
    public Decimal latitude,
        longitude;

    public RI_HomeDetailsRequest(){}
    
    public RI_HomeDetailsRequest(Property__c property) {
        typeCode = 'MAILING_ADDRESS';
        line1 = property.Property_Street__c;
        line2 = property.Property_Street_Line_2__c;
        String[] fullStreetAddress = String.isNotBlank(line1) ? line1.split(' ') : new String[0];
        if(!fullStreetAddress.isEmpty() && fullStreetAddress[0].isNumeric()){ // we have a street number out front
            line2 = fullStreetAddress[0]; // street number
            fullStreetAddress[0] = ''; // remove street number for final join
            line1 = String.join(fullStreetAddress, ' ');
        }
        city = property.Property_City__c;
        stateOrProvinceCode = property.Property_State__c;
        county = property.County__c;
        postalCode = property.Property_Postal_Code__c;
        latitude = property.Latitude_Longitude__Latitude__s;
        longitude = property.Latitude_Longitude__Longitude__s;
    }

    public RI_HomeDetailsRequest(VRNA__PL_Schedule__c property) {
        typeCode = 'MAILING_ADDRESS';
        line1 = property.VRNA__Location_PhysicalAddress_LineOne__c;
        line2 = '';
        String[] fullStreetAddress = String.isNotBlank(line1) ? line1.split(' ') : new String[0]; 
        if(!fullStreetAddress.isEmpty() && fullStreetAddress[0].isNumeric()){ // we have a street number out front
            line2 = fullStreetAddress[0];
            fullStreetAddress[0] = ''; // remove street number for final join
            line1 = String.join(fullStreetAddress, ' ');
        }
        city = property.VRNA__Location_PhysicalAddress_CityName__c;
        stateOrProvinceCode = property.VRNA__Location_PhysicalAddress_StateOrProvince__c;
        postalCode = property.VRNA__Location_PhysicalAddress_PostalCode__c;
        county = property.VRNA__Location_PhysicalAddress_CountyName__c;
    }
}