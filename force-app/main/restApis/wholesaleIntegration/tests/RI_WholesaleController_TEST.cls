/**
 * @description Test class for RI_WholesaleController
 * @author Sankalpa KC
 * @date 2025
 */
@IsTest
private class RI_WholesaleController_TEST {
    private static final String COMMERCIAL_PATH = '/api/v1/wholesale/commercial';
    private static final String PERSONAL_PATH = '/api/v1/wholesale/personal';
    private static final String INVALID_PATH = '/api/v1/wholesale/invalid';

    /**
     * @description Gets the test user from setup
     * @return User The test user
     */
    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test NAICS code
            Business_NAICS_Code__c naicsCode = new Business_NAICS_Code__c(NAICS_Code__c = '326199');
            insert naicsCode;

            // Create existing account for testing existing account scenarios
            Account existingAccount = RI_TestUtility.createAccountCL('Existing Account');
            existingAccount.Legacy_AccountId__c = 'comm-5563333355';
            insert existingAccount;
        }
    }

    /**
     * @description Creates test data for commercial submission
     * @return RI_WholesaleDTO.CommercialDTO The commercial DTO
     */
    private static RI_WholesaleDTO.CommercialDTO createTestCommercialDTO() {
        RI_WholesaleDTO.CommercialDTO dto = new RI_WholesaleDTO.CommercialDTO();
        dto.submissionId = 'SUB-00000112';

        RI_WholesaleDTO.CommercialInsured insured = new RI_WholesaleDTO.CommercialInsured();
        insured.insuredId = 'comm-5563333355';
        insured.type = 'Commercial';
        insured.businessName = 'TEST AGENCY HEIGHT';
        insured.dbaName = 'PURANO NAAME';
        insured.fein = '12-3456789';
        insured.entityType = 'LLC';
        insured.website = 'https://acmebuilders.example';
        insured.businessStartDate = '2015-01-15';
        insured.yearsInIndustry = '10';
        insured.naicsCode = '326199';

        RI_WholesaleDTO.Address physicalAddress = new RI_WholesaleDTO.Address();
        physicalAddress.streetAddress1 = '123 Market St';
        physicalAddress.city = 'San Francisco';
        physicalAddress.state = 'GA';
        physicalAddress.zipCode = '94105';
        physicalAddress.country = 'US';
        insured.physicalAddress = physicalAddress;

        RI_WholesaleDTO.Operations operations = new RI_WholesaleDTO.Operations();
        operations.description = 'General contractor for commercial buildouts';
        operations.numberOfEmployees = '25';
        operations.fullTimeEmployees = '20';
        operations.partTimeEmployees = '5';
        operations.annualRevenue = '2500000';
        operations.estimatedPayroll = '1200000';
        operations.numberOfLocations = '2';
        insured.operations = operations;

        RI_WholesaleDTO.Contact contact = new RI_WholesaleDTO.Contact();
        contact.firstName = 'John';
        contact.lastName = 'Doe';
        contact.email = 'john.doe@example.com';
        contact.phone = '5777668945';
        contact.preferredContactMethod = 'Email';

        RI_WholesaleDTO.Address mailingAddress = new RI_WholesaleDTO.Address();
        mailingAddress.streetAddress1 = '456 Mission St';
        mailingAddress.city = 'San Francisco';
        mailingAddress.state = 'GA';
        mailingAddress.zipCode = '94105';
        mailingAddress.country = 'US';
        contact.mailingAddress = mailingAddress;
        insured.contacts = new List<RI_WholesaleDTO.Contact>{ contact };

        dto.insured = insured;

        RI_WholesaleDTO.Policy policy = new RI_WholesaleDTO.Policy();
        policy.policyId = 'POL-ARM-12201';
        policy.policyNumber = 'WC-2025-0001';
        policy.policyType = 'Worker\'s Compensation';
        policy.firstNamedInsured = 'Acme Builders LLC';
        policy.policyDepartment = 'Commercial';
        policy.effectiveDate = '2025-01-01';
        policy.expirationDate = '2026-01-01';
        policy.policyTerm = '12';
        policy.targetPremium = '15000';
        policy.primaryRiskState = 'GA';
        policy.underwritingNotes = 'No prior losses reported.';

        RI_WholesaleDTO.Address riskAddress = new RI_WholesaleDTO.Address();
        riskAddress.streetAddress1 = '123 Market St';
        riskAddress.city = 'San Francisco';
        riskAddress.state = 'GA';
        riskAddress.zipCode = '94105';
        riskAddress.country = 'US';
        policy.riskAddress = riskAddress;

        RI_WholesaleDTO.Agency agency = new RI_WholesaleDTO.Agency();
        agency.agencyName = 'Renegade Insurance LLC';
        agency.branchName = 'Platform';
        agency.agentName = 'John Agent';
        agency.agentPhone = '4155550199';
        agency.agentEmail = 'john.agent@abcwholesale.example';
        agency.agencyCode = 'AG-001';
        policy.agency = agency;

        dto.policies = new List<RI_WholesaleDTO.Policy>{ policy };

        return dto;
    }

    /**
     * @description Test personal submission path (not supported)
     */
    @IsTest
    static void testPersonalPathNotSupported() {
        System.runAs(getTestUser()) {
            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            req.requestURI = PERSONAL_PATH;
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf('{}');

            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_WholesaleController.handlePost();
            Test.stopTest();

            System.assertEquals(400, res.statusCode, 'Expected 400 Bad Request status code');
        }
    }

    /**
     * @description Test invalid path
     */
    @IsTest
    static void testInvalidPath() {
        System.runAs(getTestUser()) {
            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            req.requestURI = INVALID_PATH;
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf('{}');

            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_WholesaleController.handlePost();
            Test.stopTest();

            System.assertEquals(404, res.statusCode, 'Expected 404 Not Found status code');
        }
    }

    /**
     * @description Test commercial submission with JSON deserialization error
     */
    @IsTest
    static void testCommercialSubmissionInvalidJSON() {
        System.runAs(getTestUser()) {
            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            req.requestURI = COMMERCIAL_PATH;
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf('{ invalid json }');

            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_WholesaleController.handlePost();
            Test.stopTest();

            System.assertEquals(400, res.statusCode, 'Expected 400 Bad Request status code');
        }
    }

    /**
     * @description Test commercial submission with new account
     */
    @IsTest
    static void testCommercialSubmissionNewAccount() {
        System.runAs(getTestUser()) {
            RI_WholesaleDTO.CommercialDTO dto = createTestCommercialDTO();
            dto.insured.insuredId = 'comm-new-account-001';
            String jsonPayload = JSON.serialize(dto);

            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            req.requestURI = COMMERCIAL_PATH;
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(jsonPayload);

            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_WholesaleController.handlePost();
            Test.stopTest();

            System.assertEquals(201, res.statusCode, 'Expected 201 Created status code');

            // Verify account was created
            Account acc = [
                SELECT Id, Name, Legacy_AccountId__c
                FROM Account
                WHERE Legacy_AccountId__c = 'comm-new-account-001'
                LIMIT 1
            ];
            System.assertNotEquals(null, acc, 'Account should be created');
            System.assertEquals('TEST AGENCY HEIGHT', acc.Name, 'Account name should match');
        }
    }

    /**
     * @description Test commercial submission with existing account
     */
    @IsTest
    static void testCommercialSubmissionExistingAccount() {
        System.runAs(getTestUser()) {
            Account existingAccount = [SELECT Id FROM Account WHERE Legacy_AccountId__c = 'comm-5563333355' LIMIT 1];
            RI_WholesaleDTO.CommercialDTO dto = createTestCommercialDTO();
            String jsonPayload = JSON.serialize(dto);

            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            req.requestURI = COMMERCIAL_PATH;
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(jsonPayload);

            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_WholesaleController.handlePost();
            Test.stopTest();

            System.assertEquals(201, res.statusCode, 'Expected 201 Created status code');

            // Verify existing account was used
            List<Account> accounts = [SELECT Id FROM Account WHERE Legacy_AccountId__c = 'comm-5563333355'];
            System.assertEquals(1, accounts.size(), 'Should have only one account');
            System.assertEquals(existingAccount.Id, accounts[0].Id, 'Should use existing account');
        }
    }

    /**
     * @description Test commercial submission with missing required fields
     * This test covers:
     * - RI_MissingParamException catch block in RI_WholesaleService
     * - sendError(Exception e) method in RI_WholesaleController
     */
    @IsTest
    static void testCommercialSubmissionMissingRequiredFields() {
        System.runAs(getTestUser()) {
            // Create DTO with missing required fields (missing businessName and fein)
            // Use a new insuredId so it tries to create a new account (which triggers validation)
            RI_WholesaleDTO.CommercialDTO dto = createTestCommercialDTO();
            dto.insured.insuredId = 'comm-missing-fields-001'; // New ID to force account creation
            dto.insured.businessName = null; // Missing required field
            dto.insured.fein = null; // Missing required field
            String jsonPayload = JSON.serialize(dto);

            RestRequest req = new RestRequest();
            RestResponse res = new RestResponse();
            req.requestURI = COMMERCIAL_PATH;
            req.httpMethod = 'POST';
            req.requestBody = Blob.valueOf(jsonPayload);

            RestContext.request = req;
            RestContext.response = res;

            Test.startTest();
            RI_WholesaleController.handlePost();
            Test.stopTest();

            // Should return 400 Bad Request due to missing required fields
            System.assertEquals(
                400,
                res.statusCode,
                'Expected 400 Bad Request status code for missing required fields'
            );
        }
    }
}
