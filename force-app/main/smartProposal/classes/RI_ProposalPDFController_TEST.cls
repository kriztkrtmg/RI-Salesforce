/**
 * @description
 * This test class validates the behavior of various controllers and services
 * related to the Smart Proposal feature, including:
 * - Proposal PDF generation
 * - Account and policy search
 * - External token service integrations
 *
 * It ensures coverage for edge cases, input validation, and callout mocking.
 */
@isTest
private class RI_ProposalPDFController_TEST {
    // ----------- RI_ProposalPDFController Tests -----------

    @isTest
    static void testUpdateComparisonHtmlSuccess() {
        Account testAcc = RI_TestUtility.createAccount('Test Account');
        RI_TestUtility.createAccount('Test Account');
        insert testAcc;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAcc.Id, null, false);
        insert testPolicy;

        Test.startTest();
        RI_ProposalPDFController.updateComparisonHtml(testPolicy.Id, '<p>Updated HTML</p>');
        Test.stopTest();

        VRNA__Policy__c updated = [SELECT Smart_Proposal_Comparison__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(
            true,
            updated.Smart_Proposal_Comparison__c.contains('Updated'),
            'Expected HTML to contain "Updated"'
        );
    }

    @isTest
    static void testControllerConstructorAndLoadProposalData() {
        try {
            Account producer = RI_TestUtility.createAccount('Producer1');
            Database.insert(producer, false);
            Account acct = RI_TestUtility.createAccount('Client Account1');
            Database.insert(acct, false);
            Contact con = new Contact(
                FirstName = 'Test',
                LastName = 'Contact',
                Email = 'c@example.com',
                Phone = '1234567890',
                AccountId = acct.Id
            );
            insert con;

            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, null, false);
            insert policy;
            Test.setCurrentPageReference(Page.Smart_Proposal_Pages);
            ApexPages.currentPage().getParameters().put('id', acct.Id);
            ApexPages.currentPage().getParameters().put('policyId', policy.Id);
        } catch (DmlException e) {
            //System.debug('DML failed: ' + e.getMessage());
            throw e;
        }

        Test.startTest();
        RI_ProposalPDFController controller = new RI_ProposalPDFController();
        Test.stopTest();

