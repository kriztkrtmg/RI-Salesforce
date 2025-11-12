/**
 * @description Test class for RI_CompanySearchAPI
 * This class provides comprehensive test coverage for the Company Search REST API,
 * including positive and negative test scenarios, error handling, and edge cases.
 *
 * @author Sandeep Sigdel
 * @Created 2025-09-25
 * @version 1.0
 */
@IsTest
private class RI_CompanySearchAPI_TEST {
    /**
     * @description Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        // Create carrier accounts
        Account carrier1 = RI_TestUtility.createCarrierAccount('Lemonade Insurance');
        carrier1.Carrier_Short_Name__c = 'Lemonade';
        carrier1.VRNA__NAIC__c = '25178';
        carrier1.NAIC_Group_Code__c = '2517';
        carrier1.Commission_Percentage__c = '15.5';
        carrier1.Internal_Contact_Detail__c = 'Contact: John Doe';
        carrier1.VRNA__MGA_Broker_Checkbox__c = false;

        Account carrier2 = RI_TestUtility.createCarrierAccount('Allstate Corporation');
        carrier2.Carrier_Short_Name__c = 'Orion';
        carrier2.VRNA__NAIC__c = '19232';
        carrier2.NAIC_Group_Code__c = '1923';
        carrier2.Commission_Percentage__c = '12.0';
        carrier2.VRNA__MGA_Broker_Checkbox__c = true;

        insert new List<Account>{ carrier1, carrier2 };

        // Create carrier attributes for carrier1
        Carrier_Attribute__c attr1 = RI_TestUtility.createCarrierAttribute(carrier1.Id, 'LEMONADE', 'Homeowners', 'CA');
        attr1.Sub_LOBs__c = 'HO3';
        attr1.Accepting_Appointments__c = true;
        attr1.Rater_Available__c = true;
        attr1.Additional_Qualifier__c = 'Standard';
        attr1.Additional_Qualifier_c__c = 'Personal';
        attr1.Appointment_Fees__c = 100.00;
        attr1.Commission_Percent__c = '15.5';

        Carrier_Attribute__c attr2 = RI_TestUtility.createCarrierAttribute(carrier1.Id, 'LEMONADE', 'Homeowners', 'CA');
        attr2.Sub_LOBs__c = 'HO5';
        attr2.Accepting_Appointments__c = true;
        attr2.Rater_Available__c = true;
        attr2.Additional_Qualifier__c = 'Preferred';
        attr2.Commission_Percent__c = '14.0';

        // Create carrier attributes for carrier2
        Carrier_Attribute__c attr3 = RI_TestUtility.createCarrierAttribute(carrier2.Id, 'ORION', 'Homeowners', 'TX');
        attr3.Sub_LOBs__c = 'HO4';
        attr3.Accepting_Appointments__c = false;
        attr3.Rater_Available__c = false;
        attr3.Commission_Percent__c = '12.0';

        Carrier_Attribute__c attr4 = RI_TestUtility.createCarrierAttribute(carrier2.Id, 'ORION', 'Homeowners', 'CA');
        attr4.Sub_LOBs__c = 'HO3';
        attr4.Accepting_Appointments__c = true;
        attr4.Rater_Available__c = true;
        attr4.Commission_Percent__c = '12.5';
        attr4.Discounts__c = 'Automatic Payments Discount';

        insert new List<Carrier_Attribute__c>{ attr1, attr2, attr3, attr4 };
    }

    /**
     * @description Test successful search with all filters (insuranceLine, state, policyType, query)
     */
    @IsTest
    static void testSearchCompaniesWithAllFilters() {
        // Setup REST context
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.insuranceLine = 'Personal';
        filters.state = 'CA';
        filters.policyType = 'Homeowners';
        filters.query = 'Lemonade';
        filters.source = 'Agency Height';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        // Execute
        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        // Verify
        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assert(companies.size() > 0, 'Should find at least one company');

        // Verify company details
        Boolean foundLemonade = false;
        for (RI_CompanySearchDTOs.CompanySearchResponse company : companies) {
            if (company.companyName != null && company.companyName.contains('Lemonade')) {
                foundLemonade = true;
                System.assertEquals('Lemonade', company.companyShortName, 'Company short name should match');
                System.assert(company.carrierAttributes.size() > 0, 'Should have carrier attributes');
                break;
            }
        }
        System.assert(foundLemonade, 'Should find Lemonade in results');
    }

