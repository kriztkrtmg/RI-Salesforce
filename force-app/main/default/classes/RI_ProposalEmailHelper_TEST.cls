/**
 * @description Test class for RI_ProposalEmailHelper
 *
 * Scenarios covered:
 *  - generateEmailPreview: valid input with correct Map<String, List<String>> policiesAndProposals signature
 *  - generateEmailPreview: all-null inputs returns null (guard clause)
 *  - generateEmailPreview: empty policiesAndProposals map returns null (guard clause)
 *  - generateEmailPreview: null selectedProposals with valid map returns null (guard clause)
 *  - generateEmailPreview: null contactId with valid map and proposals returns null (guard clause)
 *  - getDocumentDownloadUrl: valid docId with org settings returns non-null URL with expected base
 */
@IsTest
private class RI_ProposalEmailHelper_TEST {
    @testSetup
    static void setupTestData() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        Account carrier = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrier;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert testPolicy;

        List<Proposed_Carrier__c> proposals = new List<Proposed_Carrier__c>();
        for (Integer i = 0; i < 3; i++) {
            proposals.add(
                new Proposed_Carrier__c(
                    Carrier_Name__c = carrier.Id,
                    Premium__c = 100 * i,
                    Policy__c = testPolicy.Id,
                    Comments__c = 'Test comments'
                )
            );
        }
        insert proposals;

        List<Proposed_Coverage__c> coverages = new List<Proposed_Coverage__c>();
        for (Proposed_Carrier__c proposal : proposals) {
            coverages.add(
                new Proposed_Coverage__c(
                    Proposed_Carrier__c = proposal.Id,
                    Coverage_Value__c = String.valueOf(1000),
                    Coverage_Type__c = 'Dwelling Limit'
                )
            );
        }
        insert coverages;

        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(Renegade_Base_URL__c = 'https://example.com');
        insert settings;

