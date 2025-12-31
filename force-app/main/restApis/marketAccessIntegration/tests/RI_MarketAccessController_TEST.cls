/**
 * @description Test class for RI_MarketAccessController
 * @author Saurav Upreti
 * @date 2025
 */
@IsTest
private class RI_MarketAccessController_TEST {
    private static final String CARRIERS_PATH = '/api/v1/market-access/carriers';
    private static final String INVALID_PATH = '/api/v1/market-access/invalid';

    /**
     * @description Gets the test user from setup
     * @return User The test user
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Creates and executes a REST request for testing
     * @param params Map of query parameters
     * @param requestURI The request URI (defaults to CARRIERS_PATH)
     * @return RestResponse The response from the API call
     */
    private static RestResponse executeRequest(Map<String, String> params, String requestURI) {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = requestURI != null ? requestURI : CARRIERS_PATH;
        req.httpMethod = 'GET';
        if (params != null) {
            for (String key : params.keySet()) {
                req.params.put(key, params.get(key));
            }
        }
        RestContext.request = req;
        RestContext.response = res;
        
        Test.startTest();
        RI_MarketAccessController.handleGet();
        Test.stopTest();
        
        return res;
    }

    /**
     * @description Creates and executes a REST request for testing (overload with default URI)
     * @param params Map of query parameters
     * @return RestResponse The response from the API call
     */
    private static RestResponse executeRequest(Map<String, String> params) {
        return executeRequest(params, CARRIERS_PATH);
    }

    /**
     * @description Asserts successful response with carriers
     * @param res The REST response
     * @param expectedCarrierCount Minimum expected carrier count
     */
    private static void assertSuccessfulResponse(RestResponse res, Integer expectedCarrierCount) {
        System.assertEquals(200, res.statusCode, 'Status code should be 200');
        String responseBody = res.responseBody.toString();
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        Map<String, Object> data = (Map<String, Object>) responseMap.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assert(carriers.size() >= expectedCarrierCount, 'Should return at least ' + expectedCarrierCount + ' carrier(s)');
    }

    /**
     * @description Gets carrier data from response for additional assertions
     * @param res The REST response
     * @return List of carrier objects from the response
     */
    private static List<Object> getCarriersFromResponse(RestResponse res) {
        String responseBody = res.responseBody.toString();
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        Map<String, Object> data = (Map<String, Object>) responseMap.get('data');
        return (List<Object>) data.get('carriers');
    }