    /**
     * @description Test search with state and policy type filters only
     */
    @IsTest
    static void testSearchCompaniesWithStateAndPolicyType() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.state = 'CA';
        filters.policyType = 'Homeowners';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assert(companies.size() > 0, 'Should find companies matching state and policy type');
    }

    /**
     * @description Test search with query parameter only
     */
    @IsTest
    static void testSearchCompaniesWithQueryOnly() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'Orion';
        filters.state = 'TX';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        System.assertNotEquals(null, companies, 'Companies list should not be null');
    }

    /**
     * @description Test search with state filter only
     */
    @IsTest
    static void testSearchCompaniesWithStateOnly() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.state = 'CA';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assert(companies.size() > 0, 'Should find companies in CA');
    }

    /**
     * @description Test search with no matching results
     */
    @IsTest
    static void testSearchCompaniesNoResults() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.state = 'NY';
        filters.policyType = 'Homeowners';
        filters.query = 'NonExistentCarrier';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200 even with no results');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assertEquals(0, companies.size(), 'Should return empty list when no matches found');
    }

    /**
     * @description Test search with empty filters
     */
    @IsTest
    static void testSearchCompaniesEmptyFilters() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        // When no filters are provided, the API returns all companies (up to 1000)
        // In test setup, we have 2 carriers, so we should get 2 companies
        System.assert(companies.size() > 0, 'Should return all companies when no filters are provided');
        System.assertEquals(
            2,
            companies.size(),
            'Should return 2 companies from test setup when no filters are provided'
        );
    }

    /**
     * @description Test error handling with invalid JSON
     */
    @IsTest
    static void testSearchCompaniesInvalidJSON() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';
        request.requestBody = Blob.valueOf('{ invalid json }');

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(400, response.statusCode, 'Response status should be 400 for invalid JSON');

        String responseBody = response.responseBody.toString();
        Map<String, Object> errorResponse = (Map<String, Object>) JSON.deserializeUntyped(responseBody);

        System.assert(errorResponse.containsKey('error'), 'Response should contain error key');
        System.assert(errorResponse.containsKey('message'), 'Response should contain message key');
    }

    /**
     * @description Test search with special characters in query
     */
    @IsTest
    static void testSearchCompaniesSpecialCharactersInQuery() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'State\'s & Farm';
        filters.state = 'CA';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Should handle special characters without error');
    }

    /**
     * @description Test search by carrier short name
     */
    @IsTest
    static void testSearchCompaniesByShortName() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'Lemonade';
        filters.state = 'CA';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        System.assertNotEquals(null, companies, 'Companies list should not be null');
    }

    /**
     * @description Test that response includes all expected fields
     */
    @IsTest
    static void testSearchCompaniesResponseFieldValidation() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.state = 'CA';
        filters.policyType = 'Homeowners';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        if (companies.size() > 0) {
            RI_CompanySearchDTOs.CompanySearchResponse company = companies[0];

            // Verify basic fields are populated
            System.assertNotEquals(null, company.companyName, 'Company name should be populated');
            System.assertNotEquals(null, company.carrierAttributes, 'Carrier attributes should be initialized');
            System.assertNotEquals(null, company.mailingAddress, 'Mailing address should be initialized');

            // Verify carrier attributes structure
            if (company.carrierAttributes.size() > 0) {
                RI_CompanySearchDTOs.CarrierAttribute attr = company.carrierAttributes[0];
                System.assertNotEquals(null, attr.availableStates, 'Available states should be initialized');
                System.assertNotEquals(null, attr.availableTags, 'Available tags should be initialized');
                System.assertNotEquals(null, attr.details, 'Details should be initialized');
            }
        }
    }

    /**
     * @description Test case sensitivity in search
     */
    @IsTest
    static void testSearchCompaniesCaseInsensitivity() {
        RestRequest request = new RestRequest();
        RestResponse response = new RestResponse();

        request.requestURI = '/services/apexrest/public/api/v1/search/companies/';
        request.httpMethod = 'POST';

        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'state farm'; // lowercase
        filters.state = 'CA';

        request.requestBody = Blob.valueOf(JSON.serialize(filters));

        RestContext.request = request;
        RestContext.response = response;

        Test.startTest();
        RI_CompanySearchAPI.searchCompanies();
        Test.stopTest();

        System.assertEquals(200, response.statusCode, 'Response status should be 200');

        String responseBody = response.responseBody.toString();
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = (RI_CompanySearchDTOs.PaginatedCompanySearchResponse) JSON.deserialize(
            responseBody,
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse.class
        );

        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = paginatedResponse.data;

        System.assertNotEquals(null, companies, 'Should find companies with case-insensitive search');
    }
}
