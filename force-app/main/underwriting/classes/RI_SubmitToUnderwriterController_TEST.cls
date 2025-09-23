/**
 * @description Test class for RI_SubmitToUnderwriterController
 * @author Binod Mishra
 * @group Underwriting
 * @last modified on 2025-01-27
 */
@IsTest
private class RI_SubmitToUnderwriterController_TEST {
    private static Account testAccount;
    private static VRNA__Policy__c testPolicy;
    private static Account carrierAccount;

    /**
     * @description Setup test data for all tests
     */
    @TestSetup
    static void setupTestData() {
        // Get RNG Producer Profile
        Profile rngProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];
        List<User> users = new List<User>();
        // Create User 1 (submission creator)
        User user1 = RI_TestUtility.createUser('User', 'One', rngProfile.Id);
        user1.Username = 'test.user.one@yopmail.com';
        user1.Email = 'test.user.one@yopmail.com';
        user1.id = null;
        users.add(user1);
        // Create User 2 (submission updater)
        User user2 = RI_TestUtility.createUser('User', 'Two', rngProfile.Id);
        user2.Username = 'test.user.two@yopmail.com';
        user2.Email = 'test.user.two@yopmail.com';
        user2.id = null;
        users.add(user2);
        insert users;
        // Assign minimal access permission set to access Risk_Profile__c
        Id minimalPermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1]
        .Id;
        insert new PermissionSetAssignment(AssigneeId = user1.Id, PermissionSetId = minimalPermSetId);
        insert new PermissionSetAssignment(AssigneeId = user2.Id, PermissionSetId = minimalPermSetId);
        Id uwQueuePermSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Underwriter_Queue' LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = user2.Id, PermissionSetId = uwQueuePermSetId);

        System.runAs(user1) {
            // Create carrier account
            carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAccount;

            // Create test account with business started date
            testAccount = RI_TestUtility.createAccount('Test Business Account');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            testAccount.VRNA__Date_Business_Started__c = Date.today().addYears(-5); // 5 years ago
            testAccount.VRNA__D_B_A__c = 'Test DBA';
            testAccount.VRNA__Federal_TaxID__c = '12-3456789';
            testAccount.VRNA__NumberofLocations__c = 2;
            testAccount.VRNA__Number_of_Employees__c = 25;
            testAccount.AnnualRevenue = 1000000;
            testAccount.VRNA__Estimated_Payroll__c = 500000;
            insert testAccount;

            // Create test policy
            testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            testPolicy.VRNA__First_Named_Insured__c = 'Test Business Account';
            testPolicy.VRNA__Policy_Type__c = 'Accident';
            testPolicy.VRNA__Initial_Premium_Amount__c = 5000;
            testPolicy.VRNA__Target_Premium__c = 4500;
            testPolicy.VRNA__Issuing_Carrier__c = carrierAccount.Id;
            testPolicy.VRNA__Effective_Date__c = Date.today();
            testPolicy.VRNA__Expiration_Date__c = Date.today().addYears(1);
            testPolicy.OwnerId = user1.Id;
            insert testPolicy;

            // Create test underwriting submission
            Underwriting_Submission__c testSubmission = new Underwriting_Submission__c(
                Policy__c = testPolicy.Id,
                Status__c = 'Unclaimed',
                Required_Information__c = 'Please provide additional documentation.',
                Submitted_By__c = user1.Id,
                OwnerId = user2.Id
            );
            insert testSubmission;
        }
    }

    /**
     * @description Test successful retrieval of policy data
     */
    @IsTest
    static void testGetPolicyDataSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            // When
            Test.startTest();
            VRNA__Policy__c result = RI_SubmitToUnderwriterController.getPolicyData(policy.Id);
            Test.stopTest();

            // Then
            System.assertNotEquals(null, result, 'Policy data should be retrieved');
            System.assertEquals(
                'Test Business Account',
                result.VRNA__First_Named_Insured__c,
                'First named insured should match'
            );
            System.assertEquals('Test DBA', result.VRNA__Account__r.VRNA__D_B_A__c, 'DBA should match');
            System.assertEquals('Accident', result.VRNA__Policy_Type__c, 'Policy type should match');
            System.assertEquals(
                '12-3456789',
                result.VRNA__Account__r.VRNA__Federal_TaxID__c,
                'Federal Tax ID should match'
            );
            System.assertNotEquals(
                null,
                result.VRNA__Account__r.VRNA__Date_Business_Started__c,
                'Business started date should not be null'
            );
            System.assertEquals(
                2,
                result.VRNA__Account__r.VRNA__NumberofLocations__c,
                'Number of locations should match'
            );
            System.assertEquals(
                25,
                result.VRNA__Account__r.VRNA__Number_of_Employees__c,
                'Number of employees should match'
            );
            System.assertEquals(1000000, result.VRNA__Account__r.AnnualRevenue, 'Annual revenue should match');
            System.assertEquals(
                500000,
                result.VRNA__Account__r.VRNA__Estimated_Payroll__c,
                'Estimated payroll should match'
            );
            System.assertEquals('Test Carrier', result.VRNA__Issuing_Carrier__r.Name, 'Issuing carrier should match');
            System.assertEquals(5000, result.VRNA__Initial_Premium_Amount__c, 'Initial premium should match');
            System.assertEquals(4500, result.VRNA__Target_Premium__c, 'Target premium should match');
        }
    }

    /**
     * @description Test getPolicyData with null policy ID
     */
    @IsTest
    static void testGetPolicyDataNullPolicyId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.getPolicyData(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assert(
                    e.getMessage().contains('Policy Id must be provided') ||
                    e.getMessage().contains('Script-thrown exception'),
                    'Error message should contain expected text'
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test getPolicyData with invalid policy ID
     */
    @IsTest
    static void testGetPolicyDataInvalidPolicyId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Id invalidId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            // When
            Test.startTest();
            VRNA__Policy__c result = RI_SubmitToUnderwriterController.getPolicyData(invalidId);
            Test.stopTest();

            // Then
            System.assertEquals(null, result, 'Should return null for invalid policy ID');
        }
    }

    /**
     * @description Test successful save of underwriting info
     */
    @IsTest
    static void testSaveUnderwriterInfoSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c, OwnerId FROM VRNA__Policy__c LIMIT 1];
            String submissionReason = 'Agent Needs Guidance';
            String coverageLimits = 'General Liability: $1M per occurrence, $2M aggregate';
            Decimal targetPremium = 4800.00;

            // When
            Test.startTest();
            Map<String, Object> data = new Map<String, Object>();
            data.put('policyId', policy.Id);
            data.put('submissionReason', submissionReason);
            data.put('coverageLimits', coverageLimits);
            data.put('targetPremium', targetPremium);
            data.put('numberOfEmployees', 10);
            data.put('annualRevenue', 1000000);
            data.put('estimatedPayroll', 500000);
            data.put('yearsOfExperience', '10+');
            data.put('numberOfLocations', 2);
            data.put('dba', 'Test DBA');
            data.put('federalTaxID', '12-3456789');

            // Add test risk locations
            List<Map<String, Object>> riskLocations = new List<Map<String, Object>>();
            Map<String, Object> location1 = new Map<String, Object>{
                'street' => '123 Test Street',
                'city' => 'Test City',
                'state' => 'GA',
                'country' => 'US',
                'postalCode' => '30309'
            };
            Map<String, Object> location2 = new Map<String, Object>{
                'street' => '456 Another Street',
                'city' => 'Another City',
                'state' => 'FL',
                'country' => 'US',
                'postalCode' => '33101'
            };
            riskLocations.add(location1);
            riskLocations.add(location2);
            data.put('riskLocations', riskLocations);

            Id submissionId = RI_SubmitToUnderwriterController.saveUnderwriterInfo(data);
            System.assertNotEquals(null, submissionId, 'Should return a submission ID');
            Test.stopTest();

            // Then
            // Verify policy was updated
            VRNA__Policy__c updatedPolicy = [
                SELECT Id, VRNA__Target_Premium__c, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];
            System.assertEquals(4800.00, updatedPolicy.VRNA__Target_Premium__c, 'Target premium should be updated');
            System.assertEquals(
                'Submission to Underwriters',
                updatedPolicy.VRNA__Status__c,
                'Status should be updated'
            );

            User user2 = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
            System.runAs(user2) {
                // Verify underwriting submission was created
                List<Underwriting_Submission__c> submissions = [
                    SELECT
                        Id,
                        Policy__c,
                        Submission_Reason__c,
                        Coverage_and_Limits_Details__c,
                        Account__c,
                        Status__c,
                        CreatedDate,
                        Submitted_By__c,
                        Email__c,
                        Phone__c,
                        OwnerId
                    FROM Underwriting_Submission__c
                    WHERE Policy__c = :policy.Id
                    ORDER BY CreatedDate DESC
                ];
                System.assertEquals(true, submissions.size() >= 1, 'One underwriting submission should be created');

                Underwriting_Submission__c submission = submissions[0];
                System.assertEquals(policy.Id, submission.Policy__c, 'Policy should match');
                System.assertEquals(
                    submissionReason,
                    submission.Submission_Reason__c,
                    'Submission reason should match'
                );
                System.assertEquals(
                    coverageLimits,
                    submission.Coverage_and_Limits_Details__c,
                    'Coverage limits should match'
                );
                System.assertEquals(policy.VRNA__Account__c, submission.Account__c, 'Account should match');
                System.assertEquals('Unclaimed', submission.Status__c, 'Status should be Unclaimed');

                // Verify Property records were created
                List<Property__c> properties = [
                    SELECT
                        Id,
                        Account__c,
                        Property_Street__c,
                        Property_City__c,
                        Property_State__c,
                        Property_Country__c,
                        Property_Postal_Code__c,
                        Lookup_Source__c
                    FROM Property__c
                    WHERE Account__c = :policy.VRNA__Account__c AND Lookup_Source__c = 'UnderwritingSubmission'
                ];
                System.assertEquals(2, properties.size(), 'Two Property records should be created');

                // Verify PL_Schedule records were created
                List<VRNA__PL_Schedule__c> schedules = [
                    SELECT
                        Id,
                        VRNA__Policy__c,
                        RecordType.Name,
                        VRNA__Location_PhysicalAddress_LineOne__c,
                        VRNA__Location_PhysicalAddress_CityName__c,
                        VRNA__Location_PhysicalAddress_StateOrProvince__c,
                        VRNA__Country__c,
                        VRNA__Location_PhysicalAddress_PostalCode__c,
                        PL_Property_Assets__c
                    FROM VRNA__PL_Schedule__c
                    WHERE VRNA__Policy__c = :policy.Id AND RecordType.Name = 'Locations'
                ];
                System.assertEquals(2, schedules.size(), 'Two PL_Schedule records should be created');

                // Verify the relationship between Property and PL_Schedule
                for (VRNA__PL_Schedule__c schedule : schedules) {
                    System.assertNotEquals(
                        null,
                        schedule.PL_Property_Assets__c,
                        'PL_Schedule should be linked to Property'
                    );
                }
            }
        }
    }

    /**
     * @description Test saveUnderwriterInfo with null policy ID
     */
    @IsTest
    static void testSaveUnderwriterInfoNullPolicyId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.two@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // When & Then
            Test.startTest();
            try {
                Map<String, Object> data = new Map<String, Object>();
                data.put('policyId', null);
                data.put('submissionReason', 'Agent Needs Guidance');
                data.put('coverageLimits', '');
                data.put('targetPremium', 0);
                RI_SubmitToUnderwriterController.saveUnderwriterInfo(data);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals(
                    'Insufficient access to update Policy',
                    e.getMessage(),
                    'Error message should contain expected text'
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test saveUnderwriterInfo with policy already in submission status
     */
    @IsTest
    static void testSaveUnderwriterInfoPolicyAlreadySubmitted() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            policy.VRNA__Status__c = 'Submission to Underwriters';
            update policy;

            Map<String, Object> data = new Map<String, Object>();
            data.put('policyId', policy.Id);
            data.put('submissionReason', 'Agent Needs Guidance');
            data.put('coverageLimits', 'Limits');
            data.put('targetPremium', 1000.00);

            // When
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.saveUnderwriterInfo(data);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals(
                    'Policy is already submitted to underwriters',
                    e.getMessage(),
                    'Error message should contain expected text'
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test saveUnderwriterInfo with invalid policy ID
     */
    @IsTest
    static void testSaveUnderwriterInfoInvalidPolicyId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Id invalidId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
            Map<String, Object> data = new Map<String, Object>();
            data.put('policyId', invalidId);
            data.put('submissionReason', '');
            data.put('coverageLimits', '');
            data.put('targetPremium', 0);

            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.saveUnderwriterInfo(data);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals(
                    'List has no rows for assignment to SObject',
                    e.getMessage(),
                    'Error message should contain expected text'
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test saveUnderwriterInfo with empty required fields
     */
    @IsTest
    static void testSaveUnderwriterInfoEmptyFields() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Map<String, Object> data = new Map<String, Object>();
            data.put('policyId', policy.Id);
            data.put('submissionReason', '');
            data.put('coverageLimits', '');
            data.put('targetPremium', 0);

            // When
            Test.startTest();
            Id submissionId = RI_SubmitToUnderwriterController.saveUnderwriterInfo(data);
            System.assertNotEquals(null, submissionId, 'Should return a submission ID');
            Test.stopTest();

            // Then
            // Should still create the submission with empty values
            List<Underwriting_Submission__c> submissions = [
                SELECT Id
                FROM Underwriting_Submission__c
                WHERE Policy__c = :policy.Id
                ORDER BY CreatedDate DESC
            ];
            System.assertEquals(
                true,
                submissions.size() >= 1,
                'Underwriting submission should be created even with empty fields'
            );
        }
    }

    @IsTest
    static void testSaveUnderwriterInfoWithLargeValues() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{
                'policyId' => policy.Id,
                'submissionReason' => 'Others', // Use valid picklist value
                'coverageLimits' => 'B'.repeat(250), // Use field limit
                'targetPremium' => 999999999.99, // Large number
                'numberOfEmployees' => 999999,
                'annualRevenue' => 999999999999.99,
                'estimatedPayroll' => 999999999999.99
            };

            // When
            Test.startTest();
            Id submissionId = RI_SubmitToUnderwriterController.saveUnderwriterInfo(data);
            System.assertNotEquals(null, submissionId, 'Should return a submission ID');
            Test.stopTest();

            // Then
            List<Underwriting_Submission__c> submissions = [
                SELECT Id, Submission_Reason__c, Coverage_and_Limits_Details__c
                FROM Underwriting_Submission__c
                WHERE Policy__c = :policy.Id
                ORDER BY CreatedDate DESC
            ];
            System.assertEquals(true, submissions.size() >= 1, 'Should create submission with large values');
            System.assertEquals(
                'Others',
                submissions[0].Submission_Reason__c,
                'Submission reason should match picklist value'
            );
            System.assertEquals(
                'B'.repeat(250),
                submissions[0].Coverage_and_Limits_Details__c,
                'Large coverage limits should be saved'
            );
        }
    }

    /**
     * @description Test successful submission of required information
     */
    @IsTest
    static void testSubmitRequiredInformationSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];

        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c LIMIT 1];
            Underwriting_Submission__c submission = [
                SELECT Id, Status__c, Required_Information__c
                FROM Underwriting_Submission__c
                LIMIT 1
            ];
            submission.Claimed__c = true;
            update submission;

            String testResponse = 'Here is the additional documentation as requested.';

            // When
            Test.startTest();
            RI_SubmitToUnderwriterController.submitRequiredInformation(policy.Id, submission.Id, testResponse);
            Test.stopTest();

            // Then
            VRNA__Policy__c updatedPolicy = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c, Required_Information__c
                FROM Underwriting_Submission__c
                WHERE Id = :submission.Id
            ];

            System.assertEquals(
                'Submission to Underwriters',
                updatedPolicy.VRNA__Status__c,
                'Policy status should be updated to Submission to Underwriters'
            );
            System.assertEquals(
                'Reviewing',
                updatedSubmission.Status__c,
                'Submission status should be updated to Reviewing'
            );
            System.assert(
                updatedSubmission.Required_Information__c.contains(testResponse),
                'Response should be appended to required information'
            );
        }
    }

    // Tests for checkSubmissionStatus method
    @IsTest
    static void testCheckSubmissionStatusSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given - Create a fresh policy without any submissions
            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Name = 'Test Policy for Status Check';
            policy.VRNA__Status__c = 'Draft';
            policy.VRNA__Account__c = [SELECT Id FROM Account LIMIT 1].Id;
            policy.VRNA__Policy_Type__c = 'Accident';
            insert policy;

            // When
            Test.startTest();
            Map<String, Object> result = RI_SubmitToUnderwriterController.checkSubmissionStatus(policy.Id);
            Test.stopTest();

            // Then
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertNotEquals(null, result.get('policyStatus'), 'Policy status should be returned');
            System.assertEquals(false, result.get('hasSubmission'), 'Should indicate no existing submission');
        }
    }

    @IsTest
    static void testCheckSubmissionStatusWithExistingSubmission() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            // Ensure there's an existing submission for this policy
            List<Underwriting_Submission__c> existingSubmissions = [
                SELECT Id
                FROM Underwriting_Submission__c
                WHERE Policy__c = :policy.Id
                LIMIT 1
            ];
            System.assert(!existingSubmissions.isEmpty(), 'Should have existing submissions for this test');

            // When
            Test.startTest();
            Map<String, Object> result = RI_SubmitToUnderwriterController.checkSubmissionStatus(policy.Id);
            Test.stopTest();

            // Then
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(true, result.get('hasSubmission'), 'Should indicate existing submission');
            System.assertNotEquals(null, result.get('submissionId'), 'Submission ID should be returned');
            System.assertNotEquals(null, result.get('submissionStatus'), 'Submission status should be returned');
        }
    }

    // Tests for getRequiredInformation method
    @IsTest
    static void testGetRequiredInformationSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];
            submission.Required_Information__c = 'Please provide additional documentation';
            submission.Claimed__c = true; // Set claimed to avoid validation rule
            update submission;

            // When
            Test.startTest();
            String result = RI_SubmitToUnderwriterController.getRequiredInformation(submission.Id);
            Test.stopTest();

            // Then
            System.assertEquals('Please provide additional documentation', result, 'Required information should match');
        }
    }

    // Tests for updateRequiredInformationResponse method
    @IsTest
    static void testUpdateRequiredInformationResponseSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];
            submission.Claimed__c = true; // Set claimed to avoid validation rule
            update submission;
            String response = 'Here is the requested information';

            // When
            Test.startTest();
            RI_SubmitToUnderwriterController.updateRequiredInformationResponse(submission.Id, response);
            Test.stopTest();

            // Then
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c
                FROM Underwriting_Submission__c
                WHERE Id = :submission.Id
            ];
            System.assertEquals('Reviewing', updatedSubmission.Status__c, 'Status should be updated to Reviewing');

            // Verify RI_Notes__c record was created
            List<RI_Notes__c> notes = [
                SELECT Id, Content__c, Underwriting_Submission__c
                FROM RI_Notes__c
                WHERE Underwriting_Submission__c = :submission.Id
            ];
            System.assertEquals(1, notes.size(), 'One RI_Notes__c record should be created');
            System.assertEquals(response, notes[0].Content__c, 'Note content should match response');
        }
    }

    // Tests for getRiskLocations method
    @IsTest
    static void testGetRiskLocationsSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];

            // When
            Test.startTest();
            List<Map<String, Object>> result = RI_SubmitToUnderwriterController.getRiskLocations(submission.Id);
            Test.stopTest();

            // Then
            System.assertNotEquals(null, result, 'Result should not be null');
            // The result might be empty if no risk locations were created, which is expected
        }
    }

    @IsTest
    static void testGetRiskLocationsWithNoPolicy() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given - Create a submission without a policy
            Underwriting_Submission__c submission = new Underwriting_Submission__c();
            submission.Policy__c = null;
            insert submission;

            // When
            Test.startTest();
            List<Map<String, Object>> result = RI_SubmitToUnderwriterController.getRiskLocations(submission.Id);
            Test.stopTest();

            // Then
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(0, result.size(), 'Result should be empty when no policy is associated');
        }
    }

    @IsTest
    static void testGetRiskLocationsWithActualData() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given - Create test data with risk locations
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];
            Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];

            // Create Property records
            Property__c property1 = new Property__c();
            property1.Account__c = policy.VRNA__Account__c;
            property1.Property_Street__c = '123 Test Street';
            property1.Property_City__c = 'Test City';
            property1.Property_State__c = 'GA';
            property1.Property_Country__c = 'US';
            property1.Property_Postal_Code__c = '30309';
            property1.Lookup_Source__c = 'UnderwritingSubmission';

            Property__c property2 = new Property__c();
            property2.Account__c = policy.VRNA__Account__c;
            property2.Property_Street__c = '456 Another Street';
            property2.Property_City__c = 'Another City';
            property2.Property_State__c = 'FL';
            property2.Property_Country__c = 'US';
            property2.Property_Postal_Code__c = '33101';
            property2.Lookup_Source__c = 'UnderwritingSubmission';

            insert new List<Property__c>{ property1, property2 };

            // Create PL_Schedule records
            Id locationRecordTypeId = Schema.sObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
                .get('Locations')
                .getRecordTypeId();

            VRNA__PL_Schedule__c schedule1 = new VRNA__PL_Schedule__c();
            schedule1.RecordTypeId = locationRecordTypeId;
            schedule1.VRNA__Policy__c = policy.Id;
            schedule1.VRNA__Location_PhysicalAddress_LineOne__c = '123 Test Street';
            schedule1.VRNA__Location_PhysicalAddress_CityName__c = 'Test City';
            schedule1.VRNA__Location_PhysicalAddress_StateOrProvince__c = 'GA';
            schedule1.VRNA__Country__c = 'US';
            schedule1.VRNA__Location_PhysicalAddress_PostalCode__c = '30309';
            schedule1.PL_Property_Assets__c = property1.Id;
            schedule1.VRNA__Full_Name__c = '123 Test Street, Test City, GA 30309';

            VRNA__PL_Schedule__c schedule2 = new VRNA__PL_Schedule__c();
            schedule2.RecordTypeId = locationRecordTypeId;
            schedule2.VRNA__Policy__c = policy.Id;
            schedule2.VRNA__Location_PhysicalAddress_LineOne__c = '456 Another Street';
            schedule2.VRNA__Location_PhysicalAddress_CityName__c = 'Another City';
            schedule2.VRNA__Location_PhysicalAddress_StateOrProvince__c = 'FL';
            schedule2.VRNA__Country__c = 'US';
            schedule2.VRNA__Location_PhysicalAddress_PostalCode__c = '33101';
            schedule2.PL_Property_Assets__c = property2.Id;
            schedule2.VRNA__Full_Name__c = '456 Another Street, Another City, FL 33101';

            insert new List<VRNA__PL_Schedule__c>{ schedule1, schedule2 };

            // When
            Test.startTest();
            List<Map<String, Object>> result = RI_SubmitToUnderwriterController.getRiskLocations(submission.Id);
            Test.stopTest();

            // Then
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assertEquals(2, result.size(), 'Should return 2 risk locations');

            // Verify first location
            Map<String, Object> location1 = result[0];
            System.assertEquals(1, location1.get('locationNumber'), 'First location should be numbered 1');
            System.assertEquals(
                '123 Test Street, Test City, GA 30309',
                location1.get('fullAddress'),
                'Full address should match'
            );
            System.assertEquals('123 Test Street', location1.get('street'), 'Street should match');
            System.assertEquals('Test City', location1.get('city'), 'City should match');
            System.assertEquals('GA', location1.get('state'), 'State should match');
            System.assertEquals('US', location1.get('country'), 'Country should match');
            System.assertEquals('30309', location1.get('postalCode'), 'Postal code should match');

            // Verify second location
            Map<String, Object> location2 = result[1];
            System.assertEquals(2, location2.get('locationNumber'), 'Second location should be numbered 2');
            System.assertEquals(
                '456 Another Street, Another City, FL 33101',
                location2.get('fullAddress'),
                'Full address should match'
            );
        }
    }

    // Test for sendNotificationToOwner method (private method tested indirectly)
    @IsTest
    static void testSendNotificationToOwner() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Underwriting_Submission__c submission = [SELECT Id, Name, OwnerId FROM Underwriting_Submission__c LIMIT 1];
            submission.Claimed__c = true; // Set claimed to avoid validation rule
            update submission;
            String response = 'Test notification response';

            // When - This will trigger sendNotificationToOwner internally
            Test.startTest();
            RI_SubmitToUnderwriterController.updateRequiredInformationResponse(submission.Id, response);
            Test.stopTest();

            // Then - Verify the method executed without errors
            // The notification sending is tested indirectly through successful execution
            // If sendNotificationToOwner had errors, the test would fail
            Underwriting_Submission__c updatedSubmission = [
                SELECT Id, Status__c
                FROM Underwriting_Submission__c
                WHERE Id = :submission.Id
            ];
            System.assertEquals('Reviewing', updatedSubmission.Status__c, 'Status should be updated to Reviewing');
        }
    }
}
