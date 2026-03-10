@isTest
public class RI_ProposalVisualForcePageHelper_TEST {

    // Test Setup Method
    @testSetup
    static void setupTestData() {

        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        Account carrier = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrier;

        // Create a Policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert testPolicy;

        Contact contact = [SELECT Id FROM Contact WHERE AccountId = :account.Id LIMIT 1];

        // Create Proposals
        List<Proposed_Carrier__c> proposals = new List<Proposed_Carrier__c>();
        for (Integer i = 0; i < 3; i++) {
            proposals.add(new Proposed_Carrier__c(
                Carrier_Name__c = carrier.Id,
                Premium__c = 100 * i
            ));
        }
        insert proposals;

        // Create Coverages
        List<Proposed_Coverage__c> coverages = new List<Proposed_Coverage__c>();
        for (Proposed_Carrier__c proposal : proposals) {
            coverages.add(new Proposed_Coverage__c(
                Proposed_Carrier__c = proposal.Id,
                Coverage_Value__c = String.valueOf(1000),
                Coverage_Type__c = 'Dwelling Limit'
            ));
        }
        insert coverages;
    }

    @isTest
    static void testInitializeParametersFailure() {
        Test.startTest();
        ApexPages.currentPage().getParameters().put('contactId', null);
        ApexPages.currentPage().getParameters().put('policyId', null);
        ApexPages.currentPage().getParameters().put('proposalIds', null);

        RI_ProposalVisualForcePageHelper helper = new RI_ProposalVisualForcePageHelper();

        System.assertEquals(null, helper.contact, 'Contact should be null.');
        System.assertEquals(null, helper.policy, 'Policy should be null.');
        Test.stopTest();
    }

 
    @isTest
    static void testGeneratePagePreviewSuccess() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Proposed_Carrier__c testProposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        List<Map<String, String>> selectedProposals = new List<Map<String, String>>();
        selectedProposals.add(new Map<String, String>{'Id' => testProposal.Id});

        // Mocking the PageContentUtility response
        Test.startTest();
        String preview = RI_ProposalVisualForcePageHelper.generatePagePreview(
            selectedProposals, 
            new List<Map<String, String>>(), 
            testPolicy.Id, 
            testContact.Id, 
            new Map<String, List<String>>(),
            new List<String>()
        );
        Test.stopTest();

        System.assertNotEquals(null, preview, 'Preview should be generated.');
    }

    @isTest
    static void testGeneratePagePreviewFailure() {
        Test.startTest();
        String preview = RI_ProposalVisualForcePageHelper.generatePagePreview(
            null, null, null, null, null,null
        );
        Test.stopTest();

        System.assertEquals(null, preview, 'Preview should be null due to invalid input.');
    }

    @isTest
    static void getFormattedAgencyPhoneTest() {
        Test.startTest();
        String formattedPhone = RI_ProposalVisualForcePageHelper.getFormattedAgencyPhone('1234567890');
        Test.stopTest();
        System.assertEquals('+1 (123) 456-7890', formattedPhone, 'Phone number should be formatted correctly.');
    }

    @isTest
    static void testGenerateHtmlContentForProposalPages() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        List<Proposed_Carrier__c> testProposals = [SELECT Id FROM Proposed_Carrier__c];

        List<String> proposalIds = new List<String>();
        for (Proposed_Carrier__c p : testProposals) {
            proposalIds.add(p.Id);
        }

        // Single-policy map
        Map<String, List<String>> policiesAndProposals = new Map<String, List<String>>();
        policiesAndProposals.put(testPolicy.Id, proposalIds);

        Test.startTest();
        Map<String, String> result = RI_ProposalVisualForcePageHelper.generateHtmlContentForProposalPages(
            policiesAndProposals,
            testContact.Id
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null.');
        System.assert(result.containsKey('pageName'), 'Should contain mock test key.');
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
}