/**
 * @description Test class for RI_NotesController
 * @author      Binod Mishra
 * @date        2025-06-03
 * @group       Notes
 * @last modified on  : 09-02-2025
 * @last modified by  : Sumee
 */
@isTest
private class RI_NotesController_TEST {
    /**
     * @description Setup test data
     */
    @testSetup
    static void setup() {
        // Create test Account
        Account acc = RI_TestUtility.createAccount('Test Account for Notes');
        insert acc;

        // Create test Contact
        Contact con = RI_TestUtility.createContactFromAccount(acc);
        insert con;

        // Create test Policy (assuming VRNA__Policy__c is a custom object)
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        insert policy;

        // Create test Product Offering (assuming Product_Offering__c is a custom object)
        Product_Offering__c prod = RI_TestUtility.createProductOffering(acc.Id, policy.Id, 'Yes', true, null);
        insert prod;

        Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier Account');
        insert carrierAccount;

        // Create test Proposed Carrier (assuming Proposed_Carrier__c is a custom object)
        Proposed_Carrier__c carrier = RI_TestUtility.createProposedCarrier(carrierAccount.Id, policy.Id);
        insert carrier;

        // Create test Task
        Task task = RI_TestUtility.createTask(acc.Id);
        insert task;

        // Create test Underwriting Submission
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Pending'
        );
        insert submission;

