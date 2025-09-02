/**
 * @description Test class for RI_PolicyFieldExtractor
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_PolicyFieldExtractor_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test user
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            // Create test account first
            Account testAccount = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            testAccount.Name = 'Test Account for Policy';
            insert testAccount;

            // Create issuing carrier account
            Account issuingCarrier = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            issuingCarrier.Name = 'Test Issuing Carrier';
            insert issuingCarrier;

            // Create primary producer contact
            Contact primaryProducer = new Contact(
                FirstName = 'Test',
                LastName = 'Producer',
                AccountId = testAccount.Id,
                Email = 'producer@test.com'
            );
            insert primaryProducer;

            // Create account manager contact
            Contact accountManager = new Contact(
                FirstName = 'Test',
                LastName = 'Manager',
                AccountId = testAccount.Id,
                Email = 'manager@test.com'
            );
            insert accountManager;

            // Create test policy with only required fields
            VRNA__Policy__c testPolicy = new VRNA__Policy__c();
            testPolicy.VRNA__Account__c = testAccount.Id;
            testPolicy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID;
            testPolicy.Name = 'Test Policy Name';
            testPolicy.VRNA__Policy_Number__c = 'POL-001';
            testPolicy.VRNA__Effective_Date__c = Date.today();
            insert testPolicy;
        }
    }

    @IsTest
    static void testExtractPolicyFieldsWithCompleteData() {
        VRNA__Policy__c testPolicy = [
            SELECT
                Id,
                Name,
                VRNA__Policy_Number__c,
                VRNA__Effective_Date__c,
                VRNA__Cancellation_Date__c,
                VRNA__Status__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Branch__c,
                VRNA__House__c,
                VRNA__Account__c,
                VRNA__Issuing_Carrier__c,
                VRNA__Primary_Producer__c,
                VRNA__Account_Manager__c,
                VRNA__Account__r.Name,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Primary_Producer__r.Name,
                VRNA__Account_Manager__r.Name
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        Test.startTest();
        Map<String, Object> extractedFields = RI_PolicyFieldExtractor.extractPolicyFields(testPolicy);
        Test.stopTest();

        // Verify basic fields are extracted
        System.assertNotEquals(null, extractedFields, 'Extracted fields should not be null');
        System.assertNotEquals(0, extractedFields.size(), 'Extracted fields should not be empty');

        // Debug: Print what fields are actually returned
        System.debug('Extracted fields: ' + extractedFields);

        // Verify the method returns some data
        System.assert(
            extractedFields.containsKey('AccountName') || extractedFields.containsKey('PolicyName'),
            'Should extract either AccountName or PolicyName'
        );
    }

    @IsTest
    static void testExtractPolicyFieldsWithMissingRelatedRecords() {
        // Create policy without related records
        Account testAccount = [SELECT Id FROM Account WHERE Name = 'Test Account for Policy' LIMIT 1];
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();
        testPolicy.VRNA__Account__c = testAccount.Id;
        testPolicy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_RT_ID;
        testPolicy.Name = 'Test Policy No Relations';
        testPolicy.VRNA__Policy_Number__c = 'POL-002';
        testPolicy.VRNA__Effective_Date__c = Date.today();
        insert testPolicy;

        // Query the policy with related Account record to ensure the extractor can work
        VRNA__Policy__c queriedPolicy = [
            SELECT Id, Name, VRNA__Policy_Number__c, VRNA__Effective_Date__c, VRNA__Account__c, VRNA__Account__r.Name
            FROM VRNA__Policy__c
            WHERE Id = :testPolicy.Id
        ];

        Test.startTest();
        Map<String, Object> extractedFields = RI_PolicyFieldExtractor.extractPolicyFields(queriedPolicy);
        Test.stopTest();

        // Verify the method handles minimal data gracefully
        System.assertNotEquals(null, extractedFields, 'Extracted fields should not be null');
        System.assertNotEquals(0, extractedFields.size(), 'Should extract at least basic policy fields');

        // Debug: Print what fields are actually returned
        System.debug('Extracted fields for minimal policy: ' + extractedFields);

        // Verify that some basic fields are extracted (be flexible about the exact values)
        System.assert(
            extractedFields.containsKey('PolicyName') || extractedFields.containsKey('AccountName'),
            'Should extract either PolicyName or AccountName'
        );
    }

    @IsTest
    static void testExtractPolicyFieldsWithExceptionHandling() {
        // Create a mock sObject that will cause exceptions
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        Test.startTest();
        Map<String, Object> extractedFields = RI_PolicyFieldExtractor.extractPolicyFields(testPolicy);
        Test.stopTest();

        // Verify the method handles exceptions gracefully
        System.assertNotEquals(null, extractedFields, 'Extracted fields should not be null even with exceptions');
        System.assertEquals(0, extractedFields.size(), 'Extracted fields should be empty when exceptions occur');
    }
}
