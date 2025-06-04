/**
 * @description Test class for RI_NotesController
 * @author      Binod Mishra
 * @date        2025-06-03
 * @group       Notes
 */
@isTest
private class RI_NotesController_TEST {
    /**
     * @description Setup test data
     */
    @testSetup
    static void setup() {
        // Create test Account
        Account acc = RI_TestUtility.createAccount('Test Account');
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
        Task t = RI_TestUtility.createTask(acc.Id);
        insert t;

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
            new RI_Notes__c(Name = 'Task Note', Task__c = t.Id, Content__c = 'Task note content', Priority__c = 'Low')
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assert(notes.size() > 0, 'Should save and return recent notes');
        System.assertEquals('Test Save Note', notes[0].Name, 'Should return the correct note name');
    }

    /**
     * @description Test saveNoteRecord method for invalid input
     */
    @isTest
    static void testSaveNoteRecordInvalid() {
        // Missing required fields
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => null,
            'title' => null,
            'content' => null,
            'priority' => null
        };
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assertEquals(0, notes.size(), 'Should return empty list for invalid input');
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assert(notes.size() > 0, 'Should save and return recent notes for Contact');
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assert(notes.size() > 0, 'Should save and return recent notes for Policy');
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assert(notes.size() > 0, 'Should save and return recent notes for Product Offering');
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assert(notes.size() > 0, 'Should save and return recent notes for Proposed Carrier');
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assert(notes.size() > 0, 'Should save and return recent notes for Task');
    }

    @isTest
    static void testSaveNoteRecordMissingParentId() {
        // Missing parentId
        Map<String, Object> params = new Map<String, Object>{
            'title' => 'No Parent',
            'content' => 'Missing parentId',
            'priority' => 'High'
        };
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assertEquals(0, notes.size(), 'Should return empty list when parentId is missing');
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assertEquals(0, notes.size(), 'Should return empty list when title is missing');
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        System.assertEquals(0, notes.size(), 'Should return empty list when content is missing');
    }

    @isTest
    static void testSaveNoteRecordInvalidParentId() {
        // Use a random Id that does not exist
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Task task = RI_TestUtility.createTask(acc.Id);
        insert task;
        Id deletedTask = task.Id;
        delete task;
        Map<String, Object> params = new Map<String, Object>{
            'parentId' => deletedTask,
            'title' => 'Invalid Parent',
            'content' => 'Invalid parentId',
            'priority' => 'High'
        };
        try {
            List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
            System.assertEquals(0, notes.size(), 'Should return empty list for invalid parentId');
        } catch (Exception e) {
            System.assert(e.getMessage() != null, 'Should throw an exception for invalid parentId: ' + e.getMessage());
        }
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        // Try to delete the note and expect a DMLException
        try {
            delete notes;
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
        List<RI_Notes__c> notes = RI_NotesController.saveNoteRecord(params);
        notes[0].Content__c = 'Updated content';
        // Try to update the note and expect a DMLException
        try {
            update notes;
            System.assert(false, 'Update should have thrown an exception');
        } catch (DmlException e) {
            System.assert(
                e.getMessage().contains('Notes cannot be deleted'),
                'Expected error message for preventing note deletion'
            );
        }
    }
}
