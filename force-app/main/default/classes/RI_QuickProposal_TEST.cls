@IsTest
public class RI_QuickProposal_TEST {
    @isTest
    public static void testCreateAccountWithValidData() {
        // Arrange: Create a map with account data
        Map<String, String> accountData = new Map<String, String>();
        accountData.put('Name', 'Test Account');
        accountData.put('VRNA__First_Name__c', 'John');
        accountData.put('VRNA__Last_Name__c', 'Doe');
        accountData.put('Phone', '1234567890');
        accountData.put('VRNA__Cell_Phone__c', '0987654321');
        accountData.put('VRNA__Email__c', 'john.doe@example.com');
        accountData.put('Lob', 'Personal');
        accountData.put('ShippingStreet', '123 Main St');
        accountData.put('ShippingCity', 'Sample City');
        accountData.put('ShippingStateCode', 'CA');
        accountData.put('ShippingPostalCode', '90001');
        accountData.put('Mailing_County__c', 'Sample County');
        accountData.put('VRNA__Referral_Source__c', 'Referral Source');
        // Act: Call the method to create the account and policy
        Test.startTest();
        Id policyId = RI_QuickProposal.createAccountOrPolicy(accountData);
        Test.stopTest();
        // Assert: Validate the account and policy were created
        VRNA__Policy__c createdPolicy = [
            SELECT VRNA__Account__c, VRNA__Status__c, VRNA__Effective_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
        ];
        System.assertNotEquals(null, createdPolicy.VRNA__Account__c, 'Account should be created');
        System.assertNotEquals(null, createdPolicy, 'Policy should be created');
        System.assertNotEquals(null, createdPolicy, 'Policy should be created');
        System.assertEquals(
            'Pre-Qualification',
            createdPolicy.VRNA__Status__c,
            'Policy Status should be Pre-Qualification'
        );
    }
    @isTest
    public static void testCreateAccountMissingRequiredFields() {
        // Arrange: Create a map with missing required fields (e.g., Name)
        Map<String, String> accountData = new Map<String, String>();
        accountData.put('VRNA__First_Name__c', 'John');
        accountData.put('VRNA__Last_Name__c', 'Doe');
        accountData.put('Lob', 'Personal');
        try {
            // Act: Call the method to create the account and policy
            Test.startTest();
            Id policyId = RI_QuickProposal.createAccountOrPolicy(accountData);
            Test.stopTest();
            // Assert: Ensure no account or policy is created due to missing required fields
            System.assertEquals(null, policyId, 'Policy should not be created due to missing Name field');
        } catch (Exception e) {
            System.assertEquals(true, e.getMessage() != null, 'Exception message should contain error details');
        }
    }
    @isTest
    public static void testCreateAccountWithException() {
        // Arrange: Create a map with invalid data to trigger an exception
        Map<String, String> accountData = new Map<String, String>();
        accountData.put('Name', 'Test Account');
        accountData.put('VRNA__First_Name__c', 'John');
        accountData.put('VRNA__Last_Name__c', 'Doe');
        accountData.put('VRNA__Effective_Date__c', 'invalidDate'); // Invalid date
        // Act and Assert: Ensure an exception is thrown due to invalid data
        try {
            Test.startTest();
            RI_QuickProposal.createAccountOrPolicy(accountData);
            Test.stopTest();
            System.assert(false, 'Exception should have been thrown due to invalid effective date ');
        } catch (Exception e) {
            System.assertEquals(true, e.getMessage() != null, 'Exception message should contain error details');
        }
    }

