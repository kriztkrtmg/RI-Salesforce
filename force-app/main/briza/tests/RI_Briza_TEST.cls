/**
 * @description Test class for Briza integration functionality.
 *              Tests all aspects of Briza API integration including:
 *              - Pre-application and application management
 *              - Quote creation and retrieval
 *              - Credential management for carriers
 *              - Coverage and acknowledgment handling
 *              - Business class lookups
 * @author Christopher Thokar
 */
@IsTest
public class RI_Briza_TEST {
    /**
     * @description Sets up test data including users, accounts, and policies for Briza integration testing.
     *              Creates producer and account manager users with appropriate profiles and permissions,
     *              sets up test accounts including carrier accounts, and creates a test policy.
     */
    @TestSetup
    static void setupData() {
        // Setup Profile map for user creation - needed for Producer and Account Manager roles
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }

        // Create Producer user with Briza-specific configuration
        // Producer user is needed for testing Briza API calls and policy management
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'produceruser@renegadeinsurance.com';
        producerUser.Email = 'produceruser@renegadeinsurance.com';
        producerUser.Id = null;
        producerUser.VRNA__Producer__c = true;
        producerUser.Briza_BrokerageId__c = 'brokerage-id-001'; // Required for Briza API authentication
        insert producerUser;

        // Assign minimal access permission set to producer for testing
        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
        PermissionSetAssignment psa = RI_TestUtility.createPermissionSetAssignment(producerUser.Id, permSetId);
        insert psa;

        // Create Account Manager user for policy assignment testing
        User accountManagerUser = RI_TestUtility.createUser(
            'New',
            'AccountManager',
            profileMap.get('RNG Account Manager')
        );
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        insert accountManagerUser;

