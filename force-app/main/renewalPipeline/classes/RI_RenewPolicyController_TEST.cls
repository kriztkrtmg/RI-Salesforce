@IsTest
private class RI_RenewPolicyController_TEST {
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
        }

        System.runAs(testUser) {
            // Create accounts
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAccount;

            Account billingCompanyAccount = RI_TestUtility.createCarrierAccount('Test Billing Company');
            insert billingCompanyAccount;

            Account testAccount = RI_TestUtility.createAccount('Test Account for Renewal');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            insert testAccount;

            // Create policy
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Prospective_PL_LOB')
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
            testPolicy.VRNA__Policy_Number__c = 'POL_TEST_12345';
            testPolicy.VRNA__Billing_Company__c = billingCompanyAccount.Id;
            testPolicy.VRNA__Billing_Type__c = 'Agency';
            testPolicy.Payment_Type__c = 'ACH / EFT';
            testPolicy.VRNA__Address_1__c = '655 Unisia Drive';
            testPolicy.VRNA__City__c = 'Monroe';
            testPolicy.VRNA__Postal_Code__c = '30655';
            testPolicy.VRNA__State_txt__c = 'GA';
            testPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            testPolicy.Risk_Address__Street__s = '655 Unisia Drive';
            testPolicy.Risk_Address__City__s = 'Monroe';
            testPolicy.Risk_Address__PostalCode__s = '30655';
            testPolicy.Risk_Address__StateCode__s = 'GA';
            testPolicy.VRNA__Initial_Premium_Amount__c = 600;
            testPolicy.VRNA__Issuing_Carrier__c = billingCompanyAccount.Id;
            update testPolicy;

            cloneRemarketPolicyFuture(testPolicy.Id);
        }
    }

    @Future
    private static void cloneRemarketPolicyFuture(Id policyId) {
        try {
            VRNA.customClone.cloneRemarketPolicy(policyId);
        } catch (Exception e) {
            Logger.error('Error cloning remarket policy: ' + e.getMessage());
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
            WHERE VRNA__Policy_Number__c = 'POL_TEST_12345'
            LIMIT 1
        ];
        System.assertNotEquals(null, policy, 'Policy should be found.');

        System.runAs(u) {
            Test.startTest();
            VRNA__Policy__c result = RI_RenewPolicyController.getPolicyDetails(policy.Id);
            Test.stopTest();

            // Verify the result
            System.assertNotEquals(null, result, 'Policy details should not be null');
            System.assertEquals(policy.Id, result.Id, 'Policy ID should match');
            System.assertEquals('New', result.VRNA__Status__c, 'Policy should be New');
            System.assertEquals('POL_TEST_12345', result.VRNA__Policy_Number__c, 'Policy number should match');
            System.assertEquals(600, result.VRNA__Initial_Premium_Amount__c, 'Initial premium should match');
        }
    }

    /**
     * @description Tests a failure case for policy update to Written (Sold) status
     * Verifies that updatePolicyToWrittenSold throws an exception for invalid policy ID
     */
    @IsTest
    static void testUpdateRenewalPolicyToWrittenSoldFailure() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        Id policyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

        // Prepare policy data for update
        Map<String, Object> policyData = new Map<String, Object>{
            'status' => 'Written (Sold)',
            'policyNumber' => 'POL-RENEWED-002',
            'effectiveDate' => '2025-07-01',
            'expirationDate' => '2026-06-30',
            'initialPremium' => 1200,
            'initialAmountCollected' => 600,
            'billingType' => 'Agency Bill',
            'paymentType' => 'ACH / EFT',
            'payMode' => 'Manual',
            'issuingCarrier' => null,
            'billingCompany' => null,
            'policyTerm' => '12',
            'billingFrequency' => 'Annual',
            'offeredAutoPayDeclined' => 'No'
        };

        System.runAs(u) {
            Test.startTest();
            try {
                String result = RI_RenewPolicyController.updatePolicyToWrittenSold(policyId, policyData);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for invalid policy ID');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Error updating policy:'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests successful policy update to Written (Sold) status
     * Verifies that updatePolicyToWrittenSold updates the policy correctly
     */
    @IsTest
    static void testUpdateRenewalPolicyToWrittenSoldSuccess() {
        // Fetch user and policy created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'POL_TEST_12345'
            LIMIT 1
        ];

        System.assertNotEquals(null, policy, 'Policy should be found.');

        // Get carrier and billing company accounts
        Account carrierAccount = [SELECT Id FROM Account WHERE Name = 'Test Carrier' LIMIT 1];
        Account billingCompanyAccount = [SELECT Id FROM Account WHERE Name = 'Test Billing Company' LIMIT 1];

        // Prepare policy data for update
        Map<String, Object> policyData = new Map<String, Object>{
            'status' => 'Written (Sold)',
            'policyNumber' => 'POL-RENEWED-001',
            'effectiveDate' => '2025-09-25',
            'expirationDate' => '2025-12-25',
            'initialPremium' => 1200,
            'initialAmountCollected' => 600,
            'billingType' => 'Agency Bill',
            'paymentType' => 'ACH / EFT',
            'payMode' => 'Manual',
            'issuingCarrier' => carrierAccount.Id,
            'billingCompany' => billingCompanyAccount.Id,
            'policyTerm' => '3',
            'billingFrequency' => '3 Pay',
            'riskAddressStreet' => '655 Unisia Drive',
            'riskAddressCity' => 'Monroe',
            'riskAddressPostalCode' => '30655',
            'riskAddressStateCode' => 'GA',
            'offeredAutoPayDeclined' => 'No'
        };

        System.runAs(u) {
            Test.startTest();
            VRNA__Policy__c renewalPolicy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Prior_Expired_Policy__c = :policy.Id
                LIMIT 1
            ];

            String result = RI_RenewPolicyController.updatePolicyToWrittenSold(renewalPolicy.Id, policyData);
            Test.stopTest();

            // Verify the result message
            System.assertEquals(
                'Policy successfully renewed to Written (Sold)',
                result,
                'Success message should match'
            );

            // Verify the policy was updated correctly
            VRNA__Policy__c renewalPolicyUpdated = [
                SELECT
                    Id,
                    RecordType.Name,
                    VRNA__Status__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    Policy_Term__c,
                    VRNA__Billing_Frequency__c,
                    VRNA__Agency_Code__c,
                    VRNA__Policy_Number__c,
                    VRNA__Billing_Company__c,
                    VRNA__Billing_Type__c,
                    Payment_Type__c,
                    Pay_Mode__c,
                    VRNA__Issuing_Carrier__c,
                    VRNA__Initial_Premium_Amount__c,
                    Initial_Amount_Collected__c,
                    Offered_Auto_Pay_Declined_by_insured__c
                FROM VRNA__Policy__c
                WHERE Id = :renewalPolicy.Id
                LIMIT 1
            ];

            System.assertEquals('Written PL', renewalPolicyUpdated.RecordType.Name, 'Record type should be Written');
            System.assertEquals('Renewal', renewalPolicyUpdated.VRNA__Status__c, 'Status should be Renewal');
            System.assertEquals(
                'POL-RENEWED-001',
                renewalPolicyUpdated.VRNA__Policy_Number__c,
                'Policy number should be updated'
            );
            System.assertEquals(
                1200,
                renewalPolicyUpdated.VRNA__Initial_Premium_Amount__c,
                'Initial premium should be updated'
            );
            System.assertEquals(
                '3 Pay',
                renewalPolicyUpdated.VRNA__Billing_Frequency__c,
                'Billing frequency should be updated'
            );
            System.assertEquals('3', renewalPolicyUpdated.Policy_Term__c, 'Policy term should be updated');
            System.assertEquals(
                carrierAccount.Id,
                renewalPolicyUpdated.VRNA__Issuing_Carrier__c,
                'Issuing carrier should be updated'
            );
            System.assertEquals(
                billingCompanyAccount.Id,
                renewalPolicyUpdated.VRNA__Billing_Company__c,
                'Billing company should be updated'
            );
            System.assertEquals(
                'Agency Bill',
                renewalPolicyUpdated.VRNA__Billing_Type__c,
                'Billing type should be updated'
            );
            System.assertEquals('ACH / EFT', renewalPolicyUpdated.Payment_Type__c, 'Payment type should be updated');
            System.assertEquals('Manual', renewalPolicyUpdated.Pay_Mode__c, 'Pay mode should be updated');
            System.assertEquals(
                'No',
                renewalPolicyUpdated.Offered_Auto_Pay_Declined_by_insured__c,
                'Offered auto pay declined should be updated'
            );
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
                VRNA__Policy__c result = RI_RenewPolicyController.getPolicyDetails(invalidPolicyId);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for invalid policy ID');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Error retrieving policy details.'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    /**
     * @description Tests error handling when policy ID is null
     * Verifies that appropriate error is thrown for null policy ID
     */
    @IsTest
    static void testGetPolicyDetailsNullPolicyId() {
        // Fetch user created in @TestSetup
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            Test.startTest();
            try {
                VRNA__Policy__c result = RI_RenewPolicyController.getPolicyDetails(null);
                if (result != null) {
                    System.assert(false, 'Should have thrown an exception for null policy ID');
                }
            } catch (AuraHandledException e) {
                System.assertEquals(
                    true,
                    e.getMessage().contains('Error retrieving policy details.'),
                    'Exception message mismatch: ' + e.getMessage()
                );
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testBuildUpdatedPolicyShouldMapAllValidFields() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            Id fakePolicyId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
            Map<String, Object> inputData = new Map<String, Object>{
                'status' => 'Written (Sold)',
                'effectiveDate' => Date.newInstance(2025, 1, 1),
                'expirationDate' => '2026-01-01',
                'policyNumber' => 'POL123',
                'billingType' => 'Agency Bill',
                'paymentType' => 'ACH / EFT',
                'initialPremium' => 1234.56,
                'initialAmountCollected' => '500.00',
                'payMode' => 'Manual',
                'issuingCarrier' => '001ABC000001Carrier',
                'billingCompany' => '001ABC000002Billing',
                'policyTerm' => '12',
                'billingFrequency' => 'Annual',
                'offeredAutoPayDeclined' => 'Yes'
            };

            Test.startTest();
            VRNA__Policy__c result = RI_RenewPolicyController.buildUpdatedPolicy(fakePolicyId, inputData);
            Test.stopTest();

            System.assertEquals('Written (Sold)', result.VRNA__Status__c, 'Status should be updated to Written (Sold)');
            System.assertEquals(
                Date.newInstance(2025, 1, 1),
                result.VRNA__Effective_Date__c,
                'Effective date should be updated'
            );
            System.assertEquals(
                Date.newInstance(2026, 1, 1),
                result.VRNA__Expiration_Date__c,
                'Expiration date should be updated'
            );
            System.assertEquals('POL123', result.VRNA__Policy_Number__c, 'Policy number should be updated');
            System.assertEquals(1234.56, result.VRNA__Initial_Premium_Amount__c, 'Initial premium should be updated');
        }
    }

    @IsTest
    static void testMapFieldIfPresentShouldIgnoreNullsAndUnknowns() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            Map<String, Object> inputData = new Map<String, Object>{ 'status' => null, 'unknownKey' => 'Invalid' };

            VRNA__Policy__c policy = new VRNA__Policy__c(VRNA__Status__c = 'Written (Sold)');

            Test.startTest();
            RI_RenewPolicyController.mapFields(policy, inputData);
            Test.stopTest();

            System.assertEquals('Written (Sold)', policy.VRNA__Status__c, 'Status should be Written (Sold)');
        }
    }

    @IsTest
    static void testMapStringFieldShouldSetStringValue() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            SObject sObj = new VRNA__Policy__c();
            RI_RenewPolicyController.mapStringField(sObj, 'Pay_Mode__c', 'Auto');
            System.assertEquals('Auto', sObj.get('Pay_Mode__c'), 'Pay mode should be set to Auto');
        }
    }

    @IsTest
    static void testMapDecimalFieldSupportsVariousTypes() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            SObject sObj = new VRNA__Policy__c();

            Object intValue = 123;
            Object decimalValue = 456.78;
            Object stringValue = '789.01';

            RI_RenewPolicyController.mapDecimalField(sObj, 'VRNA__Initial_Premium_Amount__c', intValue);
            System.assertEquals(
                123,
                sObj.get('VRNA__Initial_Premium_Amount__c'),
                'Initial premium should be set to 123'
            );

            RI_RenewPolicyController.mapDecimalField(sObj, 'VRNA__Initial_Premium_Amount__c', decimalValue);
            System.assertEquals(
                456.78,
                sObj.get('VRNA__Initial_Premium_Amount__c'),
                'Initial premium should be set to 456.78'
            );

            RI_RenewPolicyController.mapDecimalField(sObj, 'VRNA__Initial_Premium_Amount__c', stringValue);
            System.assertEquals(
                789.01,
                sObj.get('VRNA__Initial_Premium_Amount__c'),
                'Initial premium should be set to 789.01'
            );
        }
    }

    @IsTest
    static void testMapDateFieldAcceptsDateAndString() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            SObject sObj = new VRNA__Policy__c();

            RI_RenewPolicyController.mapDateField(sObj, 'VRNA__Effective_Date__c', Date.newInstance(2025, 6, 26));
            System.assertEquals(
                Date.newInstance(2025, 6, 26),
                sObj.get('VRNA__Effective_Date__c'),
                'Effective date should be set to 2025-06-26'
            );

            RI_RenewPolicyController.mapDateField(sObj, 'VRNA__Effective_Date__c', '2025-07-01');
            System.assertEquals(
                Date.newInstance(2025, 7, 1),
                sObj.get('VRNA__Effective_Date__c'),
                'Effective date should be set to 2025-07-01'
            );
        }
    }

    @IsTest
    static void testBuildUpdatedPolicyWithEmptyInputShouldOnlySetId() {
        User u = [SELECT Id FROM User WHERE FirstName = 'Test' AND LastName = 'User' LIMIT 1];

        System.runAs(u) {
            Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
            Map<String, Object> inputData = new Map<String, Object>();
            VRNA__Policy__c policy = RI_RenewPolicyController.buildUpdatedPolicy(fakeId, inputData);
            System.assertEquals(fakeId, policy.Id, 'Policy ID should be set to fake ID');
        }
    }
}
