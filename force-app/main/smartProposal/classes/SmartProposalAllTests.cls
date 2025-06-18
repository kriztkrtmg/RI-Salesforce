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
private class SmartProposalAllTests {
    // ----------- RI_ProposalPDFController Tests -----------

    @isTest
    static void testUpdateComparisonHtmlSuccess() {
        Account testAcc = new Account(Name = 'Test Account', VRNA__Email__c = 'test@example.com');
        insert testAcc;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAcc.Id);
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
        Account producer = RI_TestUtility.createAccount('Producer');

        Account acct = RI_TestUtility.createAccount('Client Account');

        Contact con = new Contact(
            FirstName = 'Test',
            LastName = 'Contact',
            Email = 'c@example.com',
            Phone = '1234567890',
            AccountId = acct.Id
        );
        insert con;

        VRNA__Policy__c policy = new VRNA__Policy__c(
            Name = 'Sample Policy',
            VRNA__Account__c = acct.Id,
            VRNA__Primary_Producer__c = producer.Id
        );
        insert policy;

        Test.setCurrentPageReference(Page.Smart_Proposal_Pages);
        ApexPages.currentPage().getParameters().put('id', acct.Id);
        ApexPages.currentPage().getParameters().put('policyId', policy.Id);

        Test.startTest();
        RI_ProposalPDFController controller = new RI_ProposalPDFController();
        Test.stopTest();

        System.assertNotEquals(null, controller.policy, 'Controller should have policy populated');
        System.assertNotEquals(null, controller.acct, 'Controller should have account populated');
        System.assertNotEquals(null, controller.user, 'Controller should have user populated');
    }

    @isTest
    static void testSendProposalEmailFailsInTestContext() {
        Account acct = new Account(Name = 'Test', VRNA__Email__c = 't@example.com');
        insert acct;

        VRNA__Policy__c policy = new VRNA__Policy__c(Name = 'Email Test', VRNA__Account__c = acct.Id);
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
        Account testAcc = new Account(Name = 'Policy Account');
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

    // ----------- RI_SmartProposalTokenService Tests -----------

    @isTest
    static void testGetBearerTokenSuccess() {
        RI_Kaleidoscope_Creds__c creds = new RI_Kaleidoscope_Creds__c(
            url__c = 'https://api.kaleidoscope.com/',
            username__c = 'user',
            password__c = 'pass'
        );
        insert creds;

        Test.setMock(HttpCalloutMock.class, new MockKaleidoscopeTokenResponse());

        Test.startTest();
        String token = RI_SmartProposalTokenService.getBearerToken();
        Test.stopTest();

        System.assertEquals('mock_bearer_token_123', token, 'Expected token value to match mock response');
    }

    @isTest
    static void testGetBearerTokenMissingSettings() {
        Test.startTest();
        try {
            RI_SmartProposalTokenService.getBearerToken();
            System.assert(false, 'Expected AuraHandledException due to missing credentials');
        } catch (AuraHandledException e) {
            System.debug('Actual Exception Message: ' + e.getMessage());
            System.assertNotEquals(null, e.getMessage(), 'Exception should include a message');
        }
        Test.stopTest();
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
