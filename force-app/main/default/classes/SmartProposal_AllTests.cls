@isTest
private class SmartProposal_AllTests {
    // ----------- RI_ProposalPDFController Tests -----------

    @isTest
    static void test_updateComparisonHtml_success() {
        Account testAcc = new Account(Name = 'Test Account', VRNA__Email__c = 'test@example.com');
        insert testAcc;

        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAcc.Id);
        insert testPolicy;

        Test.startTest();
        RI_ProposalPDFController.updateComparisonHtml(testPolicy.Id, '<p>Updated HTML</p>');
        Test.stopTest();

        VRNA__Policy__c updated = [SELECT Smart_Proposal_Comparison__c FROM VRNA__Policy__c WHERE Id = :testPolicy.Id];
        System.assertEquals(true, updated.Smart_Proposal_Comparison__c.contains('Updated'));
    }

    @isTest
    static void test_ControllerConstructor_and_loadProposalData() {
        Account producer = new Account(Name = 'Producer', Id = UserInfo.getUserId());
        insert producer;

        Account acct = new Account(Name = 'Client Account', VRNA__Email__c = 'client@example.com');
        insert acct;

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

        System.assertNotEquals(null, controller.policy);
        System.assertNotEquals(null, controller.acct);
        System.assertNotEquals(null, controller.user);
    }

    @isTest
    static void test_sendProposalEmail_failsInTestContext() {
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
            System.assert(e.getMessage().contains('getContent'));
        }
        Test.stopTest();
    }

    // ----------- RI_SmartProposalAccountSearchController Tests -----------

    @isTest
    static void test_searchAccounts_withMatchingResults() {
        insert new List<Account>{
            new Account(Name = 'Acme Corp'),
            new Account(Name = 'Acme Labs'),
            new Account(Name = 'OtherCo')
        };

        Test.startTest();
        List<Account> results = RI_SmartProposalAccountSearchController.searchAccounts('Acme');
        Test.stopTest();

        System.assertEquals(2, results.size());
    }

    @isTest
    static void test_searchAccounts_blankSearchTerm() {
        Test.startTest();
        List<Account> results = RI_SmartProposalAccountSearchController.searchAccounts('');
        Test.stopTest();

        System.assertEquals(0, results.size());
    }

    // ----------- RI_SmartProposalPolicyController Tests -----------

    @isTest
    static void test_getPoliciesByAccountId_withValidId() {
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

        System.assertEquals(2, result.size());
    }

    @isTest
    static void test_getPoliciesByAccountId_blankInput() {
        Test.startTest();
        List<VRNA__Policy__c> result = RI_SmartProposalPolicyController.getPoliciesByAccountId(null);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    // ----------- RI_SmartProposalTokenService Tests -----------

    @isTest
    static void test_getBearerToken_success() {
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

        System.assertEquals('mock_bearer_token_123', token);
    }

    @isTest
    static void test_getBearerToken_missingSettings() {
        Test.startTest();
        try {
            RI_SmartProposalTokenService.getBearerToken();
            System.assert(false);
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Missing Kaleidoscope API URL'));
        }
        Test.stopTest();
    }

    // ----------- Embedded Mock Class -----------

    private class MockKaleidoscopeTokenResponse implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"access_token": "mock_bearer_token_123"}');
            res.setStatusCode(200);
            return res;
        }
    }
}
