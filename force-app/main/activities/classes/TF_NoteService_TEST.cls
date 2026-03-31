/**
 * @description Test class for TF_NoteService
 * @author      Christopher
 * @group       Notes
 * @date        2026-01-23
 */
@IsTest
private class TF_NoteService_TEST {
    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create Request record
            Request__c request = RI_TestUtility.createRequest('TESTNOTE', 'Independent Code', 'GA');
            request.Note_Activity_Count__c = 0;
            insert request;
        }
    }

    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Profile.Name = 'System Administrator' AND IsActive = TRUE LIMIT 1];
    }

    /**
     * @description Test processNotes method with single note insert
     */
    @IsTest
    static void testProcessNotesSingleInsert() {
        System.runAs(getTestUser()) {
            Request__c request = [SELECT Id, Note_Activity_Count__c FROM Request__c LIMIT 1];
            Decimal initialCount = request.Note_Activity_Count__c != null ? request.Note_Activity_Count__c : 0;

            // Create note linked to request
            RI_Notes__c note = new RI_Notes__c();
            note.Name = 'Test Note';
            note.Content__c = 'Test content';
            note.Request__c = request.Id;
            insert note;

            // Call service directly (simulating trigger behavior)
            Test.startTest();
            TF_NoteService.processNotes(new List<RI_Notes__c>{ note });
            Test.stopTest();

            // Verify count was incremented
            Request__c updatedRequest = [SELECT Id, Note_Activity_Count__c FROM Request__c WHERE Id = :request.Id];
            System.assertEquals(
                initialCount + 1,
                updatedRequest.Note_Activity_Count__c,
                'Note activity count should be incremented by 1'
            );
        }
    }

    /**
     * @description Test processNotes method with multiple notes insert
     */
    @IsTest
    static void testProcessNotesMultipleInsert() {
        System.runAs(getTestUser()) {
            Request__c request = [SELECT Id, Note_Activity_Count__c FROM Request__c LIMIT 1];
            Decimal initialCount = request.Note_Activity_Count__c != null ? request.Note_Activity_Count__c : 0;

            // Create multiple notes linked to request
            List<RI_Notes__c> notes = new List<RI_Notes__c>();
            for (Integer i = 0; i < 3; i++) {
                RI_Notes__c note = new RI_Notes__c();
                note.Name = 'Test Note ' + i;
                note.Content__c = 'Test content ' + i;
                note.Request__c = request.Id;
                notes.add(note);
            }
            insert notes;

            // Call service directly for each note (simulating individual trigger calls)
            Test.startTest();
            for (RI_Notes__c note : notes) {
                TF_NoteService.processNotes(new List<RI_Notes__c>{ note });
            }
            Test.stopTest();

            // Verify count was incremented by 3
            Request__c updatedRequest = [SELECT Id, Note_Activity_Count__c FROM Request__c WHERE Id = :request.Id];
            System.assertEquals(
                initialCount + 3,
                updatedRequest.Note_Activity_Count__c,
                'Note activity count should be incremented by 3'
            );
        }
    }

    /**
     * @description Test processNotes method with note not linked to request
     */
    @IsTest
    static void testProcessNotesNoRequest() {
        System.runAs(getTestUser()) {
            // Create note without request link
            RI_Notes__c note = new RI_Notes__c();
            note.Name = 'Test Note No Request';
            note.Content__c = 'Test content';
            // note.Request__c is null

            Test.startTest();
            TF_NoteService.processNotes(new List<RI_Notes__c>{ note });
            Test.stopTest();

            // Verify no exception was thrown and no Request record was modified
            System.assertEquals(
                0,
                [SELECT COUNT() FROM Request__c WHERE Note_Activity_Count__c > 0],
                'No request count should be incremented for notes without a request link'
            );
        }
    }

    /**
     * @description Test processNotes method with empty list
     */
    @IsTest
    static void testProcessNotesEmptyList() {
        System.runAs(getTestUser()) {
            Test.startTest();
            TF_NoteService.processNotes(new List<RI_Notes__c>());
            Test.stopTest();

            // Verify no exception was thrown and no Request count was modified
            Request__c unchangedRequest = [SELECT Id, Note_Activity_Count__c FROM Request__c LIMIT 1];
            System.assertEquals(
                0,
                unchangedRequest.Note_Activity_Count__c,
                'Note activity count should remain 0 when empty list is processed'
            );
        }
    }

    /**
     * @description Test processNotes method with null request count
     */
    @IsTest
    static void testProcessNotesNullRequestCount() {
        System.runAs(getTestUser()) {
            Request__c request = [SELECT Id, Note_Activity_Count__c FROM Request__c LIMIT 1];

            // Set count to null
            request.Note_Activity_Count__c = null;
            update request;

            // Create note linked to request
            RI_Notes__c note = new RI_Notes__c();
            note.Name = 'Test Note Null Count';
            note.Content__c = 'Test content';
            note.Request__c = request.Id;
            insert note;

            Test.startTest();
            TF_NoteService.processNotes(new List<RI_Notes__c>{ note });
            Test.stopTest();

            // Verify count was set to 1 (from null)
            Request__c updatedRequest = [SELECT Id, Note_Activity_Count__c FROM Request__c WHERE Id = :request.Id];
            System.assertEquals(
                1,
                updatedRequest.Note_Activity_Count__c,
                'Note activity count should be set to 1 from null'
            );
        }
    }

    /**
     * @description Test processNotes method for update scenario
     */
    @IsTest
    static void testProcessNotesUpdate() {
        System.runAs(getTestUser()) {
            Request__c request = [SELECT Id, Note_Activity_Count__c FROM Request__c LIMIT 1];

            // Create and insert note
            RI_Notes__c note = new RI_Notes__c();
            note.Name = 'Test Note Update';
            note.Content__c = 'Original content';
            note.Request__c = request.Id;
            insert note;

            // First call to increment count
            TF_NoteService.processNotes(new List<RI_Notes__c>{ note });

            Request__c afterInsert = [SELECT Id, Note_Activity_Count__c FROM Request__c WHERE Id = :request.Id];
            Decimal countAfterInsert = afterInsert.Note_Activity_Count__c;

            // Update the note
            note.Content__c = 'Updated content';
            update note;

            Test.startTest();
            // Call service for update (simulating afterUpdate trigger)
            TF_NoteService.processNotes(new List<RI_Notes__c>{ note });
            Test.stopTest();

            // Verify count was incremented again
            Request__c updatedRequest = [SELECT Id, Note_Activity_Count__c FROM Request__c WHERE Id = :request.Id];
            System.assertEquals(
                countAfterInsert + 1,
                updatedRequest.Note_Activity_Count__c,
                'Note activity count should be incremented on update'
            );
        }
    }

    /**
     * @description Test processNotes method with bulk notes
     */
    @IsTest
    static void testProcessNotesBulk() {
        System.runAs(getTestUser()) {
            Request__c request = [SELECT Id, Note_Activity_Count__c FROM Request__c LIMIT 1];
            request.Note_Activity_Count__c = 0;
            update request;

            // Create bulk notes
            List<RI_Notes__c> notes = new List<RI_Notes__c>();
            for (Integer i = 0; i < 50; i++) {
                RI_Notes__c note = new RI_Notes__c();
                note.Name = 'Bulk Note ' + i;
                note.Content__c = 'Bulk content ' + i;
                note.Request__c = request.Id;
                notes.add(note);
            }
            insert notes;

            Test.startTest();
            TF_NoteService.processNotes(notes);
            Test.stopTest();

            // Verify count was incremented (service processes unique request IDs)
            Request__c updatedRequest = [SELECT Id, Note_Activity_Count__c FROM Request__c WHERE Id = :request.Id];
            System.assertEquals(
                1,
                updatedRequest.Note_Activity_Count__c,
                'Note activity count should be incremented once for bulk notes to same request'
            );
        }
    }
}
