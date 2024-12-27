public with sharing class RI_AppointmentRequestDataController {
    
    @AuraEnabled(cacheable=true)
    public static Map<String, List<SObject>> getRelatedTasksEventsAndFiles(String appointmentId) {
        Map<String, List<SObject>> result = new Map<String, List<SObject>>();

        // Step 1: Fetch Appointment__c and related Request__c
        List<Appointment__c> appointmentRecords = [
            SELECT Request__c
            FROM Appointment__c 
            WHERE Id = :appointmentId AND Request__c != null
            LIMIT 1
        ];

        if (appointmentRecords.isEmpty()) {
            return result; // No related Appointment found, return empty map
        }

        // Step 2: Collect the Request__c Id from the fetched record
        Id requestId = appointmentRecords[0].Request__c;

        // Step 3: Fetch related Tasks based on Request__c IDs
        List<Task> relatedTasks = [
            SELECT Id, WhatId, What.Name, Subject, Status, Priority, ActivityDate, Owner.Name
            FROM Task
            WHERE WhatId = :requestId
        ];
        result.put('Tasks', relatedTasks);

        // Step 4: Fetch related Events based on Request__c IDs
        List<Event> relatedEvents = [
            SELECT Id, WhatId, What.Name, Subject, ActivityDateTime, EndDateTime, Owner.Name, Description, Location
            FROM Event
            WHERE WhatId = :requestId
        ];
        result.put('Events', relatedEvents);

        // Step 5: Fetch related Files based on Request__c IDs
        List<ContentDocumentLink> relatedFiles = [
            SELECT LinkedEntity.Name, LinkedEntityId, ContentDocument.Id, ContentDocument.Title, ContentDocument.FileType, 
                   ContentDocument.LatestPublishedVersionId, ContentDocument.Owner.Name
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :requestId
        ];
        result.put('Files', relatedFiles);

        return result;
    }
}
