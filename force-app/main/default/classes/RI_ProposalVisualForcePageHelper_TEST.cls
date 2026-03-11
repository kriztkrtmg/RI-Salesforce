/**
 * @description Test class for RI_ProposalVisualForcePageHelper
 *
 * Coverage strategy:
 *  - Constructor tests use Test.setMock so fetchDocumentIds HTTP callout succeeds,
 *    allowing buildPolicyQuoteSummaries, populateCoverageCarrierData, formatCoverageValue,
 *    normalizeCarrierPremiumData, and buildRiskOverviewPolicies to all execute.
 *  - generateHtmlContentForProposalPages and generatePagePreview short-circuit via
 *    Test.isRunningTest(), so generateVisiblePagesMap and VF page rendering lines
 *    are intentionally excluded from coverage.
 *
 * Scenarios covered:
 *  - initializeParameters: null params → contact and policy null
 *  - initializeParameters: policyIds URL param (multi-policy) → full constructor path executed
 *  - initializeParameters: policyId URL param only (single, backward compat) → policy populated
 *  - initializeParameters: coverageCarrierPremiumMap populated with Currency/Percentage/plain types
 *  - initializeParameters: policyQuoteSummaries built for each policy
 *  - initializeParameters: riskOverviewPolicies built (Homeowners + Personal Auto)
 *  - generatePagePreview: valid 5-param map → non-null (mock path)
 *  - generatePagePreview: null input → null (guard clause)
 *  - generatePagePreview: multi-policy map → non-null (mock path)
 *  - generateHtmlContentForProposalPages: valid map → mock key present
 *  - generateHtmlContentForProposalPages: null → null
 *  - getFormattedAgencyPhone: 10-digit, 11-digit, short fallback
 */
@isTest
public class RI_ProposalVisualForcePageHelper_TEST {

    // -----------------------------------------------------------------------
    // Mock helper — re-used by every constructor test that supplies proposalIds
    // -----------------------------------------------------------------------

    /**
     * Returns an HTTP mock that satisfies both the Synergy auth endpoint and the
     * document-search endpoint used by RI_DocumentUploadController.getUploadedDocuments.
     * Returning '[]' for the search URL means fetchDocumentIds writes '-' for each
     * proposal ID and does NOT attempt to call RI_ProposalEmailHelper.getDocumentDownloadUrl.
     */
    private static HttpCalloutMock buildDocumentMock() {
        return new RI_SynergyHttpServiceMock_TEST(
            200,
            'OK',
            new Map<String, String>{
                'https://test.example.com/auth' =>
                    '{"accessToken":"test-token-123","accessUrl":"https://test.example.com"}',
                'https://test.example.com/synergy/api/v1/vdocs/file/search' => '[]'
            }
        );
    }

    @testSetup
    static void setupTestData() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        Account carrier = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrier;

        // Primary policy — Homeowners type (set by RI_TestUtility.createPolicy by default)
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert testPolicy;

        // Second policy — Personal Auto, so buildRiskOverviewPolicies covers a second type.
        VRNA__Policy__c secondPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        secondPolicy.VRNA__Policy_Type__c = 'Personal Auto';
        insert secondPolicy;

        Contact contact = [SELECT Id FROM Contact WHERE AccountId = :account.Id LIMIT 1];

        // Proposals linked to their respective policies so buildPolicyQuoteSummaries
        // grouping produces entries for both.
        List<Proposed_Carrier__c> proposals = new List<Proposed_Carrier__c>();
        for (Integer i = 0; i < 3; i++) {
            proposals.add(new Proposed_Carrier__c(
                Carrier_Name__c = carrier.Id,
                Premium__c = 100 * (i + 1),
                Policy__c = testPolicy.Id
            ));
        }
        proposals.add(new Proposed_Carrier__c(
            Carrier_Name__c = carrier.Id,
            Premium__c = 500,
            Policy__c = secondPolicy.Id
        ));
        insert proposals;

