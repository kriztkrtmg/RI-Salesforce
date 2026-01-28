/**
 * @description Controller for RI_SimpleRichNote LWC - handles CRUD operations for RI_Notes__c
 * @author      Christopher
 * @date        2026-01-23
 * @group       Notes
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ApexSOQLInjection')
public with sharing class RI_SimpleRichNoteController {
    /**
     * @description Note input parameters
     */
    public class NoteInput {
        /**
         * @description The title of the note
         */
        @AuraEnabled
        public String title { get; set; }
        /**
         * @description The content of the note
         */
        @AuraEnabled
        public String content { get; set; }
        /**
         * @description The ID of the parent record
         */
        @AuraEnabled
        public Id recordId { get; set; }
        /**
         * @description The API name of the parent object
         */
        @AuraEnabled
        public String objectApiName { get; set; }
    }

    /**
     * @description Get notes related to a specific record based on object type
     * @param recordId The ID of the parent record
     * @param objectApiName The API name of the parent object
     * @return List of RI_Notes__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_Notes__c> getNotes(Id recordId, String objectApiName) {
        if (String.isBlank(recordId) || String.isBlank(objectApiName)) {
            return new List<RI_Notes__c>();
        }

        String lookupField = getLookupFieldForObject(objectApiName);
        if (String.isBlank(lookupField)) {
            return new List<RI_Notes__c>();
        }

        String query =
            'SELECT Id, Name, Content__c, LastModifiedDate, LastModifiedBy.FirstName, LastModifiedBy.LastName ' +
            'FROM RI_Notes__c ' +
            'WHERE ' +
            lookupField +
            ' = :recordId ' +
            'ORDER BY LastModifiedDate DESC';

        return Database.query(query);
    }

    /**
     * @description Insert a new note record
     * @param noteInput Wrapper containing title, content, recordId, and objectApiName
     * @return The inserted RI_Notes__c record
     */
    @AuraEnabled
    public static RI_Notes__c insertNote(NoteInput noteInput) {
        // Use default title if blank
        String noteTitle = String.isBlank(noteInput.title) ? 'Untitled Note' : noteInput.title;

        String lookupField = getLookupFieldForObject(noteInput.objectApiName);
        if (String.isBlank(lookupField)) {
            throw new AuraHandledException('Object type not supported for notes.');
        }

        RI_Notes__c note = new RI_Notes__c();
        note.Name = noteTitle;
        note.Content__c = noteInput.content;
        note.put(lookupField, noteInput.recordId);

        try {
            insert note;

            // Re-query to get all fields including LastModifiedBy
            return [
                SELECT Id, Name, Content__c, LastModifiedDate, LastModifiedBy.FirstName, LastModifiedBy.LastName
                FROM RI_Notes__c
                WHERE Id = :note.Id
                LIMIT 1
            ];
        } catch (DmlException e) {
            throw new AuraHandledException('Error creating note: ' + e.getMessage());
        }
    }

    /**
     * @description Update an existing note record
     * @param noteId The ID of the note to update
     * @param title The updated note title (Name field)
     * @param content The updated note content (Content__c field)
     * @return The updated RI_Notes__c record
     */
    @AuraEnabled
    public static RI_Notes__c updateNote(Id noteId, String title, String content) {
        if (String.isBlank(noteId)) {
            throw new AuraHandledException('Note ID is required.');
        }

        // Use default title if blank
        String noteTitle = String.isBlank(title) ? 'Untitled Note' : title;

        RI_Notes__c note = new RI_Notes__c();
        note.Id = noteId;
        note.Name = noteTitle;
        note.Content__c = content;

        try {
            update note;

            // Re-query to get all fields including LastModifiedBy
            return [
                SELECT Id, Name, Content__c, LastModifiedDate, LastModifiedBy.FirstName, LastModifiedBy.LastName
                FROM RI_Notes__c
                WHERE Id = :note.Id
                LIMIT 1
            ];
        } catch (DmlException e) {
            throw new AuraHandledException('Error updating note: ' + e.getMessage());
        }
    }

    /**
     * @description Get the lookup field name for RI_Notes__c based on the parent object
     * @param objectApiName The API name of the parent object
     * @return The lookup field API name, or null if not supported
     */
    private static String getLookupFieldForObject(String objectApiName) {
        Map<String, String> objectToFieldMap = new Map<String, String>{
            'Request__c' => 'Request__c',
            'VRNA__Policy__c' => 'Policy__c',
            'Account' => 'Account__c'
        };

        return objectToFieldMap.get(objectApiName);
    }
}
