@IsTest
private class RI_CompanySearchDTOs_TEST {
    @IsTest
    static void testFilterRequest() {
        RI_CompanySearchDTOs.FilterRequest filter = new RI_CompanySearchDTOs.FilterRequest();
        filter.insuranceLine = 'Personal';
        filter.policyType = 'Homeowners';
        System.assertEquals('Personal', filter.insuranceLine, 'Should match');
    }
    
    @IsTest
    static void testCompanySearchResponse() {
        RI_CompanySearchDTOs.CompanySearchResponse response = new RI_CompanySearchDTOs.CompanySearchResponse();
        response.companyName = 'Lemonade';
        response.insuranceLine = 'Personal';
        System.assertEquals('Lemonade', response.companyName, 'Should match');
        System.assertNotEquals(null, response.carrierAttributes, 'Should be initialized');
    }
    
    @IsTest
    static void testCarrierAttribute() {
        RI_CompanySearchDTOs.CarrierAttribute attr = new RI_CompanySearchDTOs.CarrierAttribute();
        attr.lobType = 'Homeowners';
        System.assertNotEquals(null, attr.details, 'Should be initialized');
    }
    
    @IsTest
    static void testAttributeDetail() {
        RI_CompanySearchDTOs.AttributeDetail detail = new RI_CompanySearchDTOs.AttributeDetail();
        detail.state = 'CA';
        detail.lob = 'Homeowners';
        System.assertEquals('CA', detail.state, 'Should match');
    }
    
    @IsTest
    static void testMailingAddress() {
        RI_CompanySearchDTOs.MailingAddress address = new RI_CompanySearchDTOs.MailingAddress();
        address.street = '123 Main St';
        System.assertEquals('123 Main St', address.street, 'Should match');
    }
    
    @IsTest
    static void testJSONSerialization() {
        RI_CompanySearchDTOs.FilterRequest filter = new RI_CompanySearchDTOs.FilterRequest();
        filter.insuranceLine = 'Commercial';
        String json = JSON.serialize(filter);
        System.assertNotEquals(null, json, 'Should not be null');
    }
    
    @IsTest
    static void testJSONDeserialization() {
        String jsonData = '{"insuranceLine":"Personal","policyType":"Personal Auto"}';
        RI_CompanySearchDTOs.FilterRequest filter = 
            (RI_CompanySearchDTOs.FilterRequest) JSON.deserialize(jsonData, RI_CompanySearchDTOs.FilterRequest.class);
        System.assertEquals('Personal', filter.insuranceLine, 'Should match');
    }
    
    @IsTest
    static void testNestedStructure() {
        RI_CompanySearchDTOs.CompanySearchResponse response = new RI_CompanySearchDTOs.CompanySearchResponse();
        RI_CompanySearchDTOs.CarrierAttribute attr = new RI_CompanySearchDTOs.CarrierAttribute();
        RI_CompanySearchDTOs.AttributeDetail detail = new RI_CompanySearchDTOs.AttributeDetail();
        attr.details.add(detail);
        response.carrierAttributes.add(attr);
        System.assertEquals(1, response.carrierAttributes.size(), 'Should have one');
    }
}