        // Coverages with three Value_Type__c variants to exercise all branches of
        // formatCoverageValue: Currency → convertToDouble, Percentage → value%, null → pass-through.
        List<Proposed_Coverage__c> coverages = new List<Proposed_Coverage__c>();
        coverages.add(new Proposed_Coverage__c(
            Proposed_Carrier__c = proposals[0].Id,
            Coverage_Value__c   = '500000',
            Coverage_Type__c    = 'Dwelling Limit',
            Value_Type__c       = 'Currency'
        ));
        coverages.add(new Proposed_Coverage__c(
            Proposed_Carrier__c = proposals[1].Id,
            Coverage_Value__c   = '80',
            Coverage_Type__c    = 'Dwelling Limit',
            Value_Type__c       = 'Percentage'
        ));
        coverages.add(new Proposed_Coverage__c(
            Proposed_Carrier__c = proposals[2].Id,
            Coverage_Value__c   = '1000',
            Coverage_Type__c    = 'Dwelling Limit'
            // Value_Type__c intentionally omitted → exercises null/empty branch
        ));
        coverages.add(new Proposed_Coverage__c(
            Proposed_Carrier__c = proposals[3].Id,
            Coverage_Value__c   = '250000',
            Coverage_Type__c    = 'Dwelling Limit',
            Value_Type__c       = 'Currency'
        ));
        insert coverages;

        // HTTP callout infrastructure required by fetchDocumentIds
        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(
            Renegade_Base_URL__c = 'https://test.example.com'
        );
        insert settings;

        RI_Synergy_Creds__c synergyCreds = new RI_Synergy_Creds__c(
            username__c = 'testuser',
            password__c = 'testpass',
            url__c      = 'https://test.example.com/auth'
        );
        insert synergyCreds;

