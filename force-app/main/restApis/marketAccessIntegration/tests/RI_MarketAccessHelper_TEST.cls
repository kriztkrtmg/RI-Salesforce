/**
 * @description Test class for Market Access Helper classes
 * @author Saurav Upreti
 * @date 2025
 */
@IsTest
private class RI_MarketAccessHelper_TEST {
    /**
     * @description Gets the test user from setup
     * @return User The test user
     */
    private static User getTestUser() {
        return RI_MarketAccessTestDataFactory.getTestUser();
    }

    /**
     * @description Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        RI_MarketAccessTestDataFactory.createTestData();
    }

    // ========== RI_MarketAccessPolicyHelper Tests ==========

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

    // ========== RI_MarketAccessRequestHelper Tests ==========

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

    // ========== RI_MarketAccessEnrichmentHelper Tests ==========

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
}