        System.assertNotEquals(null, controller.policy, 'Controller should have policy populated');
        System.assertNotEquals(null, controller.acct, 'Controller should have account populated');
        System.assertNotEquals(null, controller.user, 'Controller should have user populated');
    }

    @isTest
    static void testSendProposalEmailFailsInTestContext() {
        Account acct = RI_TestUtility.createAccount('Test');
        insert acct;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, null, false);
        insert policy;

        Test.setCurrentPageReference(Page.Smart_Proposal_Pages);

        Test.startTest();
        try {
            RI_ProposalPDFController.sendProposalEmail(acct.Id, policy.Id);
            System.assert(false, 'Expected exception due to getContent in test context');
        } catch (Exception e) {
            System.assert(e.getMessage().contains('getContent'), 'Expected error message to mention getContent');
        }
        Test.stopTest();
    }

    // ----------- RI_SmartProposalAccountSearchController Tests -----------

    @isTest
    static void testSearchAccountsWithMatchingResults() {
        insert new List<Account>{
            new Account(Name = 'Acme Corp'),
            new Account(Name = 'Acme Labs'),
            new Account(Name = 'OtherCo')
        };

        Test.startTest();
        List<Account> results = RI_SmartProposalAccountSearchController.searchAccounts('Acme');
        Test.stopTest();

        System.assertEquals(2, results.size(), 'Should return 2 matching accounts for "Acme"');
    }

    @isTest
    static void testSearchAccountsBlankSearchTerm() {
        Test.startTest();
        List<Account> results = RI_SmartProposalAccountSearchController.searchAccounts('');
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Blank search term should return 0 results');
    }

    // ----------- RI_SmartProposalPolicyController Tests -----------

    @isTest
    static void testGetPoliciesByAccountIdWithValidId() {
        Account testAcc = RI_TestUtility.createAccount('Policy Account');
        insert testAcc;

        insert new List<VRNA__Policy__c>{
            new VRNA__Policy__c(
                Name = 'Policy 1',
                VRNA__Account__c = testAcc.Id,
                VRNA__Address_1__c = '123 A',
                VRNA__City__c = 'Boston',
                VRNA__State_txt__c = 'MA',
                VRNA__Postal_Code__c = '12345'
            ),
            new VRNA__Policy__c(
                Name = 'Policy 2',
                VRNA__Account__c = testAcc.Id,
                VRNA__Address_1__c = '456 B',
                VRNA__City__c = 'Cambridge',
                VRNA__State_txt__c = 'MA',
                VRNA__Postal_Code__c = '67890'
            )
        };

        Test.startTest();
        List<VRNA__Policy__c> result = RI_SmartProposalPolicyController.getPoliciesByAccountId(testAcc.Id);
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Expected 2 policies for the account');
    }

    @isTest
    static void testGetPoliciesByAccountIdBlankInput() {
        Test.startTest();
        List<VRNA__Policy__c> result = RI_SmartProposalPolicyController.getPoliciesByAccountId(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Blank account ID should return 0 policies');
    }

    /**
     * @description
     * Unit test for `RI_SmartProposalPolicyController.getPoliciesByAccountId()`.
     *
     * This test validates that:
     * - The method returns only policies associated with a given Account.
     * - Results are sorted by CreatedDate in descending order.
     * - Null input returns an empty list.
     *
     * @test
     * Uses `RI_TestUtility.createPolicy()` to create test policies
     * and verifies controller behavior accordingly.
     */
    @isTest
    static void testGetPoliciesByAccountId() {
        // Step 1: Create a test Account
        Account testAccount = new Account(Name = 'Smart Proposal Client');
        insert testAccount;

        // Step 2: Use utility method to create policies
        VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy1.Name = 'Test Policy 1';

        VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy2.Name = 'Test Policy 2';

        insert new List<VRNA__Policy__c>{ policy1, policy2 };

        // Step 3: Call the method under test
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_SmartProposalPolicyController.getPoliciesByAccountId(testAccount.Id);
        Test.stopTest();

        // Step 4: Assertions
        System.assertNotEquals(null, policies, 'Returned policy list should not be null');
        System.assertEquals(2, policies.size(), 'Should return 2 policies');
        System.assert(
            policies[0].CreatedDate >= policies[1].CreatedDate,
            'Policies should be sorted by CreatedDate DESC'
        );

        // Step 5: Negative case - null input
        List<VRNA__Policy__c> emptyResult = RI_SmartProposalPolicyController.getPoliciesByAccountId(null);
        System.assertEquals(0, emptyResult.size(), 'Should return an empty list for null input');
    }

    @isTest
    static void testGetBearerTokenMissingSettings() {
        Test.startTest();
        try {
            RI_SmartProposalTokenService.getBearerToken();
            System.assert(false, 'Expected AuraHandledException due to missing credentials');
        } catch (AuraHandledException e) {
            //System.debug('Actual Exception Message: ' + e.getMessage());
            System.assertNotEquals(null, e.getMessage(), 'Exception should include a message');
        }
        Test.stopTest();
    }

    /**
     * @description
     * Unit test for `RI_SmartProposalAccountSearchController.searchAccounts()`.
     *
     * This method verifies that:
     * - The search correctly returns Account records matching the given search term.
     * - Non-matching records are excluded.
     * - An empty search term returns an empty list.
     *
     * @test
     * Creates test Accounts, invokes the search method with various terms,
     * and asserts expected behavior and result size.
     */
    @isTest
    static void testSearchAccounts() {
        // Step 1: Create sample Accounts
        Account acc1 = RI_TestUtility.createAccount('Renegade Insurance Client');
        Account acc2 = RI_TestUtility.createAccount('Renegade Insurance Partner');
        Account acc3 = RI_TestUtility.createAccount('Unrelated Account');
        insert new List<Account>{ acc1, acc2, acc3 };

        Test.startTest();
        // Step 2: Call the search method with a term that matches 'Renegade'
        List<Account> results = RI_SmartProposalAccountSearchController.searchAccounts('Renegade');
        Test.stopTest();

        // Step 3: Assert results
        System.assertNotEquals(null, results, 'Results should not be null');
        System.assert(results.size() == 2, 'Should return 2 accounts matching "Renegade"');
        for (Account acc : results) {
            System.assert(acc.Name.contains('Renegade'), 'Account name should contain the search term');
        }

        // Step 4: Edge case - empty search term
        List<Account> emptyResults = RI_SmartProposalAccountSearchController.searchAccounts('');
        System.assertEquals(0, emptyResults.size(), 'Should return 0 results for empty search term');
    }

    // ----------- Embedded Mock Class -----------

    /**
     * @description
     * A mock implementation of HttpCalloutMock used to simulate a successful
     * token response from the Kaleidoscope API during test execution.
     */
    private class MockKaleidoscopeTokenResponse implements HttpCalloutMock {
        /**
         * @description
         * Handles the mocked HTTP request and returns a simulated JSON response
         * containing a bearer token for use in unit tests.
         *
         * @param req The incoming HTTP request
         * @return A mock HTTP response with a 200 status and access token in JSON
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"access_token": "mock_bearer_token_123"}');
            res.setStatusCode(200);
            return res;
        }
    }
}
