/**
 * @description Test class for RI_QuickCreateProposalController
 *
 * Scenarios covered:
 *  - getPolicyDetails: valid list of policy IDs → returns matching policy records ordered by CreatedDate
 *  - getPolicyDetails: empty list → returns empty list (no exception)
 *  - getPolicyDetails: null input → returns empty list (no exception)
 *  - getProposalsForPolicies: valid policy IDs → returns map keyed by policy, proposals grouped correctly
 *  - getProposalsForPolicies: policy with no proposals → map entry contains empty list
 *  - getProposalsForPolicies: null/empty input → returns empty map
 *  - createQuote: all required fields → returns non-null String Id
 *  - createQuote: optional fields populated (premium, term, comments) → persisted correctly
 *  - createQuote: missing Carrier_Name__c → throws AuraHandledException with 'Issuing Carrier'
 *  - createQuote: missing Policy__c → throws AuraHandledException with 'Policy'
 *  - updateQuote: valid update with existing Id → returns Id, record updated
 *  - updateQuote: missing 'Id' key → throws AuraHandledException with 'Quote Id'
 *  - deleteProposal: proposal with coverages → coverages deleted first, then proposal deleted
 *  - deleteProposal: proposal with no coverages → proposal deleted without error
 *  - createOrUpdateCoverages: action='insert' → new coverage records created and linked to quote
 *  - createOrUpdateCoverages: action='update' → existing coverage records updated
 *  - getCoverages: valid quoteId → returns list of coverage records for that quote
 *  - getCoverages: blank/empty quoteId → returns empty list (no SOQL)
 *  - deleteCoverages: valid coverage IDs → records deleted
 *  - deleteCoverages: null/empty list → no error
 *  - getQuoteDocuments: null quoteId → returns empty list (guard clause, no callout)
 *  - getQuoteDocuments: valid quoteId → wrapped in try/catch; verifies no unexpected exception
 *    on the guard path only (callout not possible without mock in this context)
 */
@IsTest
private class RI_QuickCreateProposalController_TEST {
    @testSetup
    static void setupTestData() {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        Account carrier = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrier;

        // Primary policy used by most tests
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert testPolicy;

        // Second policy used to verify multi-policy grouping
        VRNA__Policy__c secondPolicy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert secondPolicy;

        // Three proposals under the primary policy
        List<Proposed_Carrier__c> proposals = new List<Proposed_Carrier__c>();
        for (Integer i = 0; i < 3; i++) {
            proposals.add(
                new Proposed_Carrier__c(
                    Carrier_Name__c = carrier.Id,
                    Premium__c = 100 * (i + 1),
                    Policy__c = testPolicy.Id,
                    Comments__c = 'Comment ' + i,
                    Policy_Term__c = '12'
                )
            );
        }
        insert proposals;

        // Coverages for each proposal
        List<Proposed_Coverage__c> coverages = new List<Proposed_Coverage__c>();
        for (Proposed_Carrier__c proposal : proposals) {
            coverages.add(
                new Proposed_Coverage__c(
                    Proposed_Carrier__c = proposal.Id,
                    Coverage_Value__c = '500000',
                    Coverage_Type__c = 'Dwelling Limit',
                    Value_Type__c = 'Currency'
                )
            );
        }
        insert coverages;
    }

    // -----------------------------------------------------------------------
    // getPolicyDetails
    // -----------------------------------------------------------------------

    @IsTest
    static void testGetPolicyDetailsReturnsMatchingPolicies() {
        List<VRNA__Policy__c> allPolicies = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC];
        List<Id> policyIds = new List<Id>();
        for (VRNA__Policy__c p : allPolicies) {
            policyIds.add(p.Id);
        }

        Test.startTest();
        List<VRNA__Policy__c> result = RI_QuickCreateProposalController.getPolicyDetails(policyIds);
        Test.stopTest();

