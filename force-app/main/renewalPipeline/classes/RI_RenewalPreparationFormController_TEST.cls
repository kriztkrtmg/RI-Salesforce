/**
 * @description Test class for RI_RenewalPreparationFormController
 * @author Ranjan Koirala
 * @group Renewal Preparation
 * @last modified on 2025-07-02
 * @last modified by Ranjan Koirala
 **/
@IsTest
private class RI_RenewalPreparationFormController_TEST {
    private static Id testAccountId;
    private static Id testPolicyId;

    @TestSetup
    static void setupTestData() {
        // Create admin user
        User adminUser = RI_TestUtility.createAdminUser();

        User testUser;

        System.runAs(adminUser) {
            // Create test user
            Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;

            testUser = RI_TestUtility.createUser('Test', 'User', profileId);
            testUser.VRNA__Account_Manager__c = true;
            testUser.VRNA__Producer__c = true;
            testUser.Id = null;
            insert testUser;

            // Assign minimal access permission set to access Risk_Profile__c
            Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
            insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = permSetId);
        }

        System.runAs(testUser) {
            // Create accounts
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAccount;

            Account billingCompanyAccount = RI_TestUtility.createCarrierAccount('Test Billing Company');
            insert billingCompanyAccount;

            Account testAccount = RI_TestUtility.createAccount('Test Account for Renewal Preparation');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            testAccount.VRNA__Email__c = 'testforrenewalprep@example.com';
            insert testAccount;

            testAccountId = testAccount.Id;

            // Create test policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Written_PL')
                .getRecordTypeId();
            testPolicy.VRNA__Status__c = 'Pre-Qualification';
            testPolicy.VRNA__Effective_Date__c = Date.today();
            testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(90);
            testPolicy.Policy_Term__c = 'Other';
            testPolicy.VRNA__Billing_Frequency__c = 'Full Payment';
            testPolicy.VRNA__Policy_Type__c = 'Personal Auto';
            testPolicy.VRNA__Account_Manager__c = testUser.Id;
            // testPolicy.VRNA__Primary_Producer__c = testUser.Id;
            testPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
            testPolicy.VRNA__Branch__c = 'Platform';
            testPolicy.VRNA__Department__c = 'Personal';
            testPolicy.VRNA__House__c = true;

            insert testPolicy;

            testPolicyId = testPolicy.Id;

            Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(
                billingCompanyAccount.Id,
                testPolicy.Id
            );
            proposedCarrier.Status__c = 'Won';
            insert proposedCarrier;

            testPolicy.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
            testPolicy.Approval_Status__c = 'Approved';
            testPolicy.VRNA__Status__c = 'New';
            testPolicy.Date_Bound__c = Date.today();
            testPolicy.VRNA__Agency_Code__c = 'AGC123';
            testPolicy.VRNA__Policy_Number__c = 'POL_TEST_RENEWAL_12345';
            testPolicy.VRNA__Billing_Company__c = billingCompanyAccount.Id;
            testPolicy.VRNA__Billing_Type__c = 'Agency';
            testPolicy.Payment_Type__c = 'ACH / EFT';
            testPolicy.VRNA__Address_1__c = '655 Unisia Drive';
            testPolicy.VRNA__City__c = 'Monroe';
            testPolicy.VRNA__Postal_Code__c = '30655';
            testPolicy.VRNA__State_txt__c = 'GA';
            testPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            testPolicy.Initial_Amount_Collected__c = 600;
            update testPolicy;

            VRNA.customClone.cloneRemarketPolicy(testPolicy.Id);
        }
    }

    /**
     * @description Tests successful retrieval of policy details
     * Verifies that getPolicyDetails returns the correct policy information
     */
    @IsTest
    static void testGetPolicyDetailsSuccess() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];
        System.assertNotEquals(null, policy, 'Policy should be found.');

        System.runAs(u) {
            Test.startTest();
            VRNA__Policy__c result = RI_RenewalPreparationFormController.getPolicyDetails(policy.Id);
            Test.stopTest();

            // Verify the result
            System.assertNotEquals(null, result, 'Policy details should not be null');
            System.assertEquals(policy.Id, result.Id, 'Policy ID should match');
            System.assertEquals('New', result.VRNA__Status__c, 'Policy should be New');
            System.assertEquals('POL_TEST_RENEWAL_12345', result.VRNA__Policy_Number__c, 'Policy number should match');
            System.assertEquals('Personal', result.VRNA__Department__c, 'Department should be Personal');
            System.assertEquals('Personal Auto', result.VRNA__Policy_Type__c, 'Policy type should be Personal Auto');
        }
    }

    /**
     * @description Tests error handling when policy ID is invalid
     * Verifies that appropriate error is thrown for invalid policy ID
     */
    @IsTest
    static void testGetPolicyDetailsInvalidPolicyId() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        // Create an invalid policy ID
        Id invalidPolicyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

        System.runAs(u) {
            Test.startTest();
            try {
                VRNA__Policy__c result = RI_RenewalPreparationFormController.getPolicyDetails(invalidPolicyId);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for invalid policy ID');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Error retrieving policy details:'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests successful submission of renewal preparation form
     * Verifies that submitRenewalPreparation creates a risk profile correctly
     */
    @IsTest
    static void testSubmitRenewalPreparationSuccess() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];

        // Prepare renewal data
        Map<String, Object> renewalData = new Map<String, Object>{
            'recentClaim' => true,
            'changeInContact' => false,
            'changeInUser' => true,
            'policyReEvaluationRequested' => false,
            'changeInVehicle' => true,
            'driveMoreOrLess' => 'More',
            'vehicleForDelivery' => false,
            'usageBasedInsurance' => true,
            'recentTrafficViolation' => false,
            'roadsideRentalReimbursement' => true,
            'youthfulDriver' => true,
            'renovationsInLast12Months' => false,
            'newValuablesAdded' => true,
            'updatedSafetyFeatures' => false,
            'rentedProperty' => true,
            'smartHomeDevices' => false,
            'interestedInFloodEarthquakeServiceLine' => true,
            'isAgentSubmitted' => false
        };

        System.runAs(u) {
            Test.startTest();
            String result = RI_RenewalPreparationFormController.submitRenewalPreparation(policy.Id, renewalData);
            Test.stopTest();

            // Verify the result message
            System.assertEquals(
                'Renewal preparation form submitted successfully',
                result,
                'Success message should match'
            );

            // Verify that a risk profile was created
            List<Risk_Profile__c> riskProfiles = [
                SELECT Id, Policy__c, Any_recent_claims_in_the_last_year__c, Any_new_drivers_or_operators__c
                FROM Risk_Profile__c
                WHERE Policy__c = :policy.Id
            ];
            System.assertEquals(1, riskProfiles.size(), 'One risk profile should be created');
            System.assertEquals(
                true,
                riskProfiles[0].Any_recent_claims_in_the_last_year__c,
                'Recent claim should be true'
            );
            System.assertEquals(true, riskProfiles[0].Any_new_drivers_or_operators__c, 'Change in user should be true');
        }
    }

    /**
     * @description Tests error handling when policy ID is null in submitRenewalPreparation
     * Verifies that appropriate error is thrown for null policy ID
     */
    @IsTest
    static void testSubmitRenewalPreparationNullPolicyId() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        // Prepare renewal data
        Map<String, Object> renewalData = new Map<String, Object>{ 'recentClaim' => true, 'changeInContact' => false };

        System.runAs(u) {
            Test.startTest();
            try {
                String result = RI_RenewalPreparationFormController.submitRenewalPreparation(null, renewalData);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for null policy ID');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Policy ID is required'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests error handling when renewal data is null
     * Verifies that appropriate error is thrown for null renewal data
     */
    @IsTest
    static void testSubmitRenewalPreparationNullRenewalData() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];

        System.runAs(u) {
            Test.startTest();
            try {
                String result = RI_RenewalPreparationFormController.submitRenewalPreparation(policy.Id, null);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for null renewal data');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Renewal preparation data is required'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests successful retrieval of existing risk profile
     * Verifies that getExistingRiskProfile returns the correct data
     */
    @IsTest
    static void testGetExistingRiskProfileSuccess() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];

        // Create a risk profile first
        Risk_Profile__c riskProfile = new Risk_Profile__c(
            Policy__c = policy.Id,
            Any_recent_claims_in_the_last_year__c = true,
            Any_changes_in_contact_info__c = false,
            Any_new_drivers_or_operators__c = true,
            Driving_frequency_change__c = 'More',
            Vehicle_used_for_delivery__c = false,
            Interested_in_usage_based_insurance__c = true
        );
        insert riskProfile;

        System.runAs(u) {
            Test.startTest();
            Map<String, Object> result = RI_RenewalPreparationFormController.getExistingRiskProfile(policy.Id);
            Test.stopTest();

            // Verify the result
            System.assertNotEquals(new Map<String, Object>(), result, 'Risk profile data should not be empty map');
            System.assertEquals(true, result.get('recentClaim'), 'Recent claim should be true');
            System.assertEquals(false, result.get('changeInContact'), 'Change in contact should be false');
            System.assertEquals(true, result.get('changeInUser'), 'Change in user should be true');
            System.assertEquals('More', result.get('driveMoreOrLess'), 'Drive more or less should be More');
            System.assertEquals(false, result.get('vehicleForDelivery'), 'Vehicle for delivery should be false');
            System.assertEquals(true, result.get('usageBasedInsurance'), 'Usage based insurance should be true');
        }
    }

    /**
     * @description Tests retrieval of existing risk profile when none exists
     * Verifies that getExistingRiskProfile returns null when no risk profile exists
     */
    @IsTest
    static void testGetExistingRiskProfileNoProfile() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];

        System.runAs(u) {
            Test.startTest();
            Map<String, Object> result = RI_RenewalPreparationFormController.getExistingRiskProfile(policy.Id);
            Test.stopTest();

            // Verify the result
            System.assertEquals(
                new Map<String, Object>(),
                result,
                'Risk profile data should be empty map when no profile exists'
            );
        }
    }

    /**
     * @description Tests successful creation of renewal preparation outreach
     * Verifies that createRenewalPrepOutreachAndSendEmail creates an outreach record
     */
    @IsTest
    static void testCreateRenewalPrepOutreachAndSendEmailSuccess() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Account__c, VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];

        System.runAs(u) {
            Test.startTest();
            String result = RI_RenewalPreparationFormController.createRenewalPrepOutreachAndSendEmail(policy.Id);
            Test.stopTest();

            // Verify the result message
            System.assertEquals(
                'Renewal preparation outreach created successfully',
                result,
                'Success message should match'
            );

            // Verify that an outreach record was created
            List<Outreach__c> outreaches = [
                SELECT Id, Account__c, Policy__c, Contact__c, Product_Type__c, Insurance_Type__c, FlowType__c
                FROM Outreach__c
                WHERE Policy__c = :policy.Id
            ];
            System.assertEquals(1, outreaches.size(), 'One outreach record should be created');
            System.assertEquals(policy.VRNA__Account__c, outreaches[0].Account__c, 'Account should match');
            System.assertEquals(policy.Id, outreaches[0].Policy__c, 'Policy should match');
            System.assertEquals('RENEWAL_PREPARATION', outreaches[0].Product_Type__c, 'Product type should match');
            System.assertEquals(
                policy.VRNA__Department__c,
                outreaches[0].Insurance_Type__c,
                'Insurance type should match'
            );
            System.assertEquals('RENEWAL_PREPARATION', outreaches[0].FlowType__c, 'Flow type should match');
        }
    }

    /**
     * @description Tests error handling when no contact is found for the account
     * Verifies that appropriate error is thrown when no contact exists
     */
    @IsTest
    static void testCreateRenewalPrepOutreachAndSendEmailNoContact() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];

        // Delete the contact to simulate no contact scenario
        Contact contactToDelete = [SELECT Id FROM Contact WHERE AccountId = :policy.VRNA__Account__c LIMIT 1];
        delete contactToDelete;

        System.runAs(u) {
            Test.startTest();
            try {
                String result = RI_RenewalPreparationFormController.createRenewalPrepOutreachAndSendEmail(policy.Id);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for no contact');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('No Contact found for the Account'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests successful update of policy status to Policy Review
     * Verifies that updateStatusToPolicyReview updates the policy status correctly
     */
    @IsTest
    static void testUpdateStatusToPolicyReviewSuccess() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Status__c
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c = :testPolicyId
            LIMIT 1
        ];

        System.runAs(u) {
            Test.startTest();
            RI_RenewalPreparationFormController.updateStatusToPolicyReview(policy.Id);
            Test.stopTest();

            // Verify that the policy status was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
                LIMIT 1
            ];
            System.assertEquals(
                'Policy Review',
                updatedPolicy.VRNA__Status__c,
                'Policy status should be updated to Policy Review'
            );
        }
    }

    /**
     * @description Tests the buildLeadRequest method with valid data
     * Verifies that the method correctly builds the lead request structure
     */
    @IsTest
    static void testBuildLeadRequestValidData() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        // Prepare renewal data
        Map<String, Object> renewalData = new Map<String, Object>{
            'recentClaim' => true,
            'changeInContact' => false,
            'changeInUser' => true,
            'driveMoreOrLess' => 'Less',
            'isAgentSubmitted' => true
        };

        System.runAs(u) {
            Test.startTest();
            // Use Test.isRunningTest() to access the private method
            RI_IncomingInboundLeadRequest result = RI_RenewalPreparationFormController.buildLeadRequest(renewalData);
            Test.stopTest();

            // Verify the result structure
            System.assertNotEquals(null, result, 'Lead request should not be null');
            System.assertNotEquals(null, result.opportunities, 'Opportunities should not be null');
            System.assertEquals(1, result.opportunities.size(), 'Should have one opportunity');
            System.assertNotEquals(
                null,
                result.opportunities[0].renewalPreparation,
                'Renewal preparation should not be null'
            );
            System.assertNotEquals(null, result.contact, 'Contact should not be null');
        }
    }

    /**
     * @description Tests the buildLeadRequest method with null data
     * Verifies that appropriate error is thrown for null data
     */
    @IsTest
    static void testBuildLeadRequestNullData() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            try {
                RI_IncomingInboundLeadRequest result = RI_RenewalPreparationFormController.buildLeadRequest(null);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for null data');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Renewal preparation data is required'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests the buildLeadRequest method with empty data
     * Verifies that appropriate error is thrown for empty data
     */
    @IsTest
    static void testBuildLeadRequestEmptyData() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        Map<String, Object> emptyData = new Map<String, Object>();

        System.runAs(u) {
            Test.startTest();
            try {
                RI_IncomingInboundLeadRequest result = RI_RenewalPreparationFormController.buildLeadRequest(emptyData);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for empty data');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Renewal preparation data is required'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests the getBooleanValue helper method with various input types
     * Verifies that the method correctly converts different types to boolean
     */
    @IsTest
    static void testGetBooleanValueHelper() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            // Test with null value
            Boolean result1 = RI_RenewalPreparationFormController.getBooleanValue(null);
            System.assertEquals(false, result1, 'Null should return false');

            // Test with boolean true
            Boolean result2 = RI_RenewalPreparationFormController.getBooleanValue(true);
            System.assertEquals(true, result2, 'Boolean true should return true');

            // Test with boolean false
            Boolean result3 = RI_RenewalPreparationFormController.getBooleanValue(false);
            System.assertEquals(false, result3, 'Boolean false should return false');

            // Test with string 'true'
            Boolean result4 = RI_RenewalPreparationFormController.getBooleanValue('true');
            System.assertEquals(true, result4, 'String "true" should return true');

            // Test with string 'false'
            Boolean result5 = RI_RenewalPreparationFormController.getBooleanValue('false');
            System.assertEquals(false, result5, 'String "false" should return false');

            // Test with other object type
            Boolean result6 = RI_RenewalPreparationFormController.getBooleanValue(123);
            System.assertEquals(false, result6, 'Non-boolean object should return false');
            Test.stopTest();
        }
    }

    /**
     * @description Tests the getStringValue helper method with various input types
     * Verifies that the method correctly converts different types to string
     */
    @IsTest
    static void testGetStringValueHelper() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            // Test with null value
            String result1 = RI_RenewalPreparationFormController.getStringValue(null);
            System.assertEquals('', result1, 'Null should return empty string');

            // Test with string value
            String result2 = RI_RenewalPreparationFormController.getStringValue('test string');
            System.assertEquals('test string', result2, 'String should return same string');

            // Test with integer value
            String result3 = RI_RenewalPreparationFormController.getStringValue(123);
            System.assertEquals('123', result3, 'Integer should return string representation');

            // Test with boolean value
            String result4 = RI_RenewalPreparationFormController.getStringValue(true);
            System.assertEquals('true', result4, 'Boolean should return string representation');
            Test.stopTest();
        }
    }

    /**
     * @description Tests the getAccountContactMap method indirectly through createRenewalPrepOutreachAndSendEmail
     * Verifies that the method correctly maps account to contact
     */
    @IsTest
    static void testGetAccountContactMap() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'POL_TEST_RENEWAL_12345'
            LIMIT 1
        ];

        System.runAs(u) {
            Test.startTest();
            String result = RI_RenewalPreparationFormController.createRenewalPrepOutreachAndSendEmail(policy.Id);
            Test.stopTest();

            // Verify that the outreach was created successfully, which means getAccountContactMap worked
            System.assertEquals(
                'Renewal preparation outreach created successfully',
                result,
                'Outreach should be created successfully'
            );
        }
    }
}