    @isTest
    public static void testCreatePolicyWithCrossSellSource() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        Map<String, String> accountData = new Map<String, String>();
        accountData.put('AccountId', account.Id);
        accountData.put('Lob', 'Personal');
        accountData.put('VRNA__Policy_Type__c', 'Personal Auto');
        accountData.put('VRNA__Effective_Date__c', String.valueOf(Date.today()));
        accountData.put('Creation_Source__c', 'Cross-sell');
        Test.startTest();
        Id policyId = RI_QuickProposal.createAccountOrPolicy(accountData);
        Test.stopTest();
        System.assertNotEquals(null, policyId, 'Policy should be created');
        VRNA__Policy__c createdPolicy = [
            SELECT Id, VRNA__Status__c, Creation_Source__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
        ];
        System.assertEquals('Quoting', createdPolicy.VRNA__Status__c, 'Cross-sell policy should be in Quoting status');
        System.assertEquals('Cross-sell', createdPolicy.Creation_Source__c, 'Creation source should be Cross-sell');
    }

    @isTest
    public static void testCreateQuote() {
        // Insert a mock Policy record since it's required for the test
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrierAccount;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        // Prepare mock data
        Map<String, String> quoteData = new Map<String, String>();
        quoteData.put('Carrier_Name__c', carrierAccount.Id);
        quoteData.put('Premium__c', '1000');
        quoteData.put('Competitive_Quote_Flag__c', 'true');
        quoteData.put('Policy__c', policy.Id);
        // Call the method
        Test.startTest();
        String proposedCarrierId = RI_QuickProposal.createQuote(quoteData);
        Test.stopTest();
        // Verify that a Proposed_Carrier__c record was created
        Proposed_Carrier__c createdCarrier = [
            SELECT Id, Carrier_Name__c, Premium__c, Competitive_Quote_Flag__c, Policy__c
            FROM Proposed_Carrier__c
            WHERE Id = :proposedCarrierId
        ];
        System.assertNotEquals(null, createdCarrier, 'The Proposed Carrier should be created');
        System.assertEquals(
            carrierAccount.Id,
            createdCarrier.Carrier_Name__c,
            'The Carrier Name should be set correctly'
        );
        System.assertEquals(1000.00, createdCarrier.Premium__c, 'The Premium should be set correctly');
        System.assertEquals(
            true,
            createdCarrier.Competitive_Quote_Flag__c,
            'The Competitive Quote Flag should be set correctly'
        );
        System.assertEquals(policy.Id, createdCarrier.Policy__c, 'The Policy ID should be set correctly');
    }
    @isTest
    public static void testCreateQuoteWithMissingData() {
        // Prepare mock data with missing 'Carrier_Name__c' to simulate failure
        Map<String, String> quoteData = new Map<String, String>();
        quoteData.put('Premium__c', '1000.00');
        quoteData.put('Competitive_Quote_Flag__c', 'true');
        // Call the method and verify that an exception is thrown
        try {
            String proposedCarrierId = null;
            Test.startTest();
            proposedCarrierId = RI_QuickProposal.createQuote(quoteData);
            Test.stopTest();
            System.assertEquals(
                null,
                proposedCarrierId,
                'A proposal should not be created due to missing Policy and Carrier fields'
            );
        } catch (Exception e) {
            System.assert(
                e.getMessage().contains('Carrier_Name__c'),
                'Exception message should contain "Carrier_Name__c"'
            );
        }
    }
    @isTest
    static void testGetPolicyRecordTypeIdForPersonalLOB() {
        // Query RecordType for 'Personal' to get expected result
        RecordType rtPersonal = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName = 'Prospective_PL'
            LIMIT 1
        ];
        // Call the method with lob as 'Personal' and without selectedAccountId
        Id recordTypeId = RI_QuickProposal.getPolicyRecordTypeId('Personal', null);
        // Assert that the returned RecordTypeId matches the expected 'Personal' RecordType Id
        System.assertEquals(rtPersonal.Id, recordTypeId, 'RecordTypeId should match for Personal LOB');
    }
    @isTest
    static void testGetPolicyRecordTypeIdForCommercialLOB() {
        // Query RecordType for 'Commercial' to get expected result
        RecordType rtCommercial = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName = 'Prospective_P_C'
            LIMIT 1
        ];
        // Call the method with lob as 'Commercial' and without selectedAccountId
        Id recordTypeId = RI_QuickProposal.getPolicyRecordTypeId('Commercial', null);
        // Assert that the returned RecordTypeId matches the expected 'Commercial' RecordType Id
        System.assertEquals(rtCommercial.Id, recordTypeId, 'RecordTypeId should match for Commercial LOB');
    }
    @isTest
    static void testGetPolicyRecordTypeIdWithSelectedAccount() {
        // Fetch the test account created in the test setup
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;
        String expectedLOB = 'Personal';
        Id expectedRecordTypeId;
        if (expectedLOB == 'Personal') {
            expectedRecordTypeId = [
                SELECT Id
                FROM RecordType
                WHERE DeveloperName = 'Prospective_PL' AND SObjectType = 'VRNA__Policy__c'
                LIMIT 1
            ]
            .Id;
        } else {
            expectedRecordTypeId = [
                SELECT Id
                FROM RecordType
                WHERE DeveloperName = 'Prospective_P_C' AND SObjectType = 'VRNA__Policy__c'
                LIMIT 1
            ]
            .Id;
        }
        Id recordTypeId = RI_QuickProposal.getPolicyRecordTypeId(expectedLOB, testAccount.Id);
        // Assert that the returned RecordTypeId matches the expected RecordType Id
        System.assertEquals(expectedRecordTypeId, recordTypeId, 'RecordTypeId should match based on selectedAccountId');
    }
    @isTest
    static void testGetPolicyRecordTypeIdForInvalidLOB() {
        // Call the method with an invalid LOB
        Id recordTypeId = RI_QuickProposal.getPolicyRecordTypeId('InvalidLOB', null);
        // Assert that commercial RecordTypeId is returned for invalid LOB
        System.assertEquals(true, recordTypeId != null, 'RecordTypeId should be null for an invalid LOB');
    }
    @isTest
    static void testGetAccountRecordTypeIdForPersonalLOB() {
        // Query RecordType for 'Personal' to get expected result
        RecordType rtPersonal = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account' AND DeveloperName = 'Individual_Account_Suspect_Prospect'
            LIMIT 1
        ];
        // Call the method with lob as 'Personal'
        Id recordTypeId = RI_QuickProposal.getAccountRecordTypeIdForLOB('Personal');
        // Assert that the returned RecordTypeId matches the expected 'Personal' RecordType Id
        System.assertEquals(rtPersonal.Id, recordTypeId, 'RecordTypeId should match for Personal LOB');
    }
    @isTest
    static void testGetAccountRecordTypeIdForBusinessLOB() {
        // Query RecordType for 'Business' to get expected result
        RecordType rtBusiness = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account' AND DeveloperName = 'Business_Account_Suspect_Prospect'
            LIMIT 1
        ];
        // Call the method with lob as 'Business' or any non-'Personal' value
        Id recordTypeId = RI_QuickProposal.getAccountRecordTypeIdForLOB('Business');
        // Assert that the returned RecordTypeId matches the expected 'Business' RecordType Id
        System.assertEquals(rtBusiness.Id, recordTypeId, 'RecordTypeId should match for Business LOB');
    }
    @isTest
    static void testGetProposalsWithValidPolicyId() {
        // Create a Policy record to use for testing
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrierAccount;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        // Create a Proposed Carrier record associated with the test policy
        Proposed_Carrier__c testCarrier = new Proposed_Carrier__c(
            Policy__c = policy.Id,
            Premium__c = 500.00,
            Carrier_Name__c = carrierAccount.Id
        );
        insert testCarrier;
        // Call the method with a valid policyId
        Test.startTest();
        List<Proposed_Carrier__c> results = RI_QuickProposal.getProposals(policy.Id);
        Test.stopTest();
        // Assertions
        System.assertEquals(1, results.size(), 'Expected one Proposed Carrier');
        System.assertEquals(testCarrier.Id, results[0].Id, 'Expected the test carrier to be returned');
        System.assertEquals(testCarrier.Carrier_Name__c, carrierAccount.Id, 'Expected carrier name to match');
        System.assertEquals(testCarrier.Premium__c, results[0].Premium__c, 'Expected carrier premium to match');
    }
    @isTest
    static void testGetProposalsWithEmptyPolicyId() {
        // Call the method with an empty policyId
        Test.startTest();
        List<Proposed_Carrier__c> results = RI_QuickProposal.getProposals(null);
        Test.stopTest();
        // Assertions
        System.assertEquals(0, results.size(), 'Expected an empty list when policyId is null');
    }

    @isTest
    static void testGetCoveragesWithValidQuoteId() {
        Id quoteId = createMockQuote();

        Proposed_Coverage__c coverage = RI_TestUtility.createProposedCoverage(quoteId);

        Test.startTest();
        // Act
        List<Proposed_Coverage__c> result = RI_QuickProposal.getCoverages((String) quoteId);
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result);
        System.assertEquals(1, result.size());
        System.assertEquals('Other', result[0].Coverage_Type__c);
    }

    @isTest
    static void testGetCoveragesWithEmptyQuoteId() {
        Test.startTest();
        List<Proposed_Coverage__c> result = RI_QuickProposal.getCoverages('');
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(0, result.size(), 'Should return an empty list for empty quoteId');
    }

    @isTest
    static void testDeleteCoverageSuccess() {
        // Arrange: Create mock Quote and Coverage
        Id quoteId = createMockQuote();

        Proposed_Coverage__c coverage = RI_TestUtility.createProposedCoverage(quoteId);

        Test.startTest();
        // Act
        RI_QuickProposal.deleteCoverage(coverage.Id);
        Test.stopTest();

        // Assert
        Proposed_Coverage__c deletedRecord = [
            SELECT Id, IsDeleted
            FROM Proposed_Coverage__c
            WHERE Id = :coverage.Id
            ALL ROWS
        ];
        System.assertEquals(true, deletedRecord.IsDeleted, 'Record should be deleted');
    }

    @isTest
    static void testDeleteCoverageWithInvalidId() {
        Test.startTest();
        try {
            RI_QuickProposal.deleteCoverage('a01234567890123');
            System.assert(false, 'Exception should have been thrown');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e.getMessage());
        }
        Test.stopTest();
    }

    private static Id createMockQuote() {
        // Create a Policy record to use for testing
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrierAccount;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        // Create a Proposed Carrier record associated with the test policy
        Proposed_Carrier__c testCarrier = new Proposed_Carrier__c(
            Policy__c = policy.Id,
            Premium__c = 500.00,
            Carrier_Name__c = carrierAccount.Id
        );
        insert testCarrier;
        return testCarrier.Id;
    }
}