    /**
     * @description Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Account carrier = RI_TestUtility.createCarrierAccount('Lemonade');
            carrier.Agent_Visibility__c = true;
            carrier.Commission_Percentage__c = '<p><img src="https://renegadeinsurancellc--pandora.sandbox.file.force.com/servlet/rtaImage?eid=001Ov000011vrL5&amp;feoid=00NPY000001UjLl&amp;refid=0EMOv000002Dqqr" alt="ezlynx_applicant.png"></img></p><p><br></p><p>10-20%</p>';
            carrier.Carrier_Portal_URL__c = 'https://www.lemonade.com/';
        insert carrier;
        
        Carrier_Attribute__c carrierAttr = new Carrier_Attribute__c(
            Carrier__c = carrier.Id,
            Additional_Qualifier_c__c = 'Personal',
            Appointed_LOBs__c = 'Homeowners',
            State__c = 'GA',
            Rating__c = 'Accepting',
            Rater_Available__c = true,
                Commission_Percent__c = null,
                Promotions__c = null
        );
        insert carrierAttr;
        
            Account testAccount = RI_TestUtility.createAccount('Test Account');
            insert testAccount;
            
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            policy.VRNA__Policy_Type__c = 'Homeowners';
            policy.VRNA__Department__c = 'Personal';
        insert policy;
        
        Account employeeAccount = new Account(
            Name = 'Test Employee',
                RecordTypeId = RI_TestUtility.EMPLOYEE,
            VRNA__Producers_User_Record__c = UserInfo.getUserId(),
            VRNA__Active_Employee__c = true
        );
        insert employeeAccount;
        
            Policy_Market_Share__c marketShare = RI_TestUtility.createPolicyMarketShare(carrier.Id);
            marketShare.Market_Share__c = 12.5;
        insert marketShare;
        }
    }
    
    /**
     * @description Test getting carriers with policyId
     */
    @IsTest
    static void testGetCarriersWithPolicyId() {
        System.runAs(getTestUser()) {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Map<String, String> params = new Map<String, String>{ 'policyId' => policy.Id };
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 1);
            
            // Additional assertion to satisfy PMD
            List<Object> carriers = getCarriersFromResponse(res);
            System.assertNotEquals(null, carriers, 'Carriers list should not be null');
        }
    }

    /**
     * @description Test getting carriers with direct parameters
     */
    @IsTest
    static void testGetCarriersWithDirectParams() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{
                'riskState' => 'GA',
                'policyType' => 'Homeowners',
                'department' => 'Personal',
                'raterAvailable' => 'true'
            };
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 1);
            
            // Additional assertion to satisfy PMD
            List<Object> carriers = getCarriersFromResponse(res);
            System.assertNotEquals(null, carriers, 'Carriers list should not be null');
        }
    }

    /**
     * @description Test getting carriers with appointments included
     */
    @IsTest
    static void testGetCarriersWithAppointments() {
        System.runAs(getTestUser()) {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'includeAppointments' => 'true'
            };
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 0);
            
            List<Object> carriers = getCarriersFromResponse(res);
            if (carriers.size() > 0) {
                Map<String, Object> carrier = (Map<String, Object>) carriers[0];
                System.assert(carrier.containsKey('appointmentStatus'), 'Carrier should have appointmentStatus');
                System.assert(carrier.containsKey('setRequest'), 'Carrier should have setRequest');
            }
        }
    }

    /**
     * @description Test getting carriers with market share included
     */
    @IsTest
    static void testGetCarriersWithMarketShare() {
        System.runAs(getTestUser()) {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'includeMarketShare' => 'true'
            };
            RestResponse res = executeRequest(params);
            assertSuccessfulResponse(res, 0);
            
            List<Object> carriers = getCarriersFromResponse(res);
            if (carriers.size() > 0) {
                Map<String, Object> carrier = (Map<String, Object>) carriers[0];
                System.assert(carrier.containsKey('marketShareValue'), 'Carrier should have marketShareValue');
                System.assert(carrier.containsKey('marketShareName'), 'Carrier should have marketShareName');
            }
        }
    }

    /**
     * @description Test getting carriers with all optional parameters
     */
    @IsTest
    static void testGetCarriersWithAllParams() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'raterAvailable' => 'true',
                'includeAppointments' => 'true',
                'includeMarketShare' => 'true'
            };
            RestResponse res = executeRequest(params);
            System.assertEquals(200, res.statusCode, 'Status code should be 200');
            String responseBody = res.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            System.assertEquals('Carriers retrieved successfully', responseMap.get('message'), 'Message should match');
            System.assert(responseMap.containsKey('data'), 'Response should contain data');
        }
    }

    /**
     * @description Test missing required parameters
     */
    @IsTest
    static void testGetCarriersMissingRequiredParams() {
        System.runAs(getTestUser()) {
            RestResponse res = executeRequest(null);
            System.assertEquals(400, res.statusCode, 'Status code should be 400 for bad request');
        }
    }

    /**
     * @description Test invalid policyId
     */
    @IsTest
    static void testGetCarriersInvalidPolicyId() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{ 'policyId' => 'a0WOv0000000000AAA' };
            RestResponse res = executeRequest(params);
            System.assertNotEquals(200, res.statusCode, 'Status code should not be 200');
        }
    }

    /**
     * @description Test invalid path
     */
    @IsTest
    static void testGetCarriersInvalidPath() {
        System.runAs(getTestUser()) {
            RestResponse res = executeRequest(null, INVALID_PATH);
            System.assertEquals(404, res.statusCode, 'Status code should be 404');
        }
    }

    /**
     * @description Test getting carriers with no results
     */
    @IsTest
    static void testGetCarriersNoResults() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{
                'riskState' => 'XX',
                'policyType' => 'Homeowners',
                'department' => 'Personal'
            };
            RestResponse res = executeRequest(params);
            System.assertEquals(200, res.statusCode, 'Status code should be 200 even with no results');
            String responseBody = res.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            Map<String, Object> data = (Map<String, Object>) responseMap.get('data');
            Integer totalCount = (Integer) data.get('totalCount');
            System.assertEquals(0, totalCount, 'Total count should be 0');
        }
    }

    /**
     * @description Test getting carriers with raterAvailable=false
     */
    @IsTest
    static void testGetCarriersWithRaterAvailableFalse() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{
                'riskState' => 'GA',
                'policyType' => 'Homeowners',
                'department' => 'Personal',
                'raterAvailable' => 'false'
            };
            RestResponse res = executeRequest(params);
            System.assertEquals(200, res.statusCode, 'Status code should be 200');
        }
    }

    /**
     * @description Test getting carriers without appointments
     */
    @IsTest
    static void testGetCarriersWithoutAppointments() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Map<String, String> params = new Map<String, String>{
                'policyId' => policy.Id,
                'includeAppointments' => 'false'
            };
            RestResponse res = executeRequest(params);
            System.assertEquals(200, res.statusCode, 'Status code should be 200');
        }
    }

    /**
     * @description Test parsePolicyTypes with multiple policy types
     */
    @IsTest
    static void testParsePolicyTypesMultiple() {
        System.runAs(getTestUser()) {
            List<String> result = RI_MarketAccessPolicyHelper.parsePolicyTypes('Homeowners,Auto,Commercial');
            System.assertEquals(3, result.size(), 'Should parse 3 policy types');
            System.assertEquals('Homeowners', result[0], 'First policy type should be Homeowners');
            System.assertEquals('Auto', result[1], 'Second policy type should be Auto');
            System.assertEquals('Commercial', result[2], 'Third policy type should be Commercial');
        }
    }

    /**
     * @description Test parsePolicyTypes with blank string
     */
    @IsTest
    static void testParsePolicyTypesBlank() {
        System.runAs(getTestUser()) {
            List<String> result = RI_MarketAccessPolicyHelper.parsePolicyTypes('');
            System.assertEquals(0, result.size(), 'Should return empty list for blank string');
            
            result = RI_MarketAccessPolicyHelper.parsePolicyTypes(null);
            System.assertEquals(0, result.size(), 'Should return empty list for null');
        }
    }

    /**
     * @description Test parsePolicyTypes with comma-separated values with spaces
     */
    @IsTest
    static void testParsePolicyTypesWithSpaces() {
        System.runAs(getTestUser()) {
            List<String> result = RI_MarketAccessPolicyHelper.parsePolicyTypes('Homeowners , Auto , Commercial');
            System.assertEquals(3, result.size(), 'Should parse 3 policy types with spaces');
            System.assertEquals('Homeowners', result[0], 'First should be trimmed');
            System.assertEquals('Auto', result[1], 'Second should be trimmed');
            System.assertEquals('Commercial', result[2], 'Third should be trimmed');
        }
    }

    /**
     * @description Test parsePolicyTypes with empty values in comma-separated list
     */
    @IsTest
    static void testParsePolicyTypesWithEmptyValues() {
        System.runAs(getTestUser()) {
            List<String> result = RI_MarketAccessPolicyHelper.parsePolicyTypes('Homeowners,,Auto,');
            System.assertEquals(2, result.size(), 'Should ignore empty values');
            System.assertEquals('Homeowners', result[0], 'First should be Homeowners');
            System.assertEquals('Auto', result[1], 'Second should be Auto');
        }
    }

    /**
     * @description Test populatePolicyFieldsIfNeeded with blank policyId
     */
    @IsTest
    static void testPopulatePolicyFieldsIfNeededBlank() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.policyId = '';
            requestDTO.riskState = 'GA';
            requestDTO.policyType = 'Homeowners';
            requestDTO.department = 'Personal';
            
            RI_MarketAccessPolicyHelper.populatePolicyFieldsIfNeeded(requestDTO);
            
            System.assertEquals('GA', requestDTO.riskState, 'Should not change when policyId is blank');
            System.assertEquals('Homeowners', requestDTO.policyType, 'Should not change when policyId is blank');
            System.assertEquals('Personal', requestDTO.department, 'Should not change when policyId is blank');
        }
    }

    /**
     * @description Test populatePolicyFieldsIfNeeded with null policyId
     */
    @IsTest
    static void testPopulatePolicyFieldsIfNeededNull() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.policyId = null;
            requestDTO.riskState = 'GA';
            requestDTO.policyType = 'Homeowners';
            requestDTO.department = 'Personal';
            
            RI_MarketAccessPolicyHelper.populatePolicyFieldsIfNeeded(requestDTO);
            
            System.assertEquals('GA', requestDTO.riskState, 'Should not change when policyId is null');
            System.assertEquals('Homeowners', requestDTO.policyType, 'Should not change when policyId is null');
            System.assertEquals('Personal', requestDTO.department, 'Should not change when policyId is null');
        }
    }

    /**
     * @description Test validateRequiredFields with missing riskState
     */
    @IsTest
    static void testValidateRequiredFieldsMissingRiskState() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.riskState = '';
            requestDTO.policyType = 'Homeowners';
            requestDTO.department = 'Personal';
            
            try {
                RI_MarketAccessRequestHelper.validateRequiredFields(requestDTO);
                System.assert(false, 'Should throw exception for missing riskState');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('Missing required parameters'), 'Should throw MissingParamException');
            }
        }
    }

    /**
     * @description Test validateRequiredFields with missing policyType
     */
    @IsTest
    static void testValidateRequiredFieldsMissingPolicyType() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.riskState = 'GA';
            requestDTO.policyType = '';
            requestDTO.department = 'Personal';
            
            try {
                RI_MarketAccessRequestHelper.validateRequiredFields(requestDTO);
                System.assert(false, 'Should throw exception for missing policyType');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('Missing required parameters'), 'Should throw MissingParamException');
            }
        }
    }

    /**
     * @description Test validateRequiredFields with missing department
     */
    @IsTest
    static void testValidateRequiredFieldsMissingDepartment() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.riskState = 'GA';
            requestDTO.policyType = 'Homeowners';
            requestDTO.department = '';
            
            try {
                RI_MarketAccessRequestHelper.validateRequiredFields(requestDTO);
                System.assert(false, 'Should throw exception for missing department');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('Missing required parameters'), 'Should throw MissingParamException');
            }
        }
    }

    /**
     * @description Test setDefaultValues with all null values
     */
    @IsTest
    static void testSetDefaultValuesAllNull() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.raterAvailable = null;
            requestDTO.includeAppointments = null;
            requestDTO.includeMarketShare = null;
            
            RI_MarketAccessRequestHelper.setDefaultValues(requestDTO);
            
            System.assertEquals(true, requestDTO.raterAvailable, 'Should default raterAvailable to true');
            System.assertEquals(true, requestDTO.includeAppointments, 'Should default includeAppointments to true');
            System.assertEquals(true, requestDTO.includeMarketShare, 'Should default includeMarketShare to true');
        }
    }

    /**
     * @description Test setDefaultValues with all values already set
     */
    @IsTest
    static void testSetDefaultValuesAllSet() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.raterAvailable = false;
            requestDTO.includeAppointments = false;
            requestDTO.includeMarketShare = false;
            
            RI_MarketAccessRequestHelper.setDefaultValues(requestDTO);
            
            System.assertEquals(false, requestDTO.raterAvailable, 'Should not change when already set');
            System.assertEquals(false, requestDTO.includeAppointments, 'Should not change when already set');
            System.assertEquals(false, requestDTO.includeMarketShare, 'Should not change when already set');
        }
    }

    /**
     * @description Test validateRequest with null requestDTO
     */
    @IsTest
    static void testValidateRequestNull() {
        System.runAs(getTestUser()) {
            try {
                RI_MarketAccessRequestHelper.validateRequest(null);
                System.assert(false, 'Should throw exception for null requestDTO');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('Request DTO cannot be null'), 'Should throw MissingParamException');
            }
        }
    }

    /**
     * @description Test validateRequest with missing direct params and no policyId
     */
    @IsTest
    static void testValidateRequestMissingDirectParams() {
        System.runAs(getTestUser()) {
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.policyId = '';
            requestDTO.riskState = '';
            requestDTO.policyType = '';
            requestDTO.department = '';
            
            try {
                RI_MarketAccessRequestHelper.validateRequest(requestDTO);
                System.assert(false, 'Should throw exception for missing params');
            } catch (RI_MissingParamException e) {
                System.assert(e.getMessage().contains('Either policyId or'), 'Should throw MissingParamException');
            }
        }
    }

    /**
     * @description Test getting carriers with multiple policy types
     */
    @IsTest
    static void testGetCarriersWithMultiplePolicyTypes() {
        System.runAs(getTestUser()) {
            Map<String, String> params = new Map<String, String>{
                'riskState' => 'GA',
                'policyType' => 'Homeowners,Auto',
                'department' => 'Personal'
            };
            RestResponse res = executeRequest(params);
            System.assertEquals(200, res.statusCode, 'Status code should be 200');
            
            String responseBody = res.responseBody.toString();
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
            Map<String, Object> data = (Map<String, Object>) responseMap.get('data');
            List<Object> carriers = (List<Object>) data.get('carriers');
            
            // Verify that carriers have availablePolicyTypes field
            if (carriers.size() > 0) {
                Map<String, Object> carrier = (Map<String, Object>) carriers[0];
                System.assert(carrier.containsKey('availablePolicyTypes'), 'Carrier should have availablePolicyTypes');
            }
        }
    }

    /**
     * @description Test enrichCarrierData with empty carrier list
     */
    @IsTest
    static void testEnrichCarrierDataEmptyList() {
        System.runAs(getTestUser()) {
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.includeAppointments = true;
            requestDTO.includeMarketShare = true;
            requestDTO.policyType = 'Homeowners';
            requestDTO.riskState = 'GA';
            
            RI_MarketAccessEnrichmentHelper.enrichCarrierData(carrierDTOs, requestDTO);
            
            System.assertEquals(0, carrierDTOs.size(), 'Should not modify empty list');
        }
    }

    /**
     * @description Test enrichCarrierData with includeAppointments false
     */
    @IsTest
    static void testEnrichCarrierDataWithoutAppointments() {
        System.runAs(getTestUser()) {
            Account carrier = [SELECT Id FROM Account WHERE Name = 'Lemonade' LIMIT 1];
            
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            RI_MarketAccessDTO.CarrierDTO dto = new RI_MarketAccessDTO.CarrierDTO();
            dto.carrierId = carrier.Id;
            carrierDTOs.add(dto);
            
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.includeAppointments = false;
            requestDTO.includeMarketShare = true;
            requestDTO.policyType = 'Homeowners';
            requestDTO.riskState = 'GA';
            
            RI_MarketAccessEnrichmentHelper.enrichCarrierData(carrierDTOs, requestDTO);
            
            System.assertEquals(null, dto.appointmentStatus, 'Should not enrich appointments when flag is false');
        }
    }

    /**
     * @description Test enrichCarrierData with includeMarketShare false
     */
    @IsTest
    static void testEnrichCarrierDataWithoutMarketShare() {
        System.runAs(getTestUser()) {
            Account carrier = [SELECT Id FROM Account WHERE Name = 'Lemonade' LIMIT 1];
            
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            RI_MarketAccessDTO.CarrierDTO dto = new RI_MarketAccessDTO.CarrierDTO();
            dto.carrierId = carrier.Id;
            carrierDTOs.add(dto);
            
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.includeAppointments = true;
            requestDTO.includeMarketShare = false;
            requestDTO.policyType = 'Homeowners';
            requestDTO.riskState = 'GA';
            
            RI_MarketAccessEnrichmentHelper.enrichCarrierData(carrierDTOs, requestDTO);
            
            System.assertEquals(null, dto.marketShareValue, 'Should not enrich market share when flag is false');
        }
    }

    /**
     * @description Test enrichCarrierData with empty policy types
     */
    @IsTest
    static void testEnrichCarrierDataEmptyPolicyTypes() {
        System.runAs(getTestUser()) {
            Account carrier = [SELECT Id FROM Account WHERE Name = 'Lemonade' LIMIT 1];
            
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            RI_MarketAccessDTO.CarrierDTO dto = new RI_MarketAccessDTO.CarrierDTO();
            dto.carrierId = carrier.Id;
            carrierDTOs.add(dto);
            
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.includeAppointments = true;
            requestDTO.includeMarketShare = true;
            requestDTO.policyType = '';
            requestDTO.riskState = 'GA';
            
            RI_MarketAccessEnrichmentHelper.enrichCarrierData(carrierDTOs, requestDTO);
            
            System.assertEquals(null, dto.marketShareValue, 'Should not enrich market share when policy types are empty');
        }
    }

    /**
     * @description Test enrichWithAppointmentData with empty carrier list
     */
    @IsTest
    static void testEnrichWithAppointmentDataEmptyList() {
        System.runAs(getTestUser()) {
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            
            RI_MarketAccessEnrichmentHelper.enrichWithAppointmentData(carrierDTOs, 'GA');
            
            System.assertEquals(0, carrierDTOs.size(), 'Should not modify empty list');
        }
    }

    /**
     * @description Test enrichWithAppointmentData with blank carrier IDs
     */
    @IsTest
    static void testEnrichWithAppointmentDataBlankIds() {
        System.runAs(getTestUser()) {
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            RI_MarketAccessDTO.CarrierDTO dto1 = new RI_MarketAccessDTO.CarrierDTO();
            dto1.carrierId = '';
            carrierDTOs.add(dto1);
            
            RI_MarketAccessDTO.CarrierDTO dto2 = new RI_MarketAccessDTO.CarrierDTO();
            dto2.carrierId = null;
            carrierDTOs.add(dto2);
            
            RI_MarketAccessEnrichmentHelper.enrichWithAppointmentData(carrierDTOs, 'GA');
            
            // When IDs are blank, extractCarrierIds returns empty list, so method returns early
            // and applyAppointmentData is never called, so status remains null
            System.assertEquals(null, dto1.appointmentStatus, 'Should remain null when IDs are blank and method returns early');
            System.assertEquals(null, dto1.setRequest, 'Should remain null when IDs are blank and method returns early');
        }
    }

    /**
     * @description Test enrichWithMarketShareData with empty carrier list
     */
    @IsTest
    static void testEnrichWithMarketShareDataEmptyList() {
        System.runAs(getTestUser()) {
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            
            RI_MarketAccessEnrichmentHelper.enrichWithMarketShareData(carrierDTOs, 'Homeowners', 'GA');
            
            System.assertEquals(0, carrierDTOs.size(), 'Should not modify empty list');
        }
    }

    /**
     * @description Test enrichWithMarketShareData with blank carrier IDs
     */
    @IsTest
    static void testEnrichWithMarketShareDataBlankIds() {
        System.runAs(getTestUser()) {
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            RI_MarketAccessDTO.CarrierDTO dto = new RI_MarketAccessDTO.CarrierDTO();
            dto.carrierId = '';
            dto.marketShareValue = 0;
            dto.marketShareName = '-';
            carrierDTOs.add(dto);
            
            RI_MarketAccessEnrichmentHelper.enrichWithMarketShareData(carrierDTOs, 'Homeowners', 'GA');
            
            System.assertEquals(0, dto.marketShareValue, 'Should not update when no market share found');
            System.assertEquals('-', dto.marketShareName, 'Should not update name when no market share found');
        }
    }

    /**
     * @description Test enrichWithMarketShareData with null market share value
     */
    @IsTest
    static void testEnrichWithMarketShareDataNullValue() {
        System.runAs(getTestUser()) {
            Account carrier = [SELECT Id FROM Account WHERE Name = 'Lemonade' LIMIT 1];
            
            List<RI_MarketAccessDTO.CarrierDTO> carrierDTOs = new List<RI_MarketAccessDTO.CarrierDTO>();
            RI_MarketAccessDTO.CarrierDTO dto = new RI_MarketAccessDTO.CarrierDTO();
            dto.carrierId = carrier.Id;
            dto.marketShareValue = 0;
            dto.marketShareName = '-';
            carrierDTOs.add(dto);
            
            // Create a market share record with null value (if possible) or use a carrier without market share
            RI_MarketAccessEnrichmentHelper.enrichWithMarketShareData(carrierDTOs, 'NonExistentPolicyType', 'GA');
            
            // Market share should remain unchanged if not found
            System.assert(dto.marketShareValue == 0 || dto.marketShareValue == null, 'Should not update when market share not found');
        }
    }

    /**
     * @description Test getPolicyFields with valid policy
     */
    @IsTest
    static void testGetPolicyFieldsValid() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            
            Map<String, String> fields = RI_MarketAccessPolicyHelper.getPolicyFields(policy.Id);
            
            System.assertNotEquals(null, fields, 'Should return fields map');
            System.assert(fields.containsKey('riskState'), 'Should contain riskState');
            System.assert(fields.containsKey('policyType'), 'Should contain policyType');
            System.assert(fields.containsKey('department'), 'Should contain department');
            System.assertEquals('GA', fields.get('riskState'), 'Should match policy state');
            System.assertEquals('Homeowners', fields.get('policyType'), 'Should match policy type');
            System.assertEquals('Personal', fields.get('department'), 'Should match policy department');
        }
    }

    /**
     * @description Test getPolicyFields with invalid policy ID
     */
    @IsTest
    static void testGetPolicyFieldsInvalid() {
        System.runAs(getTestUser()) {
            try {
                RI_MarketAccessPolicyHelper.getPolicyFields('a0WOv0000000000AAA');
                System.assert(false, 'Should throw exception for invalid policy ID');
            } catch (CalloutException e) {
                System.assert(e.getMessage().contains('Policy not found'), 'Should throw CalloutException');
            }
        }
    }

    /**
     * @description Test populatePolicyFieldsIfNeeded with valid policyId
     */
    @IsTest
    static void testPopulatePolicyFieldsIfNeededValid() {
        System.runAs(getTestUser()) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            
            RI_MarketAccessDTO.MarketAccessRequestDTO requestDTO = new RI_MarketAccessDTO.MarketAccessRequestDTO();
            requestDTO.policyId = policy.Id;
            
            RI_MarketAccessPolicyHelper.populatePolicyFieldsIfNeeded(requestDTO);
            
            System.assertEquals('GA', requestDTO.riskState, 'Should populate riskState');
            System.assertEquals('Homeowners', requestDTO.policyType, 'Should populate policyType');
            System.assertEquals('Personal', requestDTO.department, 'Should populate department');
        }
    }
}
