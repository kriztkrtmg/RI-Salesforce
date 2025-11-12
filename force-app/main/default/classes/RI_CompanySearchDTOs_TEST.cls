/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 11-12-2025
 * @last modified by  : Sankalpa KC
 **/
@IsTest
private class RI_CompanySearchDTOs_TEST {
    /**
     * @description Test PaginatedCompanySearchResponse constructor and properties
     */
    @IsTest
    static void testPaginatedCompanySearchResponse() {
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = new RI_CompanySearchDTOs.PaginatedCompanySearchResponse();

        System.assertNotEquals(null, paginatedResponse.data, 'Data list should be initialized');
        System.assertNotEquals(null, paginatedResponse.pagination, 'Pagination should be initialized');
        System.assertEquals(0, paginatedResponse.data.size(), 'Data list should be empty initially');

        // Test adding data
        RI_CompanySearchDTOs.CompanySearchResponse company = new RI_CompanySearchDTOs.CompanySearchResponse();
        company.companyName = 'Test Company';
        paginatedResponse.data.add(company);

        System.assertEquals(1, paginatedResponse.data.size(), 'Should have one company');
        System.assertEquals('Test Company', paginatedResponse.data[0].companyName, 'Company name should match');
    }

    /**
     * @description Test PaginationInfo constructor and properties
     */
    @IsTest
    static void testPaginationInfo() {
        RI_CompanySearchDTOs.PaginationInfo pagination = new RI_CompanySearchDTOs.PaginationInfo();

        // Test default values
        System.assertEquals(0, pagination.offset, 'Offset should default to 0');
        System.assertEquals(0, pagination.pageSize, 'Page size should default to 0');
        System.assertEquals(0, pagination.total, 'Total should default to 0');
        System.assertEquals(false, pagination.hasMore, 'HasMore should default to false');

        // Test setting values
        pagination.offset = 10;
        pagination.pageSize = 20;
        pagination.total = 100;
        pagination.hasMore = true;

        System.assertEquals(10, pagination.offset, 'Offset should be set');
        System.assertEquals(20, pagination.pageSize, 'Page size should be set');
        System.assertEquals(100, pagination.total, 'Total should be set');
        System.assertEquals(true, pagination.hasMore, 'HasMore should be set');
    }

    /**
     * @description Test ContactInformation properties
     */
    @IsTest
    static void testContactInformation() {
        RI_CompanySearchDTOs.ContactInformation contacts = new RI_CompanySearchDTOs.ContactInformation();

        contacts.service = 'service@example.com';
        contacts.claims = 'claims@example.com';
        contacts.underwriting = 'underwriting@example.com';
        contacts.fax = '555-1234';

        System.assertEquals('service@example.com', contacts.service, 'Service should match');
        System.assertEquals('claims@example.com', contacts.claims, 'Claims should match');
        System.assertEquals('underwriting@example.com', contacts.underwriting, 'Underwriting should match');
        System.assertEquals('555-1234', contacts.fax, 'Fax should match');
    }

    /**
     * @description Test OvernightAddress properties
     */
    @IsTest
    static void testOvernightAddress() {
        RI_CompanySearchDTOs.OvernightAddress address = new RI_CompanySearchDTOs.OvernightAddress();

        address.street = '456 Overnight St';
        address.city = 'New York';
        address.state = 'NY';
        address.zip = '10001';
        address.zip4 = '1234';
        address.country = 'United States';

        System.assertEquals('456 Overnight St', address.street, 'Street should match');
        System.assertEquals('New York', address.city, 'City should match');
        System.assertEquals('NY', address.state, 'State should match');
        System.assertEquals('10001', address.zip, 'Zip should match');
        System.assertEquals('1234', address.zip4, 'Zip4 should match');
        System.assertEquals('United States', address.country, 'Country should match');
    }

    /**
     * @description Test CarrierAttribute properties
     */
    @IsTest
    static void testCarrierAttribute() {
        RI_CompanySearchDTOs.CarrierAttribute attr = new RI_CompanySearchDTOs.CarrierAttribute();
        attr.lobType = 'Homeowners';
        System.assertNotEquals(null, attr.details, 'Should be initialized');
    }

    /**
     * @description Test AttributeDetail properties
     */
    @IsTest
    static void testAttributeDetail() {
        RI_CompanySearchDTOs.AttributeDetail detail = new RI_CompanySearchDTOs.AttributeDetail();
        detail.state = 'OH';
        detail.lob = 'Homeowners';
    }
    /**
     * @description Test PaginatedCompanySearchResponse JSON serialization
     */
    @IsTest
    static void testPaginatedCompanySearchResponseSerialization() {
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = new RI_CompanySearchDTOs.PaginatedCompanySearchResponse();

        RI_CompanySearchDTOs.CompanySearchResponse company = new RI_CompanySearchDTOs.CompanySearchResponse();
        company.companyName = 'Test Company';
        paginatedResponse.data.add(company);

        paginatedResponse.pagination.offset = 0;
        paginatedResponse.pagination.pageSize = 10;
        paginatedResponse.pagination.total = 1;
        paginatedResponse.pagination.hasMore = false;

        String json = JSON.serialize(paginatedResponse);
        System.assertNotEquals(null, json, 'JSON should not be null');
        System.assert(json.contains('Test Company'), 'JSON should contain company name');
        System.assert(json.contains('"offset":0'), 'JSON should contain offset');
    }

    /**
     * @description Test PaginatedCompanySearchResponse JSON deserialization
     */
    @IsTest
    static void testPaginatedCompanySearchResponseDeserialization() {
        String jsonData = '{"data":[{"companyName":"Test Company"}],"pagination":{"offset":0,"pageSize":10,"total":1,"hasMore":false}}';

        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            jsonData,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        System.assertNotEquals(null, paginatedResponse, 'Response should not be null');
        System.assertEquals(1, paginatedResponse.data.size(), 'Should have one company');
        System.assertEquals('Test Company', paginatedResponse.data[0].companyName, 'Company name should match');
        System.assertEquals(0, paginatedResponse.pagination.offset, 'Offset should match');
        System.assertEquals(10, paginatedResponse.pagination.pageSize, 'Page size should match');
    }

    /**
     * @description Test ContactInformation in CompanySearchResponse
     */
    @IsTest
    static void testContactInformationInResponse() {
        RI_CompanySearchDTOs.CompanySearchResponse response = new RI_CompanySearchDTOs.CompanySearchResponse();

        System.assertNotEquals(null, response.contacts, 'Contacts should be initialized');

        response.contacts.service = 'service@test.com';
        response.contacts.claims = 'claims@test.com';

        System.assertEquals('service@test.com', response.contacts.service, 'Service should match');
        System.assertEquals('claims@test.com', response.contacts.claims, 'Claims should match');
    }

    /**
     * @description Test OvernightAddress in CompanySearchResponse
     */
    @IsTest
    static void testOvernightAddressInResponse() {
        RI_CompanySearchDTOs.CompanySearchResponse response = new RI_CompanySearchDTOs.CompanySearchResponse();

        System.assertNotEquals(null, response.overnightAddress, 'Overnight address should be initialized');

        response.overnightAddress.street = '789 Overnight Blvd';
        response.overnightAddress.city = 'Los Angeles';

        System.assertEquals('789 Overnight Blvd', response.overnightAddress.street, 'Street should match');
        System.assertEquals('Los Angeles', response.overnightAddress.city, 'City should match');
    }
}
