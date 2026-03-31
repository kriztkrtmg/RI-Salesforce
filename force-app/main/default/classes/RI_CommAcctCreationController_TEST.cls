/**
 * Test class for RI_CommercialAccountCreationController
 *
 * JIRA: VRNA-9784
 * Author: Renegade Engineering
 * Date: 2026-01-29
 *
 * @description Provides test coverage for Commercial Account creation functionality
 *              including success scenarios, duplicate detection, and validation errors.
 */
@isTest
private class RI_CommAcctCreationController_TEST {
    /**
     * Creates test data for commercial account tests
     */
    @TestSetup
    static void setupTestData() {
        // Get or create Business Account record type
        Id businessRecordTypeId = getBusinessRecordTypeId();

        // Create an existing commercial account for duplicate testing
        Account existingAccount = new Account(
            Name = 'Existing Corp',
            VRNA__Federal_TaxID__c = '12-3456789',
            Phone = '555-123-4567'
        );

        if (businessRecordTypeId != null) {
            existingAccount.RecordTypeId = businessRecordTypeId;
        }

        insert existingAccount;

        // Create a NAICS code record for testing
        Business_NAICS_Code__c naicsCode = new Business_NAICS_Code__c(
            NAICS_Code__c = '541511',
            NAICS_Description__c = 'Custom Computer Programming Services'
        );
        insert naicsCode;
    }

    /**
     * Helper method to get Business Account record type ID
     */
    private static Id getBusinessRecordTypeId() {
        Map<String, Schema.RecordTypeInfo> rtInfos = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName();

        List<String> possibleNames = new List<String>{
            'VRNA__Business_Account_Suspect_Prospect',
            'Business_Account_Suspect_Prospect',
            'Commercial',
            'Business_Account',
            'Business'
        };

        for (String rtName : possibleNames) {
            if (rtInfos.containsKey(rtName)) {
                return rtInfos.get(rtName).getRecordTypeId();
            }
        }

        return null;
    }

    /**
     * Helper method to create a valid request with all required fields
     */
    private static RI_CommercialAccountCreationController.CommercialAccountRequest createValidRequest() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = new RI_CommercialAccountCreationController.CommercialAccountRequest();

        // Lead Information
        request.leadSource = 'Partner Referral';
        request.partnerName = 'Test Partner';

        // Business Information
        request.businessName = 'Acme Corp';
        request.dateBusinessStarted = Date.today().addYears(-5);
        request.businessPhone = '555-987-6543';
        request.naicsCode = '541511';
        request.naicsDescription = 'Custom Computer Programming Services';
        request.fein = '98-7654321';

        // Address fields - use state/country codes for orgs with picklists enabled
        request.billingStreet = '123 Main St';
        request.billingCity = 'San Francisco';
        request.billingState = 'CA';
        request.billingPostalCode = '94105';
        request.billingCountry = 'US';

        // Contact fields
        request.contactFirstName = 'Jane';
        request.contactLastName = 'Doe';
        request.contactEmail = 'jane.doe@acmecorp.com';
        request.contactPhone = '555-111-2222';

