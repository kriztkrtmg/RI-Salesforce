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

    @IsTest
    static void testUpdateAccountWithValidData() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{
                'numberOfEmployees' => 25,
                'annualRevenue' => 500000,
                'estimatedPayroll' => 250000,
                'yearsOfExperience' => '1',
                'numberOfLocations' => 1,
                'dba' => 'Test Business',
                'dateBusinessStarted' => '2020-01-01',
                'federalTaxID' => '98-7654321'
            };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT
                    Id,
                    VRNA__Number_of_Employees__c,
                    AnnualRevenue,
                    VRNA__Estimated_Payroll__c,
                    Experience__c,
                    VRNA__D_B_A__c,
                    VRNA__Federal_TaxID__c,
                    VRNA__NumberofLocations__c,
                    VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];

            System.assertEquals(
                25,
                updatedAccount.VRNA__Number_of_Employees__c,
                'Number of employees should be updated'
            );
            System.assertEquals(500000, updatedAccount.AnnualRevenue, 'Annual revenue should be updated');
            System.assertEquals(
                250000,
                updatedAccount.VRNA__Estimated_Payroll__c,
                'Estimated payroll should be updated'
            );
            System.assertEquals('1', updatedAccount.Experience__c, 'Experience should be updated');
            System.assertEquals(1, updatedAccount.VRNA__NumberofLocations__c, 'Number of locations should be updated');
            System.assertEquals('Test Business', updatedAccount.VRNA__D_B_A__c, 'DBA should be updated');
            System.assertEquals(
                '98-7654321',
                updatedAccount.VRNA__Federal_TaxID__c,
                'Federal Tax ID should be updated'
            );
            System.assertEquals(
                Date.valueOf('2020-01-01'),
                updatedAccount.VRNA__Date_Business_Started__c,
                'Date business started should be updated'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithNullValues() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{
                'numberOfEmployees' => null,
                'annualRevenue' => null,
                'estimatedPayroll' => null,
                'yearsOfExperience' => null,
                'numberOfLocations' => null,
                'dba' => null,
                'dateBusinessStarted' => null,
                'federalTaxID' => null
            };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT
                    Id,
                    VRNA__Number_of_Employees__c,
                    AnnualRevenue,
                    VRNA__Estimated_Payroll__c,
                    Experience__c,
                    VRNA__D_B_A__c,
                    VRNA__Federal_TaxID__c,
                    VRNA__NumberofLocations__c,
                    VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];

            System.assertEquals(
                null,
                updatedAccount.VRNA__Number_of_Employees__c,
                'Number of employees should be null'
            );
            System.assertEquals(null, updatedAccount.AnnualRevenue, 'Annual revenue should be null');
            System.assertEquals(null, updatedAccount.VRNA__Estimated_Payroll__c, 'Estimated payroll should be null');
            System.assertEquals(null, updatedAccount.Experience__c, 'Experience should be null');
            System.assertEquals(null, updatedAccount.VRNA__NumberofLocations__c, 'Number of locations should be null');
            System.assertEquals(null, updatedAccount.VRNA__D_B_A__c, 'DBA should be null');
            System.assertEquals(null, updatedAccount.VRNA__Federal_TaxID__c, 'Federal Tax ID should be null');
            System.assertEquals(
                null,
                updatedAccount.VRNA__Date_Business_Started__c,
                'Business start date should be null'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithStringDate() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{ 'dateBusinessStarted' => '2020-01-15' };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT Id, VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];
            System.assertEquals(
                Date.valueOf('2020-01-15'),
                updatedAccount.VRNA__Date_Business_Started__c,
                'Date should be parsed correctly from string'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithInvalidDateString() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{ 'dateBusinessStarted' => 'invalid-date' };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT Id, VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];
            System.assertEquals(
                null,
                updatedAccount.VRNA__Date_Business_Started__c,
                'Invalid date should result in null'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithEmptyDateString() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{ 'dateBusinessStarted' => '' };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT Id, VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];
            System.assertEquals(
                null,
                updatedAccount.VRNA__Date_Business_Started__c,
                'Empty date string should result in null'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithWhitespaceDateString() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{ 'dateBusinessStarted' => '   ' };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT Id, VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];
            System.assertEquals(
                null,
                updatedAccount.VRNA__Date_Business_Started__c,
                'Whitespace-only date string should result in null'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithDateObject() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Date testDate = Date.valueOf('2018-06-15');
            Map<String, Object> data = new Map<String, Object>{ 'dateBusinessStarted' => testDate };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT Id, VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];
            System.assertEquals(
                testDate,
                updatedAccount.VRNA__Date_Business_Started__c,
                'Date object should be preserved correctly'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithVariousDateFormats() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];

            // Test various valid date string formats
            List<String> validDateStrings = new List<String>{ '2020-01-01', '2015-12-31', '2023-06-15', '1999-03-20' };

            Test.startTest();
            for (String dateStr : validDateStrings) {
                // When
                Map<String, Object> data = new Map<String, Object>{ 'dateBusinessStarted' => dateStr };
                RI_SubmissionService.updateAccount(data, testAccount.Id);
            }
            Test.stopTest();

            // Then - query once after all updates
            Account updatedAccount = [
                SELECT Id, VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];

            // Verify the last update was applied (should be '1999-03-20')
            System.assertEquals(
                Date.valueOf('1999-03-20'),
                updatedAccount.VRNA__Date_Business_Started__c,
                'Last date string should be parsed correctly'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithInvalidDateFormats() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];

            // Test various invalid date string formats
            List<String> invalidDateStrings = new List<String>{
                'not-a-date',
                '2020/01/01',
                '01-01-2020',
                '2020-13-01', // Invalid month
                '2020-01-32', // Invalid day
                '2020-02-30', // Invalid day for February
                'abc-def-ghi',
                '2020-00-01', // Invalid month
                '2020-01-00' // Invalid day
            };

            Test.startTest();
            for (String dateStr : invalidDateStrings) {
                // When
                Map<String, Object> data = new Map<String, Object>{ 'dateBusinessStarted' => dateStr };
                RI_SubmissionService.updateAccount(data, testAccount.Id);
            }
            Test.stopTest();

            // Then - query once after all updates
            Account updatedAccount = [
                SELECT Id, VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];

            // Verify that invalid dates result in null
            System.assertEquals(
                null,
                updatedAccount.VRNA__Date_Business_Started__c,
                'Invalid date strings should result in null'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithNullDateAndOtherFields() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{
                'numberOfEmployees' => 25,
                'annualRevenue' => 500000,
                'estimatedPayroll' => 250000,
                'yearsOfExperience' => '1',
                'numberOfLocations' => 1,
                'dba' => 'Test Business',
                'dateBusinessStarted' => null, // Explicitly null
                'federalTaxID' => '98-7654321'
            };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT
                    Id,
                    VRNA__Number_of_Employees__c,
                    AnnualRevenue,
                    VRNA__Estimated_Payroll__c,
                    Experience__c,
                    VRNA__D_B_A__c,
                    VRNA__Federal_TaxID__c,
                    VRNA__NumberofLocations__c,
                    VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];

            System.assertEquals(
                25,
                updatedAccount.VRNA__Number_of_Employees__c,
                'Number of employees should be updated'
            );
            System.assertEquals(500000, updatedAccount.AnnualRevenue, 'Annual revenue should be updated');
            System.assertEquals(
                250000,
                updatedAccount.VRNA__Estimated_Payroll__c,
                'Estimated payroll should be updated'
            );
            System.assertEquals('1', updatedAccount.Experience__c, 'Experience should be updated');
            System.assertEquals(1, updatedAccount.VRNA__NumberofLocations__c, 'Number of locations should be updated');
            System.assertEquals('Test Business', updatedAccount.VRNA__D_B_A__c, 'DBA should be updated');
            System.assertEquals(
                '98-7654321',
                updatedAccount.VRNA__Federal_TaxID__c,
                'Federal Tax ID should be updated'
            );
            System.assertEquals(null, updatedAccount.VRNA__Date_Business_Started__c, 'Date should remain null');
        }
    }

    @IsTest
    static void testUpdateAccountWithMixedDataTypes() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{
                'numberOfEmployees' => '30', // String value for numeric field
                'annualRevenue' => 750000,
                'estimatedPayroll' => '300000', // String value for numeric field
                'yearsOfExperience' => '1', // Use valid picklist value
                'numberOfLocations' => '2', // String value for numeric field
                'dba' => 'Mixed Data Test',
                'dateBusinessStarted' => '2019-08-15', // String date
                'federalTaxID' => '55-1234567'
            };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT
                    Id,
                    VRNA__Number_of_Employees__c,
                    AnnualRevenue,
                    VRNA__Estimated_Payroll__c,
                    Experience__c,
                    VRNA__D_B_A__c,
                    VRNA__Federal_TaxID__c,
                    VRNA__NumberofLocations__c,
                    VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];

            System.assertEquals(
                30,
                updatedAccount.VRNA__Number_of_Employees__c,
                'Number of employees should be updated from string'
            );
            System.assertEquals(750000, updatedAccount.AnnualRevenue, 'Annual revenue should be updated');
            System.assertEquals(
                300000,
                updatedAccount.VRNA__Estimated_Payroll__c,
                'Estimated payroll should be updated from string'
            );
            System.assertEquals('1', updatedAccount.Experience__c, 'Experience should be updated');
            System.assertEquals(
                2,
                updatedAccount.VRNA__NumberofLocations__c,
                'Number of locations should be updated from string'
            );
            System.assertEquals('Mixed Data Test', updatedAccount.VRNA__D_B_A__c, 'DBA should be updated');
            System.assertEquals(
                '55-1234567',
                updatedAccount.VRNA__Federal_TaxID__c,
                'Federal Tax ID should be updated'
            );
            System.assertEquals(
                Date.valueOf('2019-08-15'),
                updatedAccount.VRNA__Date_Business_Started__c,
                'Date should be parsed correctly from string'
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
                'submissionReason' => 'A'.repeat(250), // Use field limit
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
                SELECT Id, Reason_for_Submitting_to_Underwriter__c, Coverage_and_Limits_Details__c
                FROM Underwriting_Submission__c
                WHERE Policy__c = :policy.Id
                ORDER BY CreatedDate DESC
            ];
            System.assertEquals(true, submissions.size() >= 1, 'Should create submission with large values');
            System.assertEquals(
                'A'.repeat(250),
                submissions[0].Reason_for_Submitting_to_Underwriter__c,
                'Large submission reason should be saved'
            );
            System.assertEquals(
                'B'.repeat(250),
                submissions[0].Coverage_and_Limits_Details__c,
                'Large coverage limits should be saved'
            );
        }
    }

    @IsTest
    static void testUpdateAccountWithInvalidStringValues() {
        User user1 = [SELECT Id FROM User WHERE Username = 'test.user.one@yopmail.com' LIMIT 1];
        System.runAs(user1) {
            // Given
            Account testAccount = [SELECT Id FROM Account LIMIT 1];
            Map<String, Object> data = new Map<String, Object>{
                'numberOfEmployees' => 'not-a-number',
                'annualRevenue' => 'invalid-revenue',
                'estimatedPayroll' => 'bad-payroll',
                'yearsOfExperience' => '1', // Use valid picklist value
                'numberOfLocations' => 'many-locations',
                'dba' => 'Test Business',
                'dateBusinessStarted' => '2020-01-15',
                'federalTaxID' => '12-3456789'
            };

            // When
            Test.startTest();
            RI_SubmissionService.updateAccount(data, testAccount.Id);
            Test.stopTest();

            // Then
            Account updatedAccount = [
                SELECT
                    Id,
                    VRNA__Number_of_Employees__c,
                    AnnualRevenue,
                    VRNA__Estimated_Payroll__c,
                    Experience__c,
                    VRNA__D_B_A__c,
                    VRNA__Federal_TaxID__c,
                    VRNA__NumberofLocations__c,
                    VRNA__Date_Business_Started__c
                FROM Account
                WHERE Id = :testAccount.Id
            ];

            System.assertEquals(
                null,
                updatedAccount.VRNA__Number_of_Employees__c,
                'Invalid string should result in null for number of employees'
            );
            System.assertEquals(
                null,
                updatedAccount.AnnualRevenue,
                'Invalid string should result in null for annual revenue'
            );
            System.assertEquals(
                null,
                updatedAccount.VRNA__Estimated_Payroll__c,
                'Invalid string should result in null for estimated payroll'
            );
            System.assertEquals(
                '1',
                updatedAccount.Experience__c,
                'Valid picklist value should be preserved for experience'
            );
            System.assertEquals(
                null,
                updatedAccount.VRNA__NumberofLocations__c,
                'Invalid string should result in null for number of locations'
            );
            System.assertEquals(
                'Test Business',
                updatedAccount.VRNA__D_B_A__c,
                'Valid string should be preserved for DBA'
            );
            System.assertEquals(
                '12-3456789',
                updatedAccount.VRNA__Federal_TaxID__c,
                'Valid string should be preserved for federal tax ID'
            );
            System.assertEquals(
                Date.valueOf('2020-01-15'),
                updatedAccount.VRNA__Date_Business_Started__c,
                'Valid date string should be parsed correctly'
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