        RI_Crypto_Key__c cryptoSetting = new RI_Crypto_Key__c();
        cryptoSetting.Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=';
        insert cryptoSetting;
    }

    /**
     * @description Verifies that generateEmailPreview returns a non-null EmailMessage when all required
     * inputs are provided using the current Map&lt;String, List&lt;String&gt;&gt; policiesAndProposals
     * signature. The method renders an email template; if no template is present in the test
     * org the body will be null but the EmailMessage wrapper itself must be non-null.
     */
    @IsTest
    static void testGenerateEmailPreviewValidInput() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Proposed_Carrier__c testProposal = [
            SELECT Id, Name, Carrier_Name__c, Carrier_Name__r.Name, Premium__c, Comments__c
            FROM Proposed_Carrier__c
            LIMIT 1
        ];

        List<Map<String, String>> selectedProposals = new List<Map<String, String>>{
            new Map<String, String>{
                'CarrierName' => testProposal.Carrier_Name__r.Name,
                'Premium__c' => String.valueOf(1000),
                'Id' => testProposal.Id
            }
        };

        // New signature: Map<String, List<String>> policiesAndProposals
        Map<String, List<String>> policiesAndProposals = new Map<String, List<String>>{
            testPolicy.Id => new List<String>{ testProposal.Id }
        };

        Id contactId = testContact.Id;

        List<Map<String, String>> additionalParams = new List<Map<String, String>>{
            new Map<String, String>{
                'introductoryComment' => 'Custom intro text',
                'recommendationText' => 'Custom recommendation text'
            }
        };

        Map<String, List<String>> docIds = new Map<String, List<String>>{
            testProposal.Id => new List<String>{ 'doc1', 'doc2' }
        };

        Test.startTest();
        RI_ProposalEmailHelper.EmailMessage result = RI_ProposalEmailHelper.generateEmailPreview(
            selectedProposals,
            additionalParams,
            policiesAndProposals,
            contactId,
            docIds
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'EmailMessage should not be null when all valid inputs are provided');
    }

    /**
     * @description Verifies the null-guard: all five parameters null returns null without throwing.
     */
    @IsTest
    static void testGenerateEmailPreviewInvalidInput() {
        Test.startTest();
        RI_ProposalEmailHelper.EmailMessage result = RI_ProposalEmailHelper.generateEmailPreview(
            null,
            null,
            null,
            null,
            null
        );
        Test.stopTest();

        System.assertEquals(null, result, 'EmailMessage should be null for invalid inputs');
    }

    /**
     * @description Verifies that an empty (non-null) policiesAndProposals map triggers the guard clause
     * and returns null — confirming the isEmpty() check is exercised in addition to the
     * null check.
     */
    @IsTest
    static void testGenerateEmailPreviewEmptyPoliciesMap() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        Proposed_Carrier__c testProposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        List<Map<String, String>> selectedProposals = new List<Map<String, String>>{
            new Map<String, String>{ 'Id' => testProposal.Id }
        };

        // An empty map — the guard clause checks isEmpty() in addition to null
        Map<String, List<String>> emptyPoliciesAndProposals = new Map<String, List<String>>();

        Test.startTest();
        RI_ProposalEmailHelper.EmailMessage result = RI_ProposalEmailHelper.generateEmailPreview(
            selectedProposals,
            null,
            emptyPoliciesAndProposals,
            testContact.Id,
            null
        );
        Test.stopTest();

        System.assertEquals(null, result, 'EmailMessage should be null when policiesAndProposals is empty');
    }

    /**
     * @description Verifies that a null selectedProposals list (with an otherwise valid map and contactId)
     * triggers the guard clause and returns null.
     */
    @IsTest
    static void testGenerateEmailPreviewNullSelectedProposals() {
        Contact testContact = [SELECT Id FROM Contact LIMIT 1];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Proposed_Carrier__c testProposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        Map<String, List<String>> policiesAndProposals = new Map<String, List<String>>{
            testPolicy.Id => new List<String>{ testProposal.Id }
        };

        Test.startTest();
        RI_ProposalEmailHelper.EmailMessage result = RI_ProposalEmailHelper.generateEmailPreview(
            null,
            null,
            policiesAndProposals,
            testContact.Id,
            null
        );
        Test.stopTest();

        System.assertEquals(null, result, 'EmailMessage should be null when selectedProposals is null');
    }

    /**
     * @description Verifies that a null contactId (with a valid selectedProposals list and
     * policiesAndProposals map) triggers the guard clause and returns null.
     */
    @IsTest
    static void testGenerateEmailPreviewNullContactId() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Proposed_Carrier__c testProposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        List<Map<String, String>> selectedProposals = new List<Map<String, String>>{
            new Map<String, String>{ 'Id' => testProposal.Id }
        };

        Map<String, List<String>> policiesAndProposals = new Map<String, List<String>>{
            testPolicy.Id => new List<String>{ testProposal.Id }
        };

        Test.startTest();
        RI_ProposalEmailHelper.EmailMessage result = RI_ProposalEmailHelper.generateEmailPreview(
            selectedProposals,
            null,
            policiesAndProposals,
            null, // null contactId — should trigger guard
            null
        );
        Test.stopTest();

        System.assertEquals(null, result, 'EmailMessage should be null when contactId is null');
    }

    /**
     * @description Verifies that getDocumentDownloadUrl produces a non-null URL string containing both the
     * configured base URL and the expected Synergy download path when the custom settings
     * records are present. The encryption of 'someDocId' will vary but the URL structure
     * must match the documented contract.
     */
    @IsTest
    static void testGetDocumentDownloadUrl() {
        // Renegade_Org_Settings__c (base URL 'https://example.com') and RI_Crypto_Key__c
        // are inserted in testSetup — both are required by getDocumentDownloadUrl.
        Test.startTest();
        String downloadUrl = RI_ProposalEmailHelper.getDocumentDownloadUrl('someDocId');
        Test.stopTest();

        System.assertNotEquals(null, downloadUrl, 'Download URL should not be null');
        System.assert(
            downloadUrl.startsWith('https://example.com'),
            'URL should start with the configured base URL; got: ' + downloadUrl
        );
        System.assert(
            downloadUrl.contains('/synergy/api/v1/public/files/download?encryptedDocId='),
            'URL should contain the expected Synergy download path segment'
        );
    }
}
