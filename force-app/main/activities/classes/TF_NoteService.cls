/**
 * @description Service class for processing notes
 * @author      Christopher
 * @date        2026-01-23
 * @group       Notes
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class TF_NoteService {
    /**
     * @description Process notes for request note activity count
     * @param newRecords List of new RI_Notes__c records
     */
    public static void processNotes(List<SObject> newRecords) {
        List<RI_Notes__c> scope = (List<RI_Notes__c>) newRecords;

        Set<Id> requestIds = extractRequestIds(scope);
        if (requestIds.isEmpty()) {
            return;
        }
        processRequestForNoteActivity(requestIds);
    }

    /**
     * @description Extract request IDs from scope
     * @param scope List of RI_Notes__c records
     * @return Set of request IDs
     */
    private static Set<Id> extractRequestIds(List<RI_Notes__c> scope) {
        Set<Id> requestIds = new Set<Id>();
        for (RI_Notes__c note : scope) {
            if (note.Request__c != null) {
                requestIds.add(note.Request__c);
            }
        }
        return requestIds;
    }

    /**
     * @description Process request for note activity count
     * @param requestIds Set of request IDs
     */
    private static void processRequestForNoteActivity(Set<Id> requestIds) {
        List<Request__c> requestsToUpdate = getRequestRecords(requestIds);
        incrementNoteActivityCount(requestsToUpdate);
        if (!requestsToUpdate.isEmpty()) {
            update requestsToUpdate;
        }
    }

    /**
     * @description Get request records
     * @param requestIds Set of request IDs
     * @return List of request records
     */
    private static List<Request__c> getRequestRecords(Set<Id> requestIds) {
        return [
            SELECT Id, Note_Activity_Count__c
            FROM Request__c
            WHERE Id IN :requestIds
        ];
    }

    /**
     * @description Increment note activity count
     * @param requests List of request records
     */
    private static void incrementNoteActivityCount(List<Request__c> requests) {
        for (Request__c request : requests) {
            if (request.Note_Activity_Count__c == null || request.Note_Activity_Count__c == 0) {
                request.Note_Activity_Count__c = 1;
            } else {
                request.Note_Activity_Count__c += 1;
            }
        }
    }
}