        System.runAs(producerUser) {
            Account acct = RI_TestUtility.createAccountCL('Test Account');

            // Create carrier accounts for testing quote responses from different carriers
            Account carrierAcct1 = RI_TestUtility.createCarrierAccount('employers');
            carrierAcct1.VRNA__NAIC__c = '111111'; // NAIC code for Employers carrier
            Account carrierAcct2 = RI_TestUtility.createCarrierAccount('markel');
            carrierAcct2.VRNA__NAIC__c = '222222'; // NAIC code for Markel carrier
            Account carrierAcct3 = RI_TestUtility.createCarrierAccount('travelers');
            carrierAcct3.VRNA__NAIC__c = '333333'; // NAIC code for Travelers carrier

            acct.VRNA__Number_of_Employees__c = 10;
            acct.VRNA__Date_Business_Started__c = Date.today().addDays(-200);
            List<Account> accountsToInsert = new List<Account>{ acct, carrierAcct1, carrierAcct2, carrierAcct3 };
            insert accountsToInsert;
            // Create test policy with all required fields for Briza integration
            VRNA__Policy__c policy = RI_TestUtility.createPolicyCL(acct.Id, 'Pre-Qualification', false);
            policy.VRNA__Primary_Producer__c = producerUser.Id;
            policy.VRNA__Account_Manager__c = accountManagerUser.Id;
            policy.VRNA__Policy_Type__c = 'General Liability'; // Required for Briza GL quotes
            policy.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy.VRNA__Branch__c = 'Platform';
            policy.VRNA__Department__c = 'Commercial';
            policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            policy.VRNA__Address_1__c = 'test';
            policy.VRNA__City__c = 'test';
            policy.VRNA__Postal_Code__c = '12345';
            policy.VRNA__State_txt__c = 'GA';
            policy.Number_of_Requote__c = 1;
            insert policy;
        }
    }

    /**
     * @description Tests the retrieval of a map of policy types to their corresponding Briza slugs.
     *              Verifies that the map is correctly populated with the expected policy types.
     */
    @isTest
    static void getSlugToPolicyTypeMapTest() {
        Map<String, String> policyTypeMap = RI_BrizaController.getSlugToPolicyTypeMap();
        System.assertEquals(
            'General Liability',
            policyTypeMap.get('gl'),
            'Expecting General Liability as policy type.'
        );
    }

    /**
     * @description Tests the tracking of the start of a quote request for a specific policy.
     *              Verifies that the quote requestor and start time are correctly set.
     */
    @isTest
    static void startQuoteTrackingTest() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Type__c = 'General Liability'
                LIMIT 1
            ];
            RI_BrizaController.startQuoteTracking(policy.Id);
            Test.stopTest();
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Quote_Requestor__c, Quote_Start_Time__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
                LIMIT 1
            ];
            System.assertEquals(
                producerUser.Id,
                updatedPolicy.Quote_Requestor__c,
                'Expecting producer user as quote requestor.'
            );
            System.assertNotEquals(null, updatedPolicy.Quote_Start_Time__c, 'Expecting quote start time to be set.');
        }
    }

    /**
     * @description Tests the creation of a pre-application in Briza.
     *              Verifies that a new pre-application can be created successfully
     *              and returns the expected application ID.
     */
    @isTest
    static void createPreApplicationTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Type__c = 'General Liability'
                LIMIT 1
            ];
            RI_BrizaDTO.ResponseDTO response = RI_BrizaController.getApplication(policy.Id);
            Test.stopTest();
            System.assertEquals(
                'application-id-001',
                response.application.id,
                'Expecting application-id-001 as response Id.'
            );
        }
    }

    /**
     * @description Tests patching (updating) a pre-application in Briza.
     *              Verifies that pre-application data can be updated and that
     *              the policy record is updated with the correct Briza IDs.
     */
    @isTest
    static void patchPreApplicationTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Type__c = 'General Liability'
                LIMIT 1
            ];
            String preApplicationId = 'application-id-001';
            Map<String, Object> requestBody = new Map<String, Object>();
            RI_BrizaDTO.ResponseDTO response = RI_BrizaController.patchPreApplication(
                policy.Id,
                preApplicationId,
                requestBody
            );
            Test.stopTest();
            System.assertEquals(
                'application-id-001',
                response.application.id,
                'Expecting application-id-001 as response Id.'
            );
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Briza_PreApplicationId__c, Briza_ApplicationId__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
                LIMIT 1
            ];
            System.assertEquals(
                'application-id-001',
                updatedPolicy.Briza_PreApplicationId__c,
                'Expecting application-id-001 as pre-application Id.'
            );
            System.assertEquals(
                'application-id-001',
                updatedPolicy.Briza_ApplicationId__c,
                'Expecting application-id-001 as application Id.'
            );
        }
    }

    /**
     * @description Tests retrieving an existing application from Briza.
     *              Verifies that an application can be fetched using its ID
     *              and returns the expected application data.
     */
    @isTest
    static void getApplicationTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        VRNA__Policy__c policyToUpdate = [
            SELECT Id, Briza_PreApplicationId__c, Briza_ApplicationId__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = 'General Liability'
            LIMIT 1
        ];
        policyToUpdate.Briza_ApplicationId__c = 'application-id-001';
        policyToUpdate.Briza_PreApplicationId__c = 'application-id-001';
        update policyToUpdate;
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE Id = :policyToUpdate.Id LIMIT 1];
            RI_BrizaDTO.ResponseDTO response = RI_BrizaController.getApplication(policy.Id);
            Test.stopTest();
            System.assertEquals(
                'application-id-001',
                response.application.id,
                'Expecting application-id-001 as response Id.'
            );
        }
    }

    /**
     * @description Tests patching (updating) an application in Briza.
     *              Verifies that application updates trigger quote creation
     *              and that quote responses are properly stored in Salesforce.
     */
    @isTest
    static void patchApplicationTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Type__c = 'General Liability'
                LIMIT 1
            ];
            String applicationId = 'application-id-001';
            Map<String, Object> requestBody = new Map<String, Object>();
            RI_BrizaDTO.ResponseDTO response = RI_BrizaController.patchApplication(
                policy.Id,
                applicationId,
                requestBody
            );
            Test.stopTest();

            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Briza_IsQuoteCreated__c, Briza_IsApplicationPatched__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
                LIMIT 1
            ];
            List<Quote_Response__c> quoteResponses = [
                SELECT Id, Source__c, Policy_Id__c
                FROM Quote_Response__c
                WHERE Policy_Id__c = :policy.Id AND Source__c = 'Briza'
            ];

            System.assertEquals('quote', response.processType, 'Expecting quote as process type.');
            System.assertEquals(true, updatedPolicy.Briza_IsQuoteCreated__c, 'Expecting true as quote created.');
            System.assertEquals(
                true,
                updatedPolicy.Briza_IsApplicationPatched__c,
                'Expecting true as application patched.'
            );
            System.assertEquals(3, quoteResponses.size(), 'Expecting 3 quote response.');
        }
    }

    /**
     * @description Tests retrieving quotes for an existing application.
     *              Verifies that quotes can be fetched when the application
     *              has been patched and quote creation flag is set.
     */
    @isTest
    static void getQuoteTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        VRNA__Policy__c policyToUpdate = [
            SELECT
                Id,
                Briza_PreApplicationId__c,
                Briza_ApplicationId__c,
                Briza_IsQuoteCreated__c,
                Briza_IsApplicationPatched__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = 'General Liability'
            LIMIT 1
        ];
        policyToUpdate.Briza_ApplicationId__c = 'application-id-001';
        policyToUpdate.Briza_PreApplicationId__c = 'application-id-001';
        policyToUpdate.Briza_IsQuoteCreated__c = true;
        policyToUpdate.Briza_IsApplicationPatched__c = true;
        update policyToUpdate;
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE Id = :policyToUpdate.Id LIMIT 1];
            RI_BrizaDTO.ResponseDTO response = RI_BrizaController.getApplication(policy.Id);
            Test.stopTest();

            List<Quote_Response__c> quoteResponses = [
                SELECT Id, Source__c, Policy_Id__c
                FROM Quote_Response__c
                WHERE Policy_Id__c = :policy.Id AND Source__c = 'Briza'
            ];

            System.assertEquals('quote', response.processType, 'Expecting quote as process type.');
            System.assertEquals(3, quoteResponses.size(), 'Expecting 3 quote response.');
        }
    }

    /**
     * @description Tests updating the application patched flag on a policy.
     *              Verifies that the flag can be set to indicate the application
     *              has been successfully patched in Briza.
     */
    @isTest
    static void patchApplicationFlagTest() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Type__c = 'General Liability'
                LIMIT 1
            ];
            RI_BrizaController.patchApplicationFlag(policy.Id);
            Test.stopTest();
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Briza_IsApplicationPatched__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
                LIMIT 1
            ];
            System.assertEquals(
                true,
                updatedPolicy.Briza_IsApplicationPatched__c,
                'Expecting true as application patched.'
            );
        }
    }

    /**
     * @description Tests retrieving business class codes from Briza.
     *              Verifies that business class information can be fetched
     *              for a specific line of business (e.g., General Liability).
     */
    @isTest
    static void getBusinessClassesTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            RI_BrizaDTO.BusinessClassResponseDTO response = RI_BrizaController.getBusinessClasses('gl');
            Test.stopTest();
            System.assertNotEquals(null, response, 'Expecting response to not be null.');
        }
    }

    /**
     * @description Tests creating proposed carrier records from Briza quote data.
     *              Verifies that quote responses are properly parsed and stored
     *              as Proposed_Carrier__c records in Salesforce.
     */
    @isTest
    static void createProposedCarriersTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        String quotes = RI_BrizaApiMock.createQuote;
        List<RI_BrizaDTO.QuoteDTO> quotesList = (List<RI_BrizaDTO.QuoteDTO>) JSON.deserialize(
            quotes,
            List<RI_BrizaDTO.QuoteDTO>.class
        );
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        System.runAs(producerUser) {
            Test.startTest();
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Type__c = 'General Liability'
                LIMIT 1
            ];
            Map<String, Object> requestBody = new Map<String, Object>();
            requestBody.put('data', quotesList);
            requestBody.put('policyId', policy.Id);
            Boolean response = RI_BrizaController.createProposedCarriers(requestBody);
            Test.stopTest();

            List<Proposed_Carrier__c> proposedCarriers = [
                SELECT Id, Policy__c, Source__c
                FROM Proposed_Carrier__c
                WHERE Policy__c = :policy.Id AND Source__c = 'Briza'
            ];
            System.assertEquals(true, response, 'Expecting true as response.');
            System.assertEquals(2, proposedCarriers.size(), 'Expecting 2 proposed carriers.');
        }
    }

    /**
     * @description Tests the requote functionality for a policy.
     *              Verifies that the quote creation flag is reset to allow
     *              for new quotes to be generated.
     */
    @isTest
    static void requoteTest() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id, Briza_IsQuoteCreated__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = 'General Liability'
            LIMIT 1
        ];
        policy.Briza_IsQuoteCreated__c = true;
        update policy;
        System.runAs(producerUser) {
            Test.startTest();
            Boolean response = RI_BrizaController.requote(policy.Id);
            Test.stopTest();
            System.assertEquals(true, response, 'Expecting true as response.');
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, Briza_IsQuoteCreated__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
                LIMIT 1
            ];
            System.assertEquals(
                false,
                updatedPolicy.Briza_IsQuoteCreated__c,
                'Expecting Briza_IsQuoteCreated__c to be false from requote.'
            );
        }
    }

    /**
     * @description Tests restarting the entire quote process for a policy.
     *              Verifies that all Briza-related flags and IDs are cleared
     *              to allow the quote process to start fresh.
     */
    @isTest
    static void restartQuoteTest() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT
                Id,
                Briza_PreApplicationId__c,
                Briza_ApplicationId__c,
                Briza_IsApplicationPatched__c,
                Briza_IsQuoteCreated__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = 'General Liability'
            LIMIT 1
        ];
        policy.Briza_IsQuoteCreated__c = true;
        policy.Briza_PreApplicationId__c = 'application-id-001';
        policy.Briza_ApplicationId__c = 'application-id-001';
        policy.Briza_IsApplicationPatched__c = true;
        update policy;
        System.runAs(producerUser) {
            Test.startTest();
            Boolean response = RI_BrizaController.restartQuote(policy.Id);
            Test.stopTest();
            System.assertEquals(true, response, 'Expecting true as response.');
            VRNA__Policy__c updatedPolicy = [
                SELECT
                    Id,
                    Briza_PreApplicationId__c,
                    Briza_ApplicationId__c,
                    Briza_IsApplicationPatched__c,
                    Briza_IsQuoteCreated__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
                LIMIT 1
            ];
            System.assertEquals(
                false,
                updatedPolicy.Briza_IsQuoteCreated__c,
                'Expecting Briza_IsQuoteCreated__c to be false from restartQuote.'
            );
            System.assertEquals(
                null,
                updatedPolicy.Briza_PreApplicationId__c,
                'Expecting Briza_PreApplicationId__c to be null from restartQuote.'
            );
            System.assertEquals(
                null,
                updatedPolicy.Briza_ApplicationId__c,
                'Expecting Briza_ApplicationId__c to be null from restartQuote.'
            );
            System.assertEquals(
                false,
                updatedPolicy.Briza_IsApplicationPatched__c,
                'Expecting Briza_IsApplicationPatched__c to be false from restartQuote.'
            );
        }
    }

    /**
     * @description Tests retrieving available carriers for a brokerage.
     *              Verifies that carrier credentials and availability information
     *              can be fetched from Briza for the given brokerage ID.
     */
    @isTest
    static void getAvailableCarriersTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            List<RI_BrizaDTO.CredentialWrapperDTO> response = RI_BrizaCredentialController.getAvailableCarriers(
                'brokerage-id-001'
            );
            Test.stopTest();
            System.assertNotEquals(null, response, 'Expecting response to not be null.');
        }
    }

    /**
     * @description Tests retrieving credential key mappings.
     *              Verifies that the system can provide the required credential
     *              keys structure for carrier authentication setup.
     */
    @isTest
    static void getCredentialKeysTest() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        System.runAs(producerUser) {
            Test.startTest();
            Map<String, List<Map<String, String>>> response = RI_BrizaCredentialController.getCredentialKeys();
            Test.stopTest();
            System.assertNotEquals(null, response, 'Expecting response to not be null.');
        }
    }

    /**
     * @description Tests retrieving the current user's brokerage ID.
     *              Verifies that the brokerage ID can be fetched from the
     *              current user's profile for Briza API authentication.
     */
    @isTest
    static void getBrokerageIdTest() {
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        System.runAs(producerUser) {
            Test.startTest();
            String brokerageId = RI_BrizaCredentialController.getBrokerageId();
            Test.stopTest();
            System.assertEquals('brokerage-id-001', brokerageId, 'Expecting brokerage-id-001 as response.');
        }
    }

    /**
     * @description Tests creating new carrier credentials in Briza.
     *              Verifies that new carrier authentication credentials
     *              can be successfully created for the brokerage.
     */
    /**
     * @description Creates test request body for credential operations
     * @return Map<String, Object> Test request body with carrier slug and credentials
     */
    private static Map<String, Object> createTestCredentialRequestBody() {
        Map<String, Object> requestBody = new Map<String, Object>();
        requestBody.put('underwriterSlug', 'chubb');
        requestBody.put('credentials', new Map<String, Object>{ 'username' => 'testuser', 'password' => 'testpass' });
        return requestBody;
    }

    @isTest
    static void createCredentialTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            Map<String, Object> requestBody = createTestCredentialRequestBody();
            Boolean response = RI_BrizaCredentialController.createCredential(requestBody);
            Test.stopTest();
            System.assertEquals(true, response, 'Expecting true if credential is created.');
        }
    }

    /**
     * @description Tests updating existing carrier credentials in Briza.
     *              Verifies that carrier authentication credentials
     *              can be modified with new values.
     */
    @isTest
    static void updateCredentialTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            Map<String, Object> requestBody = createTestCredentialRequestBody();
            String credentialId = 'credential-id-001';
            String brokerageId = 'brokerage-id-001';
            Boolean response = RI_BrizaCredentialController.updateCredential(brokerageId, credentialId, requestBody);
            Test.stopTest();
            System.assertEquals(true, response, 'Expecting true if credential is updated.');
        }
    }

    /**
     * @description Tests deleting carrier credentials from Briza.
     *              Verifies that carrier authentication credentials
     *              can be removed from the brokerage configuration.
     */
    @isTest
    static void deleteCredentialTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            String credentialId = 'credential-id-001';
            String brokerageId = 'brokerage-id-001';
            Boolean response = RI_BrizaCredentialController.deleteCredential(brokerageId, credentialId);
            Test.stopTest();
            System.assertEquals(true, response, 'Expecting true if credential is deleted.');
        }
    }

    /**
     * @description Tests retrieving coverage options for a quote.
     *              Verifies that coverage questionnaire data can be fetched
     *              from Briza for a specific quote ID.
     */
    @isTest
    static void getCoveragesTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            RI_BrizaDTO.QuestionnaireDTO coverages = RI_BrizaCoverageService.getCoverages('quote-id-001');
            Test.stopTest();
            System.assertNotEquals(null, coverages, 'Expecting response to not be null.');
        }
    }

    /**
     * @description Tests retrieving acknowledgment requirements for a quote.
     *              Verifies that acknowledgment questionnaire data can be fetched
     *              from Briza for a specific quote ID.
     */
    @isTest
    static void getAcknowledgementsTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            RI_BrizaDTO.QuestionnaireDTO coverages = RI_BrizaCoverageService.getAcknowledgements('quote-id-001');
            Test.stopTest();
            System.assertNotEquals(null, coverages, 'Expecting response to not be null.');
        }
    }

    /**
     * @description Tests updating coverage and acknowledgment selections.
     *              Verifies that coverage choices and acknowledgments
     *              can be submitted back to Briza for a quote.
     */
    @isTest
    static void patchCoveragesTest() {
        RI_Briza__c settings = new RI_Briza__c(Api_Url__c = 'https://test.briza.com/api', Api_Key__c = 'testApiKey');
        insert settings;
        User producerUser = [SELECT Id FROM User WHERE Username = 'produceruser@renegadeinsurance.com' LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
        System.runAs(producerUser) {
            Test.startTest();
            Map<String, Object> requestBody = new Map<String, Object>();
            Boolean response = RI_BrizaCoverageService.patchCoverages('quote-id-001', requestBody);
            Test.stopTest();
            System.assertEquals(true, response, 'Expecting true if coverages & acknowledgements are patched.');
        }
    }
}