        return request;
    }

    // ============================================================================
    // Success Tests
    // ============================================================================

    /**
     * Test successful creation of commercial account with all fields
     */
    @isTest
    static void testCreateCommercialAccount_Success() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        // Use a unique business name to avoid duplicate detection
        request.businessName = 'Unique Acme Corp ' + System.currentTimeMillis();

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Account creation should succeed: ' + result.message);
        System.assertNotEquals(null, result.accountId, 'Account ID should not be null');
        System.assertNotEquals(null, result.contactId, 'Contact ID should not be null');
        System.assert(result.duplicates.isEmpty(), 'No duplicates should be returned');

        // Verify Account was created correctly
        Account createdAccount = [
            SELECT
                Id,
                Name,
                VRNA__Federal_TaxID__c,
                Lead_Source__c,
                Phone,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingPostalCode
            FROM Account
            WHERE Id = :result.accountId
        ];

        System.assert(createdAccount.Name.contains('Unique Acme Corp'), 'Account name should match');
        System.assertEquals('98-7654321', createdAccount.VRNA__Federal_TaxID__c, 'FEIN should match');
        System.assertEquals('Partner Referral', createdAccount.Lead_Source__c, 'Lead Source should match');
        System.assertEquals('555-987-6543', createdAccount.Phone, 'Business Phone should match');
        System.assertEquals('123 Main St', createdAccount.BillingStreet, 'Street should match');
        System.assertEquals('San Francisco', createdAccount.BillingCity, 'City should match');

        // Verify Contact was created correctly
        Contact createdContact = [
            SELECT Id, FirstName, LastName, Email, Phone, AccountId
            FROM Contact
            WHERE Id = :result.contactId
        ];

        System.assertEquals('Jane', createdContact.FirstName, 'First name should match');
        System.assertEquals('Doe', createdContact.LastName, 'Last name should match');
        System.assertEquals('jane.doe@acmecorp.com', createdContact.Email, 'Email should match');
        System.assertEquals(result.accountId, createdContact.AccountId, 'Contact should be linked to account');
    }

    /**
     * Test creation with NAICS code creates new NAICS record if needed
     */
    @isTest
    static void testCreateCommercialAccount_WithNewNaicsCode() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = 'NAICS Test Corp ' + System.currentTimeMillis();
        request.naicsCode = '999999';
        request.naicsDescription = 'Test NAICS Description';
        request.sicCode = '1234';
        request.nationalIndustryTitle = 'Test Industry';

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Account creation should succeed: ' + result.message);

        // Verify NAICS code record was created
        List<Business_NAICS_Code__c> naicsCodes = [
            SELECT Id, NAICS_Code__c, NAICS_Description__c
            FROM Business_NAICS_Code__c
            WHERE NAICS_Code__c = '999999'
        ];
        System.assertEquals(1, naicsCodes.size(), 'New NAICS code record should be created');
        System.assertEquals('Test NAICS Description', naicsCodes[0].NAICS_Description__c, 'Description should match');
    }

    /**
     * Test creation with existing NAICS code
     */
    @isTest
    static void testCreateCommercialAccount_WithExistingNaicsCode() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = 'Existing NAICS Corp ' + System.currentTimeMillis();
        // Use NAICS code from test setup
        request.naicsCode = '541511';

        Integer naicsCountBefore = [SELECT COUNT() FROM Business_NAICS_Code__c WHERE NAICS_Code__c = '541511'];

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Account creation should succeed: ' + result.message);

        // Verify no new NAICS code record was created
        Integer naicsCountAfter = [SELECT COUNT() FROM Business_NAICS_Code__c WHERE NAICS_Code__c = '541511'];
        System.assertEquals(naicsCountBefore, naicsCountAfter, 'Should reuse existing NAICS code record');
    }

    // ============================================================================
    // Duplicate Detection Tests
    // ============================================================================

    /**
     * Test duplicate detection by name
     */
    @isTest
    static void testCreateCommercialAccount_DuplicateByName() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = 'Existing Corp'; // Same as test data
        request.businessPhone = '555-000-0000'; // Different phone to avoid other duplicate match

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(false, result.success, 'Should detect duplicate');
        System.assert(!result.duplicates.isEmpty(), 'Duplicates list should not be empty');
        System.assertEquals('Existing Corp', result.duplicates[0].Name, 'Should find existing account');
    }

    /**
     * Test duplicate detection by FEIN
     */
    @isTest
    static void testCreateCommercialAccount_DuplicateByFEIN() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = 'New Company ' + System.currentTimeMillis();
        request.fein = '12-3456789'; // Same as test data
        request.businessPhone = '555-000-0001';

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(false, result.success, 'Should detect duplicate by FEIN');
        System.assert(!result.duplicates.isEmpty(), 'Duplicates list should not be empty');
    }

    /**
     * Test duplicate detection by phone
     */
    @isTest
    static void testCreateCommercialAccount_DuplicateByPhone() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = 'Another Company ' + System.currentTimeMillis();
        request.businessPhone = '555-123-4567'; // Same as test data
        request.fein = null; // Clear FEIN to avoid other duplicate match

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(false, result.success, 'Should detect duplicate by phone');
        System.assert(!result.duplicates.isEmpty(), 'Duplicates list should not be empty');
    }

    /**
     * Test force save bypasses duplicate detection
     */
    @isTest
    static void testCreateCommercialAccount_ForceSave() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = 'Existing Corp'; // Would normally trigger duplicate
        request.forceSave = true;

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Force save should bypass duplicate check: ' + result.message);
        System.assertNotEquals(null, result.accountId, 'Account should be created');
    }

    // ============================================================================
    // Validation Tests
    // ============================================================================

    /**
     * Test validation - missing lead source
     */
    @isTest
    static void testValidation_MissingLeadSource() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.leadSource = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
            // AuraHandledException.getMessage() may return 'Script-thrown exception' in tests
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing lead source');
    }

    /**
     * Test validation - missing partner name
     */
    @isTest
    static void testValidation_MissingPartnerName() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.partnerName = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing partner name');
    }

    /**
     * Test validation - missing business name
     */
    @isTest
    static void testValidation_MissingBusinessName() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing business name');
    }

    /**
     * Test validation - missing date business started
     */
    @isTest
    static void testValidation_MissingDateBusinessStarted() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.dateBusinessStarted = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing date');
    }

    /**
     * Test validation - missing business phone
     */
    @isTest
    static void testValidation_MissingBusinessPhone() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessPhone = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing business phone');
    }

    /**
     * Test validation - missing NAICS code
     */
    @isTest
    static void testValidation_MissingNaicsCode() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.naicsCode = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing NAICS code');
    }

    /**
     * Test validation - missing address fields
     */
    @isTest
    static void testValidation_MissingAddressFields() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.billingStreet = null;
        request.billingCity = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing address');
    }

    /**
     * Test validation - missing contact email
     */
    @isTest
    static void testValidation_MissingContactEmail() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.contactEmail = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing email');
    }

    /**
     * Test validation - missing contact phone
     */
    @isTest
    static void testValidation_MissingContactPhone() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.contactPhone = null;

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for missing phone');
    }

    /**
     * Test validation - invalid email format
     */
    @isTest
    static void testValidation_InvalidEmail() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.contactEmail = 'invalid-email';

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for invalid email');
    }

    /**
     * Test validation - invalid FEIN format
     */
    @isTest
    static void testValidation_InvalidFEIN() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.fein = '1234567890'; // Invalid format (should be XX-XXXXXXX)

        Boolean exceptionThrown = false;
        Test.startTest();
        try {
            RI_CommercialAccountCreationController.createCommercialAccount(request);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should have thrown an exception for invalid FEIN');
    }

    // ============================================================================
    // Picklist Options Tests
    // ============================================================================

    /**
     * Test getting lead source options
     */
    @isTest
    static void testGetLeadSourceOptions() {
        Test.startTest();
        List<RI_CommercialAccountCreationController.PicklistOption> options = RI_CommercialAccountCreationController.getLeadSourceOptions();
        Test.stopTest();

        System.assertNotEquals(null, options, 'Options should not be null');
    }

    /**
     * Test getting business type options
     */
    @isTest
    static void testGetBusinessTypeOptions() {
        Test.startTest();
        List<RI_CommercialAccountCreationController.PicklistOption> options = RI_CommercialAccountCreationController.getBusinessTypeOptions();
        Test.stopTest();

        System.assertNotEquals(null, options, 'Options should not be null');
    }

    /**
     * Test getting industry options
     */
    @isTest
    static void testGetIndustryOptions() {
        Test.startTest();
        List<RI_CommercialAccountCreationController.PicklistOption> options = RI_CommercialAccountCreationController.getIndustryOptions();
        Test.stopTest();

        System.assertNotEquals(null, options, 'Options should not be null');
    }

    /**
     * Test getting state options
     */
    @isTest
    static void testGetStateOptions() {
        Test.startTest();
        List<RI_CommercialAccountCreationController.PicklistOption> options = RI_CommercialAccountCreationController.getStateOptions();
        Test.stopTest();

        System.assertNotEquals(null, options, 'Options should not be null');
        System.assert(options.size() > 0, 'Should return state options');

        // Verify some known states
        Boolean foundCalifornia = false;
        Boolean foundTexas = false;
        for (RI_CommercialAccountCreationController.PicklistOption opt : options) {
            if (opt.value == 'CA')
                foundCalifornia = true;
            if (opt.value == 'TX')
                foundTexas = true;
        }
        System.assert(foundCalifornia, 'Should include California');
        System.assert(foundTexas, 'Should include Texas');
    }

    // ============================================================================
    // Edge Case Tests
    // ============================================================================

    /**
     * Test contact creation with only first name (uses business name as last name)
     */
    @isTest
    static void testCreateWithOnlyFirstName() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = createValidRequest();
        request.businessName = 'First Name Only Corp ' + System.currentTimeMillis();
        request.contactFirstName = 'John';
        request.contactLastName = null;

        Test.startTest();
        RI_CommercialAccountCreationController.CommercialAccountResult result = RI_CommercialAccountCreationController.createCommercialAccount(
            request
        );
        Test.stopTest();

        System.assertEquals(true, result.success, 'Account creation should succeed: ' + result.message);

        Contact createdContact = [SELECT LastName FROM Contact WHERE Id = :result.contactId];
        System.assert(
            createdContact.LastName.contains('First Name Only Corp'),
            'Last name should default to business name'
        );
    }

    /**
     * Test default country in request
     */
    @isTest
    static void testDefaultCountry() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = new RI_CommercialAccountCreationController.CommercialAccountRequest();

        // Test default value is set in constructor
        System.assertEquals('US', request.billingCountry, 'Default country should be US');
    }

    /**
     * Test PicklistOption constructor
     */
    @isTest
    static void testPicklistOptionConstructor() {
        RI_CommercialAccountCreationController.PicklistOption option = new RI_CommercialAccountCreationController.PicklistOption(
            'Test Label',
            'test_value'
        );

        System.assertEquals('Test Label', option.label, 'Label should be set');
        System.assertEquals('test_value', option.value, 'Value should be set');
    }

    /**
     * Test CommercialAccountRequest default values
     */
    @isTest
    static void testRequestDefaultValues() {
        RI_CommercialAccountCreationController.CommercialAccountRequest request = new RI_CommercialAccountCreationController.CommercialAccountRequest();

        System.assertEquals('US', request.billingCountry, 'Default country should be US');
        System.assertEquals(false, request.forceSave, 'Default forceSave should be false');
    }

    /**
     * Test CommercialAccountResult default values
     */
    @isTest
    static void testResultDefaultValues() {
        RI_CommercialAccountCreationController.CommercialAccountResult result = new RI_CommercialAccountCreationController.CommercialAccountResult();

        System.assertEquals(false, result.success, 'Default success should be false');
        System.assertNotEquals(null, result.duplicates, 'Duplicates list should be initialized');
        System.assert(result.duplicates.isEmpty(), 'Duplicates list should be empty');
    }
}
