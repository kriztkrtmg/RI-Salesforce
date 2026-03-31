/**
 * @description       : Test class for RI_LinkedPolicySummaryController
 * @author            : Arijeet
 * @last modified on  : 06-21-2025
 **/
@isTest
private class RI_LinkedPolicySummaryController_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Account for Policy Summary';
    private static final String TEST_FILTER_ACCOUNT_NAME = 'Test Account for Policy Filter';

    @testSetup
    static void setup() {
        List<User> testUsers = new List<User>();

        // Create test user with RNG Producer profile
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'UserA', profileId);
        user.Username = 'test.user.a@yopmail.com';
        user.Email = 'test.user.a@yopmail.com';
        user.Id = null;
        testUsers.add(user);

        // Create test user without permissions
        User userNoPerms = RI_TestUtility.createUser('Test', 'UserB', profileId);
        userNoPerms.Username = 'test.user.b@yopmail.com';
        userNoPerms.Email = 'test.user.b@yopmail.com';
        userNoPerms.Id = null;
        testUsers.add(userNoPerms);

        // Insert both users in a single DML operation
        insert testUsers;
        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
        PermissionSetAssignment psa = RI_TestUtility.createPermissionSetAssignment(user.Id, permSetId);
        insert psa;

        System.runAs(user) {
            // Create test Account
            Account acc = RI_TestUtility.createAccount('Test Account for Policy Summary');
            insert acc;

            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Personal Auto', 'MonoLine', false));
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Dwelling Fire', 'MonoLine', false));
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Homeowners', 'MonoLine', false));
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Flood', 'MonoLine', false));

            insert policies;

            Account carrierAccount = RI_TestUtility.createCarrierAccount('Carrier Account');
            insert carrierAccount;

            // Get the first policy to create related test data
            VRNA__Policy__c testPolicy = policies[0];

            // Create test data for quotes (Proposed_Carrier__c) using RI_TestUtility
            List<Proposed_Carrier__c> quotes = new List<Proposed_Carrier__c>();
            Proposed_Carrier__c quote1 = RI_TestUtility.createProposedCarrier(
                testPolicy.VRNA__Account__c,
                testPolicy.Id
            );
            quote1.Status__c = 'Received from Carrier';
            quote1.Carrier_Name__c = carrierAccount.Id;
            quotes.add(quote1);

            Proposed_Carrier__c quote2 = RI_TestUtility.createProposedCarrier(
                testPolicy.VRNA__Account__c,
                testPolicy.Id
            );
            quote2.Status__c = 'Won';
            quote2.Carrier_Name__c = carrierAccount.Id;
            quotes.add(quote2);

            Proposed_Carrier__c proposal = RI_TestUtility.createProposedCarrier(
                testPolicy.VRNA__Account__c,
                testPolicy.Id
            );
            proposal.Status__c = 'Proposed to Insured';
            proposal.Carrier_Name__c = carrierAccount.Id;
            quotes.add(proposal);

            insert quotes;

            // Create test data for document items with various statuses
            List<Document_Item__c> docItems = new List<Document_Item__c>();

            // 1 item with Pending status (will NOT count as requested)
            Document_Item__c docItem1 = new Document_Item__c();
            docItem1.Parent_Record_Id__c = String.valueOf(testPolicy.Id);
            docItem1.Parent_Object_Type__c = 'Policy';
            docItem1.Document_Type__c = 'Test Document 1';
            docItem1.Status__c = 'Pending';
            docItems.add(docItem1);

            // 1 item with Requested status (will count as requested)
            Document_Item__c docItem2 = new Document_Item__c();
            docItem2.Parent_Record_Id__c = String.valueOf(testPolicy.Id);
            docItem2.Parent_Object_Type__c = 'Policy';
            docItem2.Document_Type__c = 'Test Document 2';
            docItem2.Status__c = 'Requested';
            docItems.add(docItem2);

            // 1 item with E-Sign Requested status (will count as requested)
            Document_Item__c docItem3 = new Document_Item__c();
            docItem3.Parent_Record_Id__c = String.valueOf(testPolicy.Id);
            docItem3.Parent_Object_Type__c = 'Policy';
            docItem3.Document_Type__c = 'Test Document 3';
            docItem3.Status__c = 'E-Sign Requested';
            docItem3.ESign_Submission_ID__c = 'TEST-ESIGN-SUBMISSION-123';
            docItems.add(docItem3);

            // 1 item with Uploading status (will NOT count as requested)
            Document_Item__c docItem4 = new Document_Item__c();
            docItem4.Parent_Record_Id__c = String.valueOf(testPolicy.Id);
            docItem4.Parent_Object_Type__c = 'Policy';
            docItem4.Document_Type__c = 'Test Document 4';
            docItem4.Status__c = 'Uploading';
            docItems.add(docItem4);

            // 1 item with Uploaded status (will NOT count as requested or received)
            Document_Item__c docItem5 = new Document_Item__c();
            docItem5.Parent_Record_Id__c = String.valueOf(testPolicy.Id);
            docItem5.Parent_Object_Type__c = 'Policy';
            docItem5.Document_Type__c = 'Test Document 5';
            docItem5.Status__c = 'Uploaded';
            docItem5.VDocs_Document_ID__c = 'TEST-VDOCS-123';
            docItems.add(docItem5);

            // 1 item with E-Sign Completed status (will NOT count as requested, but WILL count as received)
            Document_Item__c docItem6 = new Document_Item__c();
            docItem6.Parent_Record_Id__c = String.valueOf(testPolicy.Id);
            docItem6.Parent_Object_Type__c = 'Policy';
            docItem6.Document_Type__c = 'Test Document 6';
            docItem6.Status__c = 'E-Sign Completed';
            docItem6.ESign_Submission_ID__c = 'TEST-ESIGN-SUBMISSION-456';
            docItems.add(docItem6);

            insert docItems;

            // Create test data for open tasks using RI_TestUtility
            List<Task> tasks = new List<Task>();

            Task task1 = RI_TestUtility.createTask(testPolicy.Id);
            task1.Subject = 'Test Task 1';
            task1.Status = 'Not Started';
            tasks.add(task1);

            Task task2 = RI_TestUtility.createTask(testPolicy.Id);
            task2.Subject = 'Test Task 2';
            task2.Status = 'In Progress';
            tasks.add(task2);

            Task task3 = RI_TestUtility.createTask(testPolicy.Id);
            task3.Subject = 'Test Task 3';
            task3.Status = 'Completed'; // This won't count as open
            tasks.add(task3);

            insert tasks;

            // Create second test account for getRawPolicies filter tests
            Account accFilter = RI_TestUtility.createAccount(TEST_FILTER_ACCOUNT_NAME);
            insert accFilter;

            Id remarketPlId = RI_TestUtility.POLICY_REMARKET;
            Id remarketPcId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Remarket_P_C')
                .getRecordTypeId();
            Id writtenPlId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;

            List<VRNA__Policy__c> filterPolicies = new List<VRNA__Policy__c>();

            // Qualifies: Remarket PL, not LOB, valid status
            filterPolicies.add(
                RI_TestUtility.createPolicyWithRecordType(
                    accFilter.Id,
                    remarketPlId,
                    System.today(),
                    System.today().addMonths(12)
                )
            );

            // Qualifies: Remarket P&C, not LOB, valid status
            VRNA__Policy__c remarketPc = RI_TestUtility.createPolicyWithRecordType(
                accFilter.Id,
                remarketPcId,
                System.today(),
                System.today().addMonths(12)
            );
            remarketPc.VRNA__Policy_Type__c = 'General Liability';
            filterPolicies.add(remarketPc);

            // Excluded: Written record type (not Prospective/Remarket)
            filterPolicies.add(
                RI_TestUtility.createPolicyWithRecordType(
                    accFilter.Id,
                    writtenPlId,
                    System.today(),
                    System.today().addMonths(12)
                )
            );

            insert filterPolicies;
        }
    }

    private static Account getTestAccount() {
        return [SELECT Id FROM Account WHERE Name = :TEST_ACCOUNT_NAME LIMIT 1];
    }

    private static Account getFilterTestAccount() {
        return [SELECT Id FROM Account WHERE Name = :TEST_FILTER_ACCOUNT_NAME LIMIT 1];
    }

    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'test.user.a@yopmail.com' LIMIT 1];
    }

    private static User getTestUserNoPerms() {
        return [SELECT Id FROM User WHERE Username = 'test.user.b@yopmail.com' LIMIT 1];
    }

    @isTest
    static void testGetPoliciesOnAccountReturnsPolicies() {
        Account acc = getTestAccount();
        System.runAs(getTestUser()) {
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                acc.Id
            );
            Test.stopTest();

            System.assertEquals(4, result.size(), 'Should return all policies for the account');
            Set<String> types = new Set<String>();
            for (RI_LinkedPolicySummaryController.PolicyDisplay pd : result) {
                types.add(pd.policyType);
                System.assertNotEquals(null, pd.id, 'Policy id should not be null');
                System.assertNotEquals(null, pd.name, 'Policy name should not be null');
                System.assertNotEquals(null, pd.status, 'Policy status should not be null');
                System.assertNotEquals(null, pd.effectiveDate, 'Effective date should not be null');
                System.assertNotEquals(null, pd.expirationDate, 'Expiration date should not be null');
                System.assert(pd.link != null && pd.link.contains((String) pd.id), 'Link should contain policy id');
                System.assertNotEquals(null, pd.quoteCount, 'quoteCount should not be null');
                System.assertNotEquals(null, pd.documentRequestCount, 'documentRequestCount should not be null');
                System.assertNotEquals(null, pd.claimCount, 'claimCount should not be null');
                System.assertNotEquals(null, pd.changeRequestCount, 'changeRequestCount should not be null');
                System.assertNotEquals(null, pd.openTasksCount, 'openTasksCount should not be null');
            }
            System.assertEquals(4, result.size(), 'Should return all policies for the account');
            System.assert(types.contains('Personal Auto'), 'Should include MonoLine - Personal Auto');
            System.assert(types.contains('Dwelling Fire'), 'Should include MonoLine - Dwelling Fire');
            System.assert(types.contains('Homeowners'), 'Should include MonoLine - Homeowners');
            System.assert(types.contains('Flood'), 'Should include MonoLine - Flood');
        }
    }

    @isTest
    static void testGetPoliciesOnAccountNullAccountId() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                null
            );
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for null accountId');
        }
    }

    @isTest
    static void testGetPoliciesOnNoAccessToAccount() {
        User userNoPerms = getTestUserNoPerms();
        Account acc = getTestAccount();
        System.runAs(userNoPerms) {
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                acc.Id
            );
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for user with no access or no data');
        }
    }

    @isTest
    static void testGetPoliciesOnAccountInvalidAccountIdReturnsEmpty() {
        // Simulate invalid accountId (e.g., deleted or fake account)
        User testUser = getTestUser();
        System.runAs(testUser) {
            String fakeId = RI_TestUtility.getFakeId(Account.SObjectType);
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                fakeId
            );
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for invalid accountId');
        }
    }

    @isTest
    static void testGetPolicyStatusCountsReturnsValidCounts() {
        Account acc = getTestAccount();
        User testUser = getTestUser();
        System.runAs(testUser) {
            // Get the first policy from the test setup (which has the mock data)
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE VRNA__Policy_Type__c = 'Personal Auto' AND VRNA__Account__c = :acc.Id
                LIMIT 1
            ];

            Test.startTest();
            RI_LinkedPolicySummaryController.PolicyStatusCount result = RI_LinkedPolicySummaryController.getPolicyStatusCounts(
                policy.Id
            );
            Test.stopTest();

            // Verify the result is not null and has the correct policy ID
            System.assertNotEquals(null, result, 'PolicyStatusCount should not be null');
            System.assertEquals(policy.Id, result.id, 'Policy ID should match');

            // Verify exact counts based on test data created in setup
            System.assertEquals(
                3,
                result.receivedQuoteCounts,
                'Should have 3 quotes (all records for policy in Proposed Carrier)'
            );
            System.assertEquals(
                2,
                result.proposalCount,
                'Should have 2 proposal (Status = Proposed to Insured + Won + Rejected by Insured)'
            );
            // documentRequestNewCount now represents documents requested (Requested, E-Sign Requested, Waiver Requested)
            // We have: 1 Requested + 1 E-Sign Requested = 2 requested
            // (Pending, Uploading, Uploaded, E-Sign Completed do not count as requested)
            System.assertEquals(
                2,
                result.documentRequestNewCount,
                'Should have 2 requested documents (Requested + E-Sign Requested)'
            );
            // documentRequestSentCount is no longer used (set to 0)
            System.assertEquals(
                0,
                result.documentRequestSentCount,
                'documentRequestSentCount should be 0 (not used for Document_Item__c)'
            );
            // documentRequestErrorCount is no longer used (set to 0)
            System.assertEquals(
                0,
                result.documentRequestErrorCount,
                'documentRequestErrorCount should be 0 (not used for Document_Item__c)'
            );
            // documentRequestCompletedCount now represents documents received (Received, E-Sign In Progress, Waiver In Progress, E-Sign Completed, Waiver Completed)
            // We have: 1 item with E-Sign Completed status
            System.assertEquals(
                1,
                result.documentRequestCompletedCount,
                'Should have 1 received document (E-Sign Completed counts as received)'
            );
            System.assertEquals(2, result.openTasksCount, 'Should have 2 open tasks (not Completed)');
        }
    }

    @isTest
    static void testGetPolicyStatusCountsNullPolicyId() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            RI_LinkedPolicySummaryController.PolicyStatusCount result = RI_LinkedPolicySummaryController.getPolicyStatusCounts(
                null
            );
            Test.stopTest();
            System.assertEquals(null, result, 'Should return null for null policyId');
        }
    }

    @isTest
    static void testGetPolicyStatusCountsInvalidPolicyId() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            String fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
            Test.startTest();
            RI_LinkedPolicySummaryController.PolicyStatusCount result = RI_LinkedPolicySummaryController.getPolicyStatusCounts(
                fakeId
            );
            Test.stopTest();

            // Should return a valid PolicyStatusCount object with zero counts for invalid policy ID
            System.assertNotEquals(null, result, 'PolicyStatusCount should not be null even for invalid policy ID');
            System.assertEquals(fakeId, result.id, 'Policy ID should match the provided fake ID');

            // All counts should be 0 since no related records exist for fake policy ID
            System.assertEquals(0, result.receivedQuoteCounts, 'receivedQuoteCounts should be 0 for invalid policy ID');
            System.assertEquals(0, result.proposalCount, 'proposalCount should be 0 for invalid policy ID');
            System.assertEquals(
                0,
                result.documentRequestNewCount,
                'documentRequestNewCount should be 0 for invalid policy ID'
            );
            System.assertEquals(
                0,
                result.documentRequestSentCount,
                'documentRequestSentCount should be 0 for invalid policy ID'
            );
            System.assertEquals(
                0,
                result.documentRequestErrorCount,
                'documentRequestErrorCount should be 0 for invalid policy ID'
            );
            System.assertEquals(
                0,
                result.documentRequestCompletedCount,
                'documentRequestCompletedCount should be 0 for invalid policy ID'
            );
            System.assertEquals(0, result.openTasksCount, 'openTasksCount should be 0 for invalid policy ID');
        }
    }

    // ============================================================
    // getRawPolicies Tests
    // ============================================================

    @isTest
    static void testGetRawPoliciesWithoutFilter() {
        Account acc = getFilterTestAccount();
        System.runAs(getTestUser()) {
            Test.startTest();
            List<VRNA__Policy__c> result = RI_LinkedPolicySummaryController.getRawPolicies(acc.Id, null);
            Test.stopTest();

            System.assertEquals(3, result.size(), 'Should return all 3 policies without filter');
        }
    }

    @isTest
    static void testGetRawPoliciesFilterFalseReturnsAll() {
        Account acc = getFilterTestAccount();
        System.runAs(getTestUser()) {
            Test.startTest();
            List<VRNA__Policy__c> result = RI_LinkedPolicySummaryController.getRawPolicies(acc.Id, false);
            Test.stopTest();

            System.assertEquals(3, result.size(), 'Should return all 3 policies when filter is false');
        }
    }

    @isTest
    static void testGetRawPoliciesWithQuickCreateFilter() {
        Account acc = getFilterTestAccount();
        System.runAs(getTestUser()) {
            Test.startTest();
            List<VRNA__Policy__c> result = RI_LinkedPolicySummaryController.getRawPolicies(acc.Id, true);
            Test.stopTest();

            System.assertEquals(2, result.size(), 'Should return only 2 qualified policies with filter');
            Set<String> recordTypes = new Set<String>();
            for (VRNA__Policy__c p : result) {
                recordTypes.add(p.RecordType.DeveloperName);
            }
            System.assert(recordTypes.contains('Remarket_PL'), 'Should include Remarket_PL');
            System.assert(recordTypes.contains('Remarket_P_C'), 'Should include Remarket_P_C');
        }
    }

    @isTest
    static void testGetRawPoliciesNullAccountId() {
        System.runAs(getTestUser()) {
            Test.startTest();
            List<VRNA__Policy__c> resultNoFilter = RI_LinkedPolicySummaryController.getRawPolicies(null, null);
            List<VRNA__Policy__c> resultWithFilter = RI_LinkedPolicySummaryController.getRawPolicies(null, true);
            Test.stopTest();

            System.assertEquals(0, resultNoFilter.size(), 'Should return empty list for null accountId without filter');
            System.assertEquals(0, resultWithFilter.size(), 'Should return empty list for null accountId with filter');
        }
    }

    @isTest
    static void testGetRawPoliciesFilterOnAccountWithNoQualifyingPolicies() {
        // The original test account only has Written_PL policies - none qualify for quickCreate filter
        Account acc = getTestAccount();
        System.runAs(getTestUser()) {
            Test.startTest();
            List<VRNA__Policy__c> result = RI_LinkedPolicySummaryController.getRawPolicies(acc.Id, true);
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Should return empty list when no policies match the filter');
        }
    }
}
