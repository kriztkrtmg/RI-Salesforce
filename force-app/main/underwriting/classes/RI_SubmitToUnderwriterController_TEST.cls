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
            String submissionReason = 'Complex risk requiring underwriter review';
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
                        Reason_for_Submitting_to_Underwriter__c,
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
                    submission.Reason_for_Submitting_to_Underwriter__c,
                    'Submission reason should match'
                );
                System.assertEquals(
                    coverageLimits,
                    submission.Coverage_and_Limits_Details__c,
                    'Coverage limits should match'
                );
                System.assertEquals(policy.VRNA__Account__c, submission.Account__c, 'Account should match');
                System.assertEquals('Unclaimed', submission.Status__c, 'Status should be Unclaimed');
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
                data.put('submissionReason', '');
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
            data.put('submissionReason', 'Reason');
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

    /**
     * @description Test years of experience calculation
     */
    @IsTest
    static void testYearsOfExperienceCalculationSuccess() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            // When
            Test.startTest();
            VRNA__Policy__c result = RI_SubmitToUnderwriterController.getPolicyData(policy.Id);
            Test.stopTest();

            // Then
            Date businessStarted = result.VRNA__Account__r.VRNA__Date_Business_Started__c;
            System.assertNotEquals(null, businessStarted, 'Business started date should not be null');
            System.assert(businessStarted < Date.today(), 'Business should have started in the past');
            System.assert(
                businessStarted.year() <= Date.today().year() - 4,
                'Business should have started at least 4 years ago'
            );
        }
    }

    // ============================================================================
    // Tests for getRequiredInformation method
    // ============================================================================

    /**
     * @description Test successful retrieval of required information
     */
    @IsTest
    static void testGetRequiredInformation_Success() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Create test underwriting submission
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Underwriting_Submission__c testSubmission = new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Account__c = testAccount.Id,
                Status__c = 'Needs Info',
                Required_Information__c = '<p>This is test required information with <strong>HTML formatting</strong>.</p>'
            );
            insert testSubmission;

            // When
            Test.startTest();
            String result = RI_SubmitToUnderwriterController.getRequiredInformation(testSubmission.Id);
            Test.stopTest();

            // Then
            System.assertEquals(testSubmission.Required_Information__c, result, 
                'Should return the correct required information');
        }
    }

    /**
     * @description Test retrieval when Required_Information__c is null
     */
    @IsTest
    static void testGetRequiredInformation_NullValue() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Create test underwriting submission with null required info
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Underwriting_Submission__c testSubmission = new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Account__c = testAccount.Id,
                Status__c = 'Needs Info',
                Required_Information__c = null
            );
            insert testSubmission;

            // When
            Test.startTest();
            String result = RI_SubmitToUnderwriterController.getRequiredInformation(testSubmission.Id);
            Test.stopTest();

            // Then
            System.assertEquals(null, result, 
                'Should return null when Required_Information__c is null');
        }
    }

    /**
     * @description Test retrieval when Required_Information__c is empty string
     */
    @IsTest
    static void testGetRequiredInformation_EmptyString() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Create test underwriting submission with empty required info
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Underwriting_Submission__c testSubmission = new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Account__c = testAccount.Id,
                Status__c = 'Needs Info',
                Required_Information__c = ''
            );
            insert testSubmission;

            // When
            Test.startTest();
            String result = RI_SubmitToUnderwriterController.getRequiredInformation(testSubmission.Id);
            Test.stopTest();

            // Then
            System.assertEquals('', result, 
                'Should return empty string when Required_Information__c is empty');
        }
    }

    /**
     * @description Test error handling when record ID is null
     */
    @IsTest
    static void testGetRequiredInformation_NullRecordId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.getRequiredInformation(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals('Record ID is required.', e.getMessage(), 
                    'Should throw correct error message for null record ID');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test error handling when record ID is invalid
     */
    @IsTest
    static void testGetRequiredInformation_InvalidRecordId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            String invalidId = RI_TestUtility.getFakeId(Underwriting_Submission__c.SObjectType);

            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.getRequiredInformation(invalidId);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assert(e.getMessage().contains('Record not found'), 
                    'Should throw error message containing "Record not found"');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test bulk retrieval of required information
     */
    @IsTest
    static void testGetRequiredInformation_Bulk() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Create multiple test submissions
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            List<Underwriting_Submission__c> submissions = new List<Underwriting_Submission__c>();
            
            for (Integer i = 0; i < 3; i++) {
                submissions.add(new Underwriting_Submission__c(
                    Policy__c = policy.Id,
                    Account__c = testAccount.Id,
                    Status__c = 'Needs Info',
                    Required_Information__c = 'Test required info ' + i
                ));
            }
            insert submissions;

            // When
            Test.startTest();
            for (Underwriting_Submission__c submission : submissions) {
                String result = RI_SubmitToUnderwriterController.getRequiredInformation(submission.Id);
                System.assertNotEquals(null, result, 
                    'Should return a result for each submission');
            }
            Test.stopTest();
        }
    }

    // ============================================================================
    // Tests for checkSubmissionStatus method
    // ============================================================================

    /**
     * @description Test successful check of submission status when no submission exists
     */
    @IsTest
    static void testCheckSubmissionStatus_NoSubmission() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

            // When
            Test.startTest();
            Map<String, Object> result = RI_SubmitToUnderwriterController.checkSubmissionStatus(policy.Id);
            Test.stopTest();

            // Then
            System.assertEquals('Pre-Qualification', result.get('policyStatus'), 
                'Should return correct policy status');
            System.assertEquals(false, result.get('hasSubmission'), 
                'Should indicate no submission exists');
            System.assertEquals(null, result.get('submissionId'), 
                'Should not have submission ID');
        }
    }

    /**
     * @description Test successful check of submission status when submission exists
     */
    @IsTest
    static void testCheckSubmissionStatus_WithSubmission() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Underwriting_Submission__c submission = new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Account__c = testAccount.Id,
                Status__c = 'Needs Info'
            );
            insert submission;

            // When
            Test.startTest();
            Map<String, Object> result = RI_SubmitToUnderwriterController.checkSubmissionStatus(policy.Id);
            Test.stopTest();

            // Then
            System.assertEquals('Pre-Qualification', result.get('policyStatus'), 
                'Should return correct policy status');
            System.assertEquals(true, result.get('hasSubmission'), 
                'Should indicate submission exists');
            System.assertEquals(submission.Id, result.get('submissionId'), 
                'Should return correct submission ID');
            System.assertEquals('Needs Info', result.get('submissionStatus'), 
                'Should return correct submission status');
        }
    }

    /**
     * @description Test check submission status with completed policy
     */
    @IsTest
    static void testCheckSubmissionStatus_CompletedPolicy() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            policy.VRNA__Status__c = 'Completed';
            update policy;

            Underwriting_Submission__c submission = new Underwriting_Submission__c(
                Policy__c = policy.Id,
                Account__c = testAccount.Id,
                Status__c = 'Closed'
            );
            insert submission;

            // When
            Test.startTest();
            Map<String, Object> result = RI_SubmitToUnderwriterController.checkSubmissionStatus(policy.Id);
            Test.stopTest();

            // Then
            System.assertEquals('Completed', result.get('policyStatus'), 
                'Should return completed policy status');
            System.assertEquals(true, result.get('hasSubmission'), 
                'Should indicate submission exists');
        }
    }

    /**
     * @description Test error handling when policy ID is null
     */
    @IsTest
    static void testCheckSubmissionStatus_NullPolicyId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.checkSubmissionStatus(null);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals('Policy ID is required.', e.getMessage(), 
                    'Should throw correct error message for null policy ID');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test error handling when policy ID is invalid
     */
    @IsTest
    static void testCheckSubmissionStatus_InvalidPolicyId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            String invalidId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.checkSubmissionStatus(invalidId);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assert(e.getMessage().contains('Policy not found'), 
                    'Should throw error message containing "Policy not found"');
            }
            Test.stopTest();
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
            Underwriting_Submission__c submission = [SELECT Id, Status__c, Required_Information__c FROM Underwriting_Submission__c LIMIT 1];
            
            String testResponse = 'Here is the additional documentation as requested.';
            
            // When
            Test.startTest();
            RI_SubmitToUnderwriterController.submitRequiredInformation(
                policy.Id, 
                submission.Id, 
                testResponse
            );
            Test.stopTest();
            
            // Then
            VRNA__Policy__c updatedPolicy = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
            Underwriting_Submission__c updatedSubmission = [SELECT Id, Status__c, Required_Information__c FROM Underwriting_Submission__c WHERE Id = :submission.Id];
            
            System.assertEquals('Submission to Underwriters', updatedPolicy.VRNA__Status__c, 'Policy status should be updated to Submission to Underwriters');
            System.assertEquals('Resubmitted', updatedSubmission.Status__c, 'Submission status should be updated to Resubmitted');
            System.assert(updatedSubmission.Required_Information__c.contains(testResponse), 'Response should be appended to required information');
        }
    }

    /**
     * @description Test submitRequiredInformation with null policy ID
     */
    @IsTest
    static void testSubmitRequiredInformationNullPolicyId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        
        System.runAs(user1) {
            // Given
            Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];
            
            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.submitRequiredInformation(null, submission.Id, 'Test response');
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals('Policy ID is required.', e.getMessage(), 'Should throw correct error message');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test submitRequiredInformation with null submission ID
     */
    @IsTest
    static void testSubmitRequiredInformationNullSubmissionId() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            
            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.submitRequiredInformation(policy.Id, null, 'Test response');
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals('Submission ID is required.', e.getMessage(), 'Should throw correct error message');
            }
            Test.stopTest();
        }
    }

    /**
     * @description Test submitRequiredInformation with null response
     */
    @IsTest
    static void testSubmitRequiredInformationNullResponse() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        
        System.runAs(user1) {
            // Given
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Underwriting_Submission__c submission = [SELECT Id FROM Underwriting_Submission__c LIMIT 1];
            
            // When & Then
            Test.startTest();
            try {
                RI_SubmitToUnderwriterController.submitRequiredInformation(policy.Id, submission.Id, null);
                System.assert(false, 'Should have thrown an exception');
            } catch (RI_SubmitToUnderwriterController.RI_SubmitToUnderwriterException e) {
                System.assertEquals('Response is required.', e.getMessage(), 'Should throw correct error message');
            }
            Test.stopTest();
        }
    }

}