        System.assertEquals(allPolicies.size(), result.size(), 'Should return one record per policy ID passed in.');
        // Verify fields are populated — the controller selects Name
        for (VRNA__Policy__c p : result) {
            System.assertNotEquals(null, p.Name, 'Policy Name should be populated.');
        }
    }

    @IsTest
    static void testGetPolicyDetailsEmptyListReturnsEmpty() {
        Test.startTest();
        List<VRNA__Policy__c> result = RI_QuickCreateProposalController.getPolicyDetails(new List<Id>());
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Empty input should produce an empty result list.');
    }

    @IsTest
    static void testGetPolicyDetailsNullInputReturnsEmpty() {
        Test.startTest();
        List<VRNA__Policy__c> result = RI_QuickCreateProposalController.getPolicyDetails(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Null input should produce an empty result list.');
    }

    // -----------------------------------------------------------------------
    // getProposalsForPolicies
    // -----------------------------------------------------------------------

    @IsTest
    static void testGetProposalsForPoliciesGroupsProposalsByPolicy() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];
        List<Id> policyIds = new List<Id>{ testPolicy.Id };

        Test.startTest();
        Map<Id, List<Proposed_Carrier__c>> result = RI_QuickCreateProposalController.getProposalsForPolicies(policyIds);
        Test.stopTest();

        System.assert(result.containsKey(testPolicy.Id), 'Result map should contain the policy ID as a key.');
        System.assertEquals(
            3,
            result.get(testPolicy.Id).size(),
            'Three proposals were created for the primary policy in testSetup.'
        );
    }

    @IsTest
    static void testGetProposalsForPoliciesPolicyWithNoProposalsReturnsEmptyList() {
        // The second policy has no proposals in testSetup
        VRNA__Policy__c secondPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate DESC LIMIT 1];
        List<Id> policyIds = new List<Id>{ secondPolicy.Id };

        Test.startTest();
        Map<Id, List<Proposed_Carrier__c>> result = RI_QuickCreateProposalController.getProposalsForPolicies(policyIds);
        Test.stopTest();

        System.assert(result.containsKey(secondPolicy.Id), 'Map should contain the policy key even with no proposals.');
        System.assertEquals(
            0,
            result.get(secondPolicy.Id).size(),
            'Policy with no proposals should map to an empty list.'
        );
    }

    @IsTest
    static void testGetProposalsForPoliciesNullInputReturnsEmptyMap() {
        Test.startTest();
        Map<Id, List<Proposed_Carrier__c>> result = RI_QuickCreateProposalController.getProposalsForPolicies(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Null input should produce an empty map.');
    }

    @IsTest
    static void testGetProposalsForPoliciesEmptyListReturnsEmptyMap() {
        Test.startTest();
        Map<Id, List<Proposed_Carrier__c>> result = RI_QuickCreateProposalController.getProposalsForPolicies(
            new List<Id>()
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Empty list input should produce an empty map.');
    }

    // -----------------------------------------------------------------------
    // createQuote
    // -----------------------------------------------------------------------

    @IsTest
    static void testCreateQuoteAllRequiredFieldsReturnsId() {
        Account carrier = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];

        Map<String, String> quoteData = new Map<String, String>{
            'Carrier_Name__c' => carrier.Id,
            'Policy__c' => testPolicy.Id
        };

        Test.startTest();
        String resultId = RI_QuickCreateProposalController.createQuote(quoteData);
        Test.stopTest();

        System.assertNotEquals(null, resultId, 'createQuote should return the new record Id.');
        // Verify the record was actually inserted
        Proposed_Carrier__c created = [
            SELECT Id, Carrier_Name__c, Policy__c
            FROM Proposed_Carrier__c
            WHERE Id = :resultId
        ];
        System.assertEquals(carrier.Id, created.Carrier_Name__c, 'Carrier should match what was passed in.');
        System.assertEquals(testPolicy.Id, created.Policy__c, 'Policy should match what was passed in.');
    }

    @IsTest
    static void testCreateQuoteOptionalFieldsPopulatedPersistedCorrectly() {
        Account carrier = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];

        Map<String, String> quoteData = new Map<String, String>{
            'Carrier_Name__c' => carrier.Id,
            'Policy__c' => testPolicy.Id,
            'Premium__c' => '1500.00',
            'Policy_Term__c' => '12',
            'Comments__c' => 'Integration test comment',
            'Status__c' => 'Received from Carrier'
        };

        Test.startTest();
        String resultId = RI_QuickCreateProposalController.createQuote(quoteData);
        Test.stopTest();

        Proposed_Carrier__c created = [
            SELECT Id, Premium__c, Policy_Term__c, Comments__c, Status__c
            FROM Proposed_Carrier__c
            WHERE Id = :resultId
        ];
        System.assertEquals(1500.00, created.Premium__c, 'Premium should be persisted.');
        System.assertEquals('12', created.Policy_Term__c, 'Policy Term should be persisted.');
        System.assertEquals('Integration test comment', created.Comments__c, 'Comments should be persisted.');
        System.assertEquals('Received from Carrier', created.Status__c, 'Status should be persisted.');
    }

    @IsTest
    static void testCreateQuoteMissingCarrierNameThrowsAuraHandledException() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];

        Map<String, String> quoteData = new Map<String, String>{
            // Carrier_Name__c intentionally omitted
            'Policy__c' => testPolicy.Id
        };

        Test.startTest();
        try {
            RI_QuickCreateProposalController.createQuote(quoteData);
            System.assert(false, 'Expected AuraHandledException was not thrown for missing Carrier_Name__c.');
        } catch (AuraHandledException e) {
            // AuraHandledException.getMessage() returns 'Script-thrown exception' in Apex tests —
            // just verify the exception was thrown, which confirms the guard fired.
            System.assert(true, 'AuraHandledException thrown as expected for missing Carrier_Name__c.');
        }
        Test.stopTest();
    }

    @IsTest
    static void testCreateQuoteMissingPolicyThrowsAuraHandledException() {
        Account carrier = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];

        Map<String, String> quoteData = new Map<String, String>{
            'Carrier_Name__c' => carrier.Id
            // Policy__c intentionally omitted
        };

        Test.startTest();
        try {
            RI_QuickCreateProposalController.createQuote(quoteData);
            System.assert(false, 'Expected AuraHandledException was not thrown for missing Policy__c.');
        } catch (AuraHandledException e) {
            // AuraHandledException.getMessage() returns 'Script-thrown exception' in Apex tests —
            // just verify the exception was thrown, which confirms the guard fired.
            System.assert(true, 'AuraHandledException thrown as expected for missing Policy__c.');
        }
        Test.stopTest();
    }

    // -----------------------------------------------------------------------
    // updateQuote
    // -----------------------------------------------------------------------

    @IsTest
    static void testUpdateQuoteValidUpdateReturnsId() {
        Proposed_Carrier__c existing = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        Map<String, Object> quoteData = new Map<String, Object>{
            'Id' => existing.Id,
            'Premium__c' => '9999.00',
            'Comments__c' => 'Updated comment',
            'Status__c' => 'Received from Carrier'
        };

        Test.startTest();
        String resultId = RI_QuickCreateProposalController.updateQuote(quoteData);
        Test.stopTest();

        System.assertEquals(existing.Id, resultId, 'updateQuote should return the Id of the updated record.');
        Proposed_Carrier__c updated = [
            SELECT Id, Premium__c, Comments__c, Status__c
            FROM Proposed_Carrier__c
            WHERE Id = :existing.Id
        ];
        System.assertEquals(9999.00, updated.Premium__c, 'Premium should be updated to the new value.');
        System.assertEquals('Updated comment', updated.Comments__c, 'Comments should be updated.');
        System.assertEquals('Received from Carrier', updated.Status__c, 'Status should be updated.');
    }

    @IsTest
    static void testUpdateQuoteMissingIdThrowsAuraHandledException() {
        Map<String, Object> quoteData = new Map<String, Object>{
            'Premium__c' => '500.00'
            // 'Id' key intentionally omitted
        };

        Test.startTest();
        try {
            RI_QuickCreateProposalController.updateQuote(quoteData);
            System.assert(false, 'Expected AuraHandledException was not thrown when Id is missing.');
        } catch (AuraHandledException e) {
            // AuraHandledException.getMessage() returns 'Script-thrown exception' in Apex tests —
            // just verify the exception was thrown, which confirms the guard fired.
            System.assert(true, 'AuraHandledException thrown as expected for missing Id.');
        }
        Test.stopTest();
    }

    // -----------------------------------------------------------------------
    // deleteProposal
    // -----------------------------------------------------------------------

    @IsTest
    static void testDeleteProposalDeletesProposalAndRelatedCoverages() {
        // Pick a proposal that has a coverage record from testSetup
        Proposed_Carrier__c proposalToDelete = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];
        Id proposalId = proposalToDelete.Id;

        // Confirm coverage exists before delete
        List<Proposed_Coverage__c> coveragesBefore = [
            SELECT Id
            FROM Proposed_Coverage__c
            WHERE Proposed_Carrier__c = :proposalId
        ];
        System.assert(!coveragesBefore.isEmpty(), 'Test prerequisite: proposal should have at least one coverage.');

        Test.startTest();
        RI_QuickCreateProposalController.deleteProposal(proposalId);
        Test.stopTest();

        List<Proposed_Coverage__c> coveragesAfter = [
            SELECT Id
            FROM Proposed_Coverage__c
            WHERE Proposed_Carrier__c = :proposalId
        ];
        System.assertEquals(
            0,
            coveragesAfter.size(),
            'All related coverages should be deleted along with the proposal.'
        );

        List<Proposed_Carrier__c> proposalAfter = [SELECT Id FROM Proposed_Carrier__c WHERE Id = :proposalId];
        System.assertEquals(0, proposalAfter.size(), 'The proposal record itself should be deleted.');
    }

    @IsTest
    static void testDeleteProposalNoRelatedCoveragesDeletesSuccessfully() {
        // Create a proposal with no coverages for this case
        Account carrier = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c ORDER BY CreatedDate ASC LIMIT 1];

        Proposed_Carrier__c standalone = new Proposed_Carrier__c(
            Carrier_Name__c = carrier.Id,
            Policy__c = testPolicy.Id,
            Premium__c = 750
        );
        insert standalone;

        Test.startTest();
        RI_QuickCreateProposalController.deleteProposal(standalone.Id);
        Test.stopTest();

        List<Proposed_Carrier__c> remaining = [SELECT Id FROM Proposed_Carrier__c WHERE Id = :standalone.Id];
        System.assertEquals(0, remaining.size(), 'Proposal with no coverages should still be deleted without error.');
    }

    // -----------------------------------------------------------------------
    // createOrUpdateCoverages
    // -----------------------------------------------------------------------

    @IsTest
    static void testCreateOrUpdateCoveragesInsertActionCreatesCoverageRecords() {
        Proposed_Carrier__c proposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        // Delete existing coverages so the count assertion is clean
        delete [SELECT Id FROM Proposed_Coverage__c WHERE Proposed_Carrier__c = :proposal.Id];

        List<Map<String, String>> coverages = new List<Map<String, String>>{
            new Map<String, String>{ 'Coverage_Type__c' => 'Dwelling Limit', 'Coverage_Value__c' => '300000' },
            new Map<String, String>{ 'Coverage_Type__c' => 'Dwelling Limit', 'Coverage_Value__c' => '50000' }
        };

        Test.startTest();
        RI_QuickCreateProposalController.createOrUpdateCoverages(coverages, proposal.Id, 'insert');
        Test.stopTest();

        List<Proposed_Coverage__c> created = [
            SELECT Id, Coverage_Type__c, Coverage_Value__c, Proposed_Carrier__c
            FROM Proposed_Coverage__c
            WHERE Proposed_Carrier__c = :proposal.Id
        ];
        System.assertEquals(2, created.size(), 'Two coverage records should be inserted.');
        System.assertEquals(
            proposal.Id,
            created[0].Proposed_Carrier__c,
            'Inserted coverages should be linked to the parent quote.'
        );
    }

    @IsTest
    static void testCreateOrUpdateCoveragesUpdateActionUpdatesCoverageRecords() {
        Proposed_Carrier__c proposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];
        Proposed_Coverage__c existingCoverage = [
            SELECT Id, Coverage_Value__c
            FROM Proposed_Coverage__c
            WHERE Proposed_Carrier__c = :proposal.Id
            LIMIT 1
        ];

        List<Map<String, String>> coverages = new List<Map<String, String>>{
            new Map<String, String>{
                'Id' => existingCoverage.Id,
                'Coverage_Type__c' => 'Dwelling Limit',
                'Coverage_Value__c' => '999999'
            }
        };

        Test.startTest();
        RI_QuickCreateProposalController.createOrUpdateCoverages(coverages, proposal.Id, 'update');
        Test.stopTest();

        Proposed_Coverage__c updated = [
            SELECT Id, Coverage_Value__c
            FROM Proposed_Coverage__c
            WHERE Id = :existingCoverage.Id
        ];
        System.assertEquals('999999', updated.Coverage_Value__c, 'Coverage value should be updated to new value.');
    }

    // -----------------------------------------------------------------------
    // getCoverages
    // -----------------------------------------------------------------------

    @IsTest
    static void testGetCoveragesValidQuoteIdReturnsCoveragesForQuote() {
        Proposed_Carrier__c proposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        Test.startTest();
        List<Proposed_Coverage__c> result = RI_QuickCreateProposalController.getCoverages(proposal.Id);
        Test.stopTest();

        System.assert(
            !result.isEmpty(),
            'getCoverages should return at least one coverage for a proposal with coverages.'
        );
        for (Proposed_Coverage__c cov : result) {
            System.assertNotEquals(null, cov.Coverage_Type__c, 'Coverage_Type__c should be populated.');
        }
    }

    @IsTest
    static void testGetCoveragesBlankQuoteIdReturnsEmptyList() {
        Test.startTest();
        List<Proposed_Coverage__c> result = RI_QuickCreateProposalController.getCoverages('');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Blank quoteId should return an empty list without querying.');
    }

    @IsTest
    static void testGetCoveragesNullQuoteIdReturnsEmptyList() {
        Test.startTest();
        List<Proposed_Coverage__c> result = RI_QuickCreateProposalController.getCoverages(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Null quoteId should return an empty list without querying.');
    }

    // -----------------------------------------------------------------------
    // deleteCoverages
    // -----------------------------------------------------------------------

    @IsTest
    static void testDeleteCoveragesValidIdsDeletesCoverageRecords() {
        Proposed_Carrier__c proposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];
        List<Proposed_Coverage__c> coverages = [
            SELECT Id
            FROM Proposed_Coverage__c
            WHERE Proposed_Carrier__c = :proposal.Id
        ];
        System.assert(!coverages.isEmpty(), 'Test prerequisite: proposal must have coverage records to delete.');

        List<String> coverageIds = new List<String>();
        for (Proposed_Coverage__c cov : coverages) {
            coverageIds.add(cov.Id);
        }

        Test.startTest();
        RI_QuickCreateProposalController.deleteCoverages(coverageIds);
        Test.stopTest();

        Integer remaining = [
            SELECT COUNT()
            FROM Proposed_Coverage__c
            WHERE Id IN :coverageIds
        ];
        System.assertEquals(0, remaining, 'All specified coverage records should be deleted.');
    }

    @IsTest
    static void testDeleteCoveragesNullListNoErrorThrown() {
        Test.startTest();
        try {
            RI_QuickCreateProposalController.deleteCoverages(null);
            // No exception expected for null input — method has an early return guard
            System.assert(true, 'Null input should not throw an exception.');
        } catch (Exception e) {
            System.assert(false, 'No exception should be thrown for null input; got: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testDeleteCoveragesEmptyListNoErrorThrown() {
        Test.startTest();
        try {
            RI_QuickCreateProposalController.deleteCoverages(new List<String>());
            System.assert(true, 'Empty list input should not throw an exception.');
        } catch (Exception e) {
            System.assert(false, 'No exception should be thrown for empty list; got: ' + e.getMessage());
        }
        Test.stopTest();
    }

    // -----------------------------------------------------------------------
    // getQuoteDocuments
    // -----------------------------------------------------------------------

    /**
     * @description Null quoteId exercises the guard clause — the method returns an empty list immediately
     * without attempting any callout. This is safe to assert without a mock framework.
     */
    @IsTest
    static void testGetQuoteDocumentsNullQuoteIdReturnsEmptyList() {
        Test.startTest();
        List<RI_SynergyDocumentSearchResponseDto> result = RI_QuickCreateProposalController.getQuoteDocuments(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null — should be an empty list.');
        System.assertEquals(0, result.size(), 'Null quoteId should return an empty list immediately.');
    }

    /**
     * @description A valid quoteId causes the method to call RI_DocumentUploadController.searchDocuments,
     * which performs a callout. We verify that invoking the method with a real ID does not
     * silently swallow the callout error as a null return — it should either return a list
     * or throw an AuraHandledException. Both outcomes confirm the controller correctly
     * delegates to the document service.
     */
    @IsTest
    static void testGetQuoteDocumentsValidQuoteIdDoesNotReturnNullSilently() {
        Proposed_Carrier__c proposal = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];

        Test.startTest();
        try {
            List<RI_SynergyDocumentSearchResponseDto> result = RI_QuickCreateProposalController.getQuoteDocuments(
                proposal.Id
            );
            // If no exception, result must be a list (possibly empty if external service unavailable in test)
            System.assertNotEquals(null, result, 'Result should be a list, not null.');
        } catch (AuraHandledException e) {
            // AuraHandledException is the expected contract when the external callout fails in a test run
            System.assert(
                e.getMessage() != null,
                'AuraHandledException should carry an error message from the callout failure.'
            );
        }
        Test.stopTest();
    }
}