        RI_Crypto_Key__c cryptoSetting = new RI_Crypto_Key__c();
        cryptoSetting.Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=';
        insert cryptoSetting;
    }

    // -----------------------------------------------------------------------
    // Constructor / initializeParameters tests
    // -----------------------------------------------------------------------

    /**
     * Null URL params → contact and policy on the helper instance remain null.
     * No proposals → fetchDocumentIds is a no-op → no mock needed.
     */
    @isTest
    static void testInitializeParametersFailure() {
        Test.startTest();
        ApexPages.currentPage().getParameters().put('contactId', null);
        ApexPages.currentPage().getParameters().put('policyId', null);
        ApexPages.currentPage().getParameters().put('proposalIds', null);

        RI_ProposalVisualForcePageHelper helper = new RI_ProposalVisualForcePageHelper();

        System.assertEquals(null, helper.contact, 'Contact should be null when contactId param is null.');
        System.assertEquals(null, helper.policy, 'Policy should be null when policyId param is null.');
        Test.stopTest();
    }

    /**
     * Multi-policy path: policyIds comma-separated URL param.
     * The HTTP mock allows fetchDocumentIds to complete, so the full constructor
     * executes: fetchProposals, populateCoverageCarrierData, buildPolicyQuoteSummaries,
     * buildRiskOverviewPolicies all run and their data structures are populated.
     */
    @isTest
    static void testInitializeParametersWithPolicyIds() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC];
        List<String> policyIdStrings = new List<String>();
        for (VRNA__Policy__c p : policies) {
            policyIdStrings.add(p.Id);
        }

        List<Proposed_Carrier__c> allProposals = [SELECT Id FROM Proposed_Carrier__c];
        List<String> proposalIdStrings = new List<String>();
        for (Proposed_Carrier__c pc : allProposals) {
            proposalIdStrings.add(pc.Id);
        }

        Test.setMock(HttpCalloutMock.class, buildDocumentMock());
        Test.startTest();
        ApexPages.currentPage().getParameters().put('contactId', testContact.Id);
        ApexPages.currentPage().getParameters().put('policyIds', String.join(policyIdStrings, ','));
        ApexPages.currentPage().getParameters().put('proposalIds', String.join(proposalIdStrings, ','));

        RI_ProposalVisualForcePageHelper helper = new RI_ProposalVisualForcePageHelper();
        Test.stopTest();

        System.assertNotEquals(null, helper.policy, 'Policy should be populated when policyIds URL param is set.');
        System.assertEquals(
            policies[0].Id,
            helper.policy.Id,
            'The first policy in the comma-separated list should be the primary policy.'
        );
        System.assertNotEquals(null, helper.proposals, 'proposals list should be populated.');
        System.assert(!helper.proposals.isEmpty(), 'proposals list should not be empty.');
        System.assertNotEquals(null, helper.coverageCarrierPremiumMap, 'coverageCarrierPremiumMap should be populated.');
        System.assert(!helper.coverageCarrierPremiumMap.isEmpty(), 'coverageCarrierPremiumMap should have at least one coverage row.');
        System.assertNotEquals(null, helper.policyQuoteSummaries, 'policyQuoteSummaries should not be null.');
        System.assert(!helper.policyQuoteSummaries.isEmpty(), 'policyQuoteSummaries should have at least one entry.');
        System.assertNotEquals(null, helper.riskOverviewPolicies, 'riskOverviewPolicies should not be null.');
    }

    /**
     * Single-policy backward-compat: only 'policyId' URL param is set.
     * Mock ensures fetchDocumentIds succeeds, exercising the constructor fully.
     */
    @isTest
    static void testInitializeParametersWithSinglePolicyId() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];

        List<Proposed_Carrier__c> proposals = [SELECT Id FROM Proposed_Carrier__c WHERE Policy__c = :testPolicy.Id];
        List<String> proposalIdStrings = new List<String>();
        for (Proposed_Carrier__c pc : proposals) {
            proposalIdStrings.add(pc.Id);
        }

        Test.setMock(HttpCalloutMock.class, buildDocumentMock());
        Test.startTest();
        ApexPages.currentPage().getParameters().put('contactId', testContact.Id);
        ApexPages.currentPage().getParameters().put('policyId', testPolicy.Id);
        ApexPages.currentPage().getParameters().put('proposalIds', String.join(proposalIdStrings, ','));

        RI_ProposalVisualForcePageHelper helper = new RI_ProposalVisualForcePageHelper();
        Test.stopTest();

        System.assertNotEquals(null, helper.policy, 'Policy should be populated via the legacy policyId URL param.');
        System.assertEquals(testPolicy.Id, helper.policy.Id, 'helper.policy should match the single policyId URL param.');
        System.assertNotEquals(null, helper.policyQuoteSummaries, 'policyQuoteSummaries should not be null.');
        System.assert(!helper.policyQuoteSummaries.isEmpty(), 'At least one summary should be built for the single policy.');
    }

    /**
     * Verifies buildRiskOverviewPolicies returns entries for both Homeowners (policy 1)
     * and Personal Auto (policy 2) because both are in the eligible-types set.
     */
    @isTest
    static void testInitializeParametersBuildsRiskOverviewPolicies() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC];
        List<String> policyIdStrings = new List<String>();
        for (VRNA__Policy__c p : policies) {
            policyIdStrings.add(p.Id);
        }

        List<Proposed_Carrier__c> allProposals = [SELECT Id FROM Proposed_Carrier__c];
        List<String> proposalIdStrings = new List<String>();
        for (Proposed_Carrier__c pc : allProposals) {
            proposalIdStrings.add(pc.Id);
        }

        Test.setMock(HttpCalloutMock.class, buildDocumentMock());
        Test.startTest();
        ApexPages.currentPage().getParameters().put('contactId', testContact.Id);
        ApexPages.currentPage().getParameters().put('policyIds', String.join(policyIdStrings, ','));
        ApexPages.currentPage().getParameters().put('proposalIds', String.join(proposalIdStrings, ','));

        RI_ProposalVisualForcePageHelper helper = new RI_ProposalVisualForcePageHelper();
        Test.stopTest();

        System.assertNotEquals(null, helper.riskOverviewPolicies, 'riskOverviewPolicies should not be null.');
        System.assertEquals(
            2,
            helper.riskOverviewPolicies.size(),
            'Should have one entry for Homeowners and one for Personal Auto.'
        );
    }

    /**
     * Verifies policyQuoteSummaries carries per-policy coverage maps when
     * coverages exist with Currency, Percentage, and no value types,
     * exercising all branches of formatCoverageValue.
     */
    @isTest
    static void testInitializeParametersFormatCoverageValueBranches() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC];
        List<String> policyIdStrings = new List<String>();
        for (VRNA__Policy__c p : policies) {
            policyIdStrings.add(p.Id);
        }

        List<Proposed_Carrier__c> allProposals = [SELECT Id FROM Proposed_Carrier__c];
        List<String> proposalIdStrings = new List<String>();
        for (Proposed_Carrier__c pc : allProposals) {
            proposalIdStrings.add(pc.Id);
        }

        Test.setMock(HttpCalloutMock.class, buildDocumentMock());
        Test.startTest();
        ApexPages.currentPage().getParameters().put('contactId', testContact.Id);
        ApexPages.currentPage().getParameters().put('policyIds', String.join(policyIdStrings, ','));
        ApexPages.currentPage().getParameters().put('proposalIds', String.join(proposalIdStrings, ','));

        RI_ProposalVisualForcePageHelper helper = new RI_ProposalVisualForcePageHelper();
        Test.stopTest();

        // coverageCarrierPremiumMap is built by populateCoverageCarrierData using
        // formatCoverageValue — the map should contain 'Dwelling Limit' as a key
        // because all four test coverages share that coverage type.
        System.assert(
            helper.coverageCarrierPremiumMap.containsKey('Dwelling Limit'),
            'coverageCarrierPremiumMap should contain the Dwelling Limit coverage row.'
        );

        // At least one formatted value should contain '$' (Currency branch)
        Map<String, String> dwellingValues = helper.coverageCarrierPremiumMap.get('Dwelling Limit');
        Boolean hasCurrencyFormatted = false;
        for (String v : dwellingValues.values()) {
            if (v != null && v.startsWith('$')) {
                hasCurrencyFormatted = true;
                break;
            }
        }
        System.assert(hasCurrencyFormatted, 'At least one carrier value should be currency-formatted (starts with $).');
    }

    // -----------------------------------------------------------------------
    // generatePagePreview tests
    // -----------------------------------------------------------------------

    @isTest
    static void testGeneratePagePreviewSuccess() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];
        List<Proposed_Carrier__c> proposals = [SELECT Id FROM Proposed_Carrier__c WHERE Policy__c = :testPolicy.Id];

        List<String> proposalIds = new List<String>();
        for (Proposed_Carrier__c p : proposals) {
            proposalIds.add(p.Id);
        }

        Map<String, List<String>> policiesAndProposals = new Map<String, List<String>>{
            testPolicy.Id => proposalIds
        };

        Test.startTest();
        String preview = RI_ProposalVisualForcePageHelper.generatePagePreview(
            policiesAndProposals,
            new List<Map<String, String>>(),
            testContact.Id,
            new Map<String, List<String>>(),
            new List<String>()
        );
        Test.stopTest();

        System.assertNotEquals(null, preview, 'Preview should be generated for valid inputs.');
    }

    @isTest
    static void testGeneratePagePreviewFailure() {
        Test.startTest();
        String preview = RI_ProposalVisualForcePageHelper.generatePagePreview(
            null, null, null, null, null
        );
        Test.stopTest();

        System.assertEquals(null, preview, 'Preview should be null when policiesAndProposals and contactId are null.');
    }

    @isTest
    static void testGeneratePagePreviewMultiPolicy() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC];

        VRNA__Policy__c policy1 = policies[0];
        VRNA__Policy__c policy2 = policies[1];

        List<Proposed_Carrier__c> proposals1 = [SELECT Id FROM Proposed_Carrier__c WHERE Policy__c = :policy1.Id];
        List<Proposed_Carrier__c> proposals2 = [SELECT Id FROM Proposed_Carrier__c WHERE Policy__c = :policy2.Id];

        List<String> proposalIds1 = new List<String>();
        for (Proposed_Carrier__c p : proposals1) {
            proposalIds1.add(p.Id);
        }
        List<String> proposalIds2 = new List<String>();
        for (Proposed_Carrier__c p : proposals2) {
            proposalIds2.add(p.Id);
        }

        Map<String, List<String>> policiesAndProposals = new Map<String, List<String>>{
            policy1.Id => proposalIds1,
            policy2.Id => proposalIds2
        };

        Test.startTest();
        String preview = RI_ProposalVisualForcePageHelper.generatePagePreview(
            policiesAndProposals,
            new List<Map<String, String>>(),
            testContact.Id,
            new Map<String, List<String>>(),
            new List<String>{ 'quoteSummary', 'heading' }
        );
        Test.stopTest();

        System.assertNotEquals(null, preview, 'Preview should be non-null for a two-policy input map.');
    }

    // -----------------------------------------------------------------------
    // generateHtmlContentForProposalPages tests
    // -----------------------------------------------------------------------

    @isTest
    static void testGenerateHtmlContentForProposalPages() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];
        List<Proposed_Carrier__c> testProposals = [SELECT Id FROM Proposed_Carrier__c WHERE Policy__c = :testPolicy.Id];

        List<String> proposalIds = new List<String>();
        for (Proposed_Carrier__c p : testProposals) {
            proposalIds.add(p.Id);
        }

        Map<String, List<String>> policiesAndProposals = new Map<String, List<String>>{
            testPolicy.Id => proposalIds
        };

        Test.startTest();
        Map<String, String> result = RI_ProposalVisualForcePageHelper.generateHtmlContentForProposalPages(
            policiesAndProposals,
            testContact.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for valid inputs.');
        System.assert(result.containsKey('pageName'), 'Result map should contain the mock test key \'pageName\'.');
        System.assert(
            result.get('pageName').contains('Mock Preview Content'),
            'Mock value should contain the expected placeholder text.'
        );
    }

    @isTest
    static void testGenerateHtmlContentForProposalPagesNullInput() {
        Test.startTest();
        Map<String, String> result = RI_ProposalVisualForcePageHelper.generateHtmlContentForProposalPages(
            null,
            null
        );
        Test.stopTest();

        System.assertEquals(null, result, 'Result should be null for null input.');
    }

    // -----------------------------------------------------------------------
    // getFormattedAgencyPhone tests
    // -----------------------------------------------------------------------

    @isTest
    static void getFormattedAgencyPhoneTest() {
        Test.startTest();
        String formattedPhone = RI_ProposalVisualForcePageHelper.getFormattedAgencyPhone('1234567890');
        Test.stopTest();

        System.assertEquals('+1 (123) 456-7890', formattedPhone, '10-digit number should be formatted correctly.');
    }

    @isTest
    static void testGetFormattedAgencyPhoneWith11Digits() {
        Test.startTest();
        String formattedPhone = RI_ProposalVisualForcePageHelper.getFormattedAgencyPhone('11234567890');
        Test.stopTest();

        System.assertEquals(
            '+1 (123) 456-7890',
            formattedPhone,
            '11-digit number starting with 1 should strip the leading digit and format correctly.'
        );
    }

    @isTest
    static void testGetFormattedAgencyPhoneShortFallback() {
        Test.startTest();
        String formattedPhone = RI_ProposalVisualForcePageHelper.getFormattedAgencyPhone('12345');
        Test.stopTest();

        System.assert(
            formattedPhone.startsWith('+1'),
            'Short phone number fallback should start with \'+1\'; got: ' + formattedPhone
        );
    }
}