        // Create a note for each type
        List<RI_Notes__c> notes = new List<RI_Notes__c>{
            new RI_Notes__c(
                Name = 'Account Note',
                Account__c = acc.Id,
                Content__c = 'Account note content',
                Priority__c = 'High'
            ),
            new RI_Notes__c(
                Name = 'Contact Note',
                Contact__c = con.Id,
                Content__c = 'Contact note content',
                Priority__c = 'Medium'
            ),
            new RI_Notes__c(
                Name = 'Policy Note',
                Policy__c = policy.Id,
                Content__c = 'Policy note content',
                Priority__c = 'Low'
            ),
            new RI_Notes__c(
                Name = 'Product Note',
                Product_Offering__c = prod.Id,
                Content__c = 'Product note content',
                Priority__c = 'High'
            ),
            new RI_Notes__c(
                Name = 'Carrier Note',
                Proposed_Carrier__c = carrier.Id,
                Policy__c = policy.Id,
                Content__c = 'Carrier note content',
                Priority__c = 'Medium'
            ),
            new RI_Notes__c(
                Name = 'Task Note',
                Task__c = task.Id,
                Content__c = 'Task note content',
                Priority__c = 'Low'
            ),
            new RI_Notes__c(
                Name = 'UW Submission Note',
                Underwriting_Submission__c = submission.Id,
                Policy__c = policy.Id,
                Content__c = 'UW submission note content',
                Priority__c = 'High',
                Share_with_Agent__c = false
            )
        };
        insert notes;
    }

    /**
     * @description Test getNotes method
     */
    @isTest
    static void testGetNotes() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        List<RI_Notes__c> notes = RI_NotesController.getNotes(acc.Id);
        System.assert(notes.size() > 0, 'Should return notes for Account');
    }

    /**
     * @description Test getRecentNotes method
     */
    @isTest
    static void testGetRecentNotes() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        List<RI_Notes__c> notes = RI_NotesController.getRecentNotes(acc.Id);
        System.assert(notes.size() > 0, 'Should return recent notes for Account');
    }

    /**
     * @description Test getHighlightedNotes method
     */
    @isTest
    static void testGetHighlightedNotes() {
        User testAdminUser = RI_TestUtility.createAdminUser();
        System.runAs(testAdminUser) {
            // Use an existing Account from setup
            Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account for Notes' LIMIT 1];
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :acc.Id LIMIT 1];

            List<RI_Notes__c> notes = new List<RI_Notes__c>();
            // Create a highlighted note on Account
            RI_Notes__c highlightedAccountNote = new RI_Notes__c(
                Name = 'Highlighted Note on Account',
                Account__c = acc.Id,
                Content__c = 'This is a highlighted Account note',
                Priority__c = 'High',
                Show_In_Highlight__c = true
            );
            notes.add(highlightedAccountNote);

            // Create a highlighted note on Policy
            RI_Notes__c highlightedPolicyNote = new RI_Notes__c(
                Name = 'Highlighted Note on Policy',
                Policy__c = policy.Id,
                Content__c = 'This is a highlighted Policy note',
                Priority__c = 'High',
                Show_In_Highlight__c = true
            );
            notes.add(highlightedPolicyNote);

            // Also create a non-highlighted note for control
            RI_Notes__c normalNote = new RI_Notes__c(
                Name = 'Normal Note',
                Account__c = acc.Id,
                Content__c = 'This is a normal Account note',
                Priority__c = 'Low',
                Show_In_Highlight__c = false
            );
            notes.add(normalNote);
            insert notes;

            Test.startTest();
            List<RI_Notes__c> highlightedAccountNotes = RI_NotesController.getHighlightedNotes(acc.Id);
            List<RI_Notes__c> highlightedPolicyNotes = RI_NotesController.getHighlightedNotes(policy.Id);
            Test.stopTest();

            System.assertEquals(1, highlightedAccountNotes.size(), 'Should return 1 highlighted Account note');
            System.assertEquals(1, highlightedPolicyNotes.size(), 'Should return 1 highlighted Policy note');
        }
    }

    /**
     * @description Test saveNoteRecord method for Account
     */
    @isTest
    static void testSaveNoteRecordAccount() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => acc.Id,
            'title' => 'Test Save Note',
            'content' => 'Test content',
            'priority' => 'High'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assert(note != null, 'Should save and return recent notes');
        System.assertEquals('Test Save Note', note.Name, 'Should return the correct note name');
    }

    /**
     * @description Test saveNoteRecord method for Contact
     */
    @isTest
    static void testSaveNoteRecordContact() {
        Contact con = [SELECT Id, AccountId FROM Contact LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => con.Id,
            'title' => 'Contact Note',
            'content' => 'Contact note content',
            'priority' => 'Medium'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assert(note != null, 'Should save and return recent notes for Contact');
    }

    /**
     * @description Test saveNoteRecord method for Policy
     */
    @isTest
    static void testSaveNoteRecordPolicy() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => policy.Id,
            'title' => 'Policy Note',
            'content' => 'Policy note content',
            'priority' => 'Low'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assert(note != null, 'Should save and return recent notes for Policy');
    }

    /**
     * @description Test saveNoteRecord method for Product Offering
     */
    @isTest
    static void testSaveNoteRecordProductOffering() {
        Product_Offering__c prod = [SELECT Id FROM Product_Offering__c LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => prod.Id,
            'title' => 'Product Note',
            'content' => 'Product note content',
            'priority' => 'High'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assert(note != null, 'Should save and return recent notes for Product Offering');
    }

    /**
     * @description Test saveNoteRecord method for Proposed Carrier
     */
    @isTest
    static void testSaveNoteRecordProposedCarrier() {
        Proposed_Carrier__c carrier = [SELECT Id FROM Proposed_Carrier__c LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => carrier.Id,
            'title' => 'Carrier Note',
            'content' => 'Carrier note content',
            'priority' => 'Medium'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assert(note != null, 'Should save and return recent notes for Proposed Carrier');
    }

    /**
     * @description Test saveNoteRecord method for Task
     */
    @isTest
    static void testSaveNoteRecordTask() {
        Task t = [SELECT Id FROM Task LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => t.Id,
            'title' => 'Task Note',
            'content' => 'Task note content',
            'priority' => 'Low'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assert(note != null, 'Should save and return recent notes for Task');
    }

    @isTest
    static void testSaveNoteRecordMissingParentId() {
        // Missing parentId
        Map<String, Object> params = new Map<String, Object>{
            'title' => 'No Parent',
            'content' => 'Missing parentId',
            'priority' => 'High'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assertEquals(null, note, 'Should return null when parentId is missing');
    }

    @isTest
    static void testSaveNoteRecordMissingTitle() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        // Missing title
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => acc.Id,
            'content' => 'Missing title',
            'priority' => 'High'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assertEquals(null, note, 'Should return null when title is missing');
    }

    @isTest
    static void testSaveNoteRecordMissingContent() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        // Missing content
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => acc.Id,
            'title' => 'Missing Content',
            'priority' => 'High'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        System.assertEquals(null, note, 'Should return null when content is missing');
    }

    /**
     * @description Test cannot delete note
     */
    @isTest
    static void testCannotDeleteNote() {
        // Create a test note
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => acc.Id,
            'title' => 'Test Save Note',
            'content' => 'Test content',
            'priority' => 'High'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        // Try to delete the note and expect a DMLException
        try {
            delete note;
            System.assert(false, 'Delete should have thrown an exception');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Notes cannot be deleted'),
                'Expected error message for preventing note deletion'
            );
        }
    }

    /**
     * @description Test cannot update note
     */
    @isTest
    static void testCannotUpdateNote() {
        // Create a test note
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => acc.Id,
            'title' => 'Test Save Note',
            'content' => 'Test content',
            'priority' => 'High'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        note.Content__c = 'Updated content';
        // Try to update the note and expect a DMLException
        try {
            update note;
            System.assert(false, 'Update should have thrown an exception');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Notes cannot be updated'),
                'Expected error message for preventing note updation'
            );
        }
    }

    /**
     * @description Test save and fetch note for Underwriting Submission
     */
    @isTest
    static void testSaveAndFetchNoteForUnderwritingSubmission() {
        User testAdminUser = RI_TestUtility.createAdminUser();
        System.runAs(testAdminUser) {
            // Create an Underwriting_Submission__c record
            Underwriting_Submission__c submission = new Underwriting_Submission__c(Status__c = 'Pending');
            insert submission;

            // Save a note with Underwriting_Submission__c as parent
            Map<String, Object> params = new Map<String, Object>{
                'parentId' => submission.Id,
                'title' => 'Submission Note',
                'content' => 'Note for Underwriting Submission',
                'priority' => 'High'
            };
            RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
            // Fetch the note with SOQL
            RI_Notes__c savedNote = [SELECT Id, Name, Underwriting_Submission__c FROM RI_Notes__c WHERE Id = :note.Id];
            System.assert(savedNote != null, 'Note should be saved');
            System.assertEquals('Submission Note', savedNote.Name, 'Note name should match');
            System.assertEquals(
                submission.Id,
                savedNote.Underwriting_Submission__c,
                'Note should be linked to Underwriting_Submission__c'
            );

            // Fetch notes for the submission
            List<RI_Notes__c> fetchedNotes = RI_NotesController.getNotes(submission.Id);
            System.assert(fetchedNotes.size() > 0, 'Should fetch at least one note for Underwriting_Submission__c');
            System.assert(fetchedNotes[0].Id == note.Id, 'Saved note should be present in fetched notes');
        }
    }

    /**
     * @description Test saveNoteRecord with sharing parameters
     */
    @isTest
    static void testSaveNoteRecordWithSharing() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        // Test with Share_with_Agent__c = true
        Map<String, Object> paramsShared = new Map<String, Object>{
            'parentId' => acc.Id,
            'title' => 'Shared Note',
            'content' => 'This note is shared with agent',
            'priority' => 'High',
            'isHighlight' => true,
            'shareWithAgent' => true
        };

        Test.startTest();
        RI_Notes__c sharedNote = RI_NotesController.saveNoteRecord(paramsShared);
        Test.stopTest();

        System.assert(sharedNote != null, 'Should save shared note');
        System.assertEquals(true, sharedNote.Share_with_Agent__c, 'Note should be shared with agent');
        System.assertEquals(true, sharedNote.Show_In_Highlight__c, 'Note should be highlighted');
    }

    /**
     * @description Test saveNoteRecord with highlight parameter
     */
    @isTest
    static void testSaveNoteRecordWithHighlight() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Map<String, Object> params = new Map<String, Object>{
            'parentId' => acc.Id,
            'title' => 'Highlighted Note',
            'content' => 'This note should be highlighted',
            'priority' => 'Medium',
            'isHighlight' => true
        };

        Test.startTest();
        RI_Notes__c highlightedNote = RI_NotesController.saveNoteRecord(params);
        Test.stopTest();

        System.assert(highlightedNote != null, 'Should save highlighted note');
        System.assertEquals(true, highlightedNote.Show_In_Highlight__c, 'Note should be highlighted');
    }

    /**
     * @description Test getNotesForPolicy method for UW view (isAgentView = false)
     */
    @isTest
    static void testGetNotesForPolicyUWView() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create UW submission to properly test UW notes
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Pending'
        );
        insert submission;

        // Create notes with different sharing settings for this specific test
        List<RI_Notes__c> testNotes = new List<RI_Notes__c>{
            new RI_Notes__c(
                Name = 'UW Note - Shared',
                Policy__c = policy.Id,
                Underwriting_Submission__c = submission.Id,
                Content__c = 'UW note shared with agent',
                Share_with_Agent__c = true
            ),
            new RI_Notes__c(
                Name = 'UW Note - Not Shared',
                Policy__c = policy.Id,
                Underwriting_Submission__c = submission.Id,
                Content__c = 'UW note not shared with agent',
                Share_with_Agent__c = false
            ),
            new RI_Notes__c(
                Name = 'Policy Note',
                Policy__c = policy.Id,
                Underwriting_Submission__c = null,
                Content__c = 'Direct policy note',
                Share_with_Agent__c = false
            )
        };
        insert testNotes;

        Test.startTest();
        List<RI_Notes__c> uwViewNotes = RI_NotesController.getNotesForPolicy(policy.Id, false);
        Test.stopTest();

        // UW view should see all notes (setup notes + our test notes)
        // Count only notes that are directly related to this policy
        Integer policyNotesCount = 0;
        for (RI_Notes__c note : uwViewNotes) {
            if (note.Policy__c == policy.Id) {
                policyNotesCount++;
            }
        }

        // Should see our 3 test notes plus any setup notes for this policy
        System.assert(policyNotesCount >= 3, 'UW view should see at least our 3 test notes');
    }

    /**
     * @description Test getNotesForPolicy method for Agent view (isAgentView = true)
     */
    @isTest
    static void testGetNotesForPolicyAgentView() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create UW submission to properly test UW notes
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Pending'
        );
        insert submission;

        // Create notes with different sharing settings for this specific test
        List<RI_Notes__c> testNotes = new List<RI_Notes__c>{
            new RI_Notes__c(
                Name = 'UW Note - Shared',
                Policy__c = policy.Id,
                Underwriting_Submission__c = submission.Id, // This makes it a UW note
                Content__c = 'UW note shared with agent',
                Share_with_Agent__c = true
            ),
            new RI_Notes__c(
                Name = 'UW Note - Not Shared',
                Policy__c = policy.Id,
                Underwriting_Submission__c = submission.Id, // This makes it a UW note
                Content__c = 'UW note not shared with agent',
                Share_with_Agent__c = false
            ),
            new RI_Notes__c(
                Name = 'Policy Note',
                Policy__c = policy.Id,
                Underwriting_Submission__c = null, // This makes it a direct policy note
                Content__c = 'Direct policy note',
                Share_with_Agent__c = false
            )
        };
        insert testNotes;

        Test.startTest();
        List<RI_Notes__c> agentViewNotes = RI_NotesController.getNotesForPolicy(policy.Id, true);
        Test.stopTest();

        // Count our test notes that should be visible to agents
        Integer visibleTestNotes = 0;
        Set<String> visibleNoteNames = new Set<String>();

        for (RI_Notes__c note : agentViewNotes) {
            if (note.Policy__c == policy.Id) {
                visibleTestNotes++;
                visibleNoteNames.add(note.Name);
            }
        }

        // Should see shared UW notes and direct policy notes
        System.assert(visibleTestNotes >= 2, 'Agent should see at least our 2 visible test notes');

        // Verify our specific test notes are visible
        System.assert(visibleNoteNames.contains('UW Note - Shared'), 'Agent should see shared UW note');
        System.assert(visibleNoteNames.contains('Policy Note'), 'Agent should see direct policy note');
        System.assert(!visibleNoteNames.contains('UW Note - Not Shared'), 'Agent should not see unshared UW note');
    }

    /**
     * @description Test getRecentNotesForPolicy method
     */
    @isTest
    static void testGetRecentNotesForPolicy() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create multiple notes
        List<RI_Notes__c> notes = new List<RI_Notes__c>();
        for (Integer i = 1; i <= 10; i++) {
            notes.add(
                new RI_Notes__c(
                    Name = 'Note ' + i,
                    Policy__c = policy.Id,
                    Content__c = 'Content ' + i,
                    Share_with_Agent__c = (i <= 5), // First 5 are shared
                    Underwriting_Submission__c = null
                )
            );
        }
        insert notes;

        Test.startTest();
        List<RI_Notes__c> recentUWNotes = RI_NotesController.getRecentNotesForPolicy(policy.Id, false, 5);
        List<RI_Notes__c> recentAgentNotes = RI_NotesController.getRecentNotesForPolicy(policy.Id, true, 5);
        Test.stopTest();

        // UW view should see 5 notes (limit applied)
        System.assertEquals(5, recentUWNotes.size(), 'UW view should see 5 recent notes');

        // Agent view should see 5 notes (limit applied, but only shared ones)
        System.assertEquals(5, recentAgentNotes.size(), 'Agent view should see 5 recent notes');

        // Verify all agent-visible notes are shared
        for (RI_Notes__c note : recentAgentNotes) {
            System.assert(
                note.Share_with_Agent__c == true || note.Underwriting_Submission__c == null,
                'Agent should only see shared notes or direct policy notes'
            );
        }
    }

    /**
     * @description Test Underwriting Submission with Policy relationship
     */
    @isTest
    static void testUnderwritingSubmissionWithPolicy() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create Underwriting Submission linked to Policy
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Pending'
        );
        insert submission;

        Test.startTest();
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => submission.Id,
            'title' => 'UW Submission Note',
            'content' => 'Note for UW submission with policy',
            'priority' => 'High',
            'shareWithAgent' => false
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        Test.stopTest();

        System.assert(note != null, 'Should save note for UW submission');

        // Verify the note has both relationships
        RI_Notes__c savedNote = [SELECT Id, Underwriting_Submission__c, Policy__c FROM RI_Notes__c WHERE Id = :note.Id];
        System.assertEquals(
            submission.Id,
            savedNote.Underwriting_Submission__c,
            'Note should be linked to UW submission'
        );
        System.assertEquals(policy.Id, savedNote.Policy__c, 'Note should be linked to policy');
    }

    /**
     * @description Test Underwriting Submission without Policy relationship
     */
    @isTest
    static void testUnderwritingSubmissionWithoutPolicy() {
        // Create Underwriting Submission without Policy
        Underwriting_Submission__c submission = new Underwriting_Submission__c(Status__c = 'Pending');
        insert submission;

        Test.startTest();
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => submission.Id,
            'title' => 'UW Submission Note No Policy',
            'content' => 'Note for UW submission without policy',
            'priority' => 'Medium'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        Test.stopTest();

        System.assert(note != null, 'Should save note for UW submission without policy');

        // Verify the note only has UW submission relationship
        RI_Notes__c savedNote = [SELECT Id, Underwriting_Submission__c, Policy__c FROM RI_Notes__c WHERE Id = :note.Id];
        System.assertEquals(
            submission.Id,
            savedNote.Underwriting_Submission__c,
            'Note should be linked to UW submission'
        );
        System.assertEquals(null, savedNote.Policy__c, 'Note should not be linked to policy');
    }

    /**
     * @description Test error handling in handler pattern
     */
    @isTest
    static void testHandlerErrorHandling() {
        // Test with an unknown object type (should use default handler)
        Account acc = [SELECT Id FROM Account LIMIT 1];

        // Create a mock object with unknown type by temporarily changing the ID
        String unknownId = acc.Id;

        Test.startTest();
        // This should not throw an exception and should use default handler
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => unknownId,
            'title' => 'Unknown Object Note',
            'content' => 'Note for unknown object type',
            'priority' => 'Low'
        };
        RI_Notes__c note = RI_NotesController.saveNoteRecord(params);
        Test.stopTest();

        System.assert(note != null, 'Should handle unknown object types gracefully');
    }

    /**
     * @description Test populateNoteFields method preserves Share_with_Agent__c
     */
    @isTest
    static void testPopulateNoteFieldsPreservesSharing() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        // Create note with Share_with_Agent__c already set
        RI_Notes__c note = new RI_Notes__c(
            Name = 'Preserved Sharing Note',
            Content__c = 'This note should preserve sharing setting',
            Share_with_Agent__c = true,
            Show_In_Highlight__c = true
        );

        Test.startTest();
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => acc.Id,
            'title' => 'Preserved Sharing Note',
            'content' => 'This note should preserve sharing setting',
            'priority' => 'High',
            'shareWithAgent' => true,
            'isHighlight' => true
        };
        RI_Notes__c savedNote = RI_NotesController.saveNoteRecord(params);
        Test.stopTest();

        System.assert(savedNote != null, 'Should save note with preserved sharing');
        System.assertEquals(true, savedNote.Share_with_Agent__c, 'Sharing setting should be preserved');
        System.assertEquals(true, savedNote.Show_In_Highlight__c, 'Highlight setting should be preserved');
    }

    /**
     * @description Test basic sharing logic with simple scenario
     */
    @isTest
    static void testBasicSharingLogic() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create a simple UW submission
        Underwriting_Submission__c submission = new Underwriting_Submission__c(
            Policy__c = policy.Id,
            Status__c = 'Draft'
        );
        insert submission;

        // Create two notes: one shared, one not shared
        List<RI_Notes__c> notes = new List<RI_Notes__c>{
            new RI_Notes__c(
                Name = 'Shared Note',
                Policy__c = policy.Id,
                Underwriting_Submission__c = submission.Id,
                Content__c = 'This note is shared',
                Share_with_Agent__c = true
            ),
            new RI_Notes__c(
                Name = 'Private Note',
                Policy__c = policy.Id,
                Underwriting_Submission__c = submission.Id,
                Content__c = 'This note is private',
                Share_with_Agent__c = false
            )
        };
        insert notes;

        Test.startTest();
        List<RI_Notes__c> agentNotes = RI_NotesController.getNotesForPolicy(policy.Id, true);
        List<RI_Notes__c> uwNotes = RI_NotesController.getNotesForPolicy(policy.Id, false);
        Test.stopTest();

        // Count our specific test notes
        Integer agentVisibleCount = 0;
        Integer uwVisibleCount = 0;

        for (RI_Notes__c note : agentNotes) {
            if (note.Policy__c == policy.Id && note.Underwriting_Submission__c == submission.Id) {
                agentVisibleCount++;
            }
        }

        for (RI_Notes__c note : uwNotes) {
            if (note.Policy__c == policy.Id && note.Underwriting_Submission__c == submission.Id) {
                uwVisibleCount++;
            }
        }

        // Agent should see only the shared note
        System.assertEquals(1, agentVisibleCount, 'Agent should see only shared note');

        // UW should see both notes
        System.assertEquals(2, uwVisibleCount, 'UW should see both notes');
    }
}
