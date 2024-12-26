public with sharing class RI_AppointmentRequestDataController {
    
    @AuraEnabled(cacheable=true)
    public static Map<String, List<SObject>> getRelatedTasksEventsAndFiles(String appointmentId) {
        Map<String, List<SObject>> result = new Map<String, List<SObject>>();

        // Step 1: Fetch Appointment Request__c and ensure it's valid
        List<Appointment__c> appointmentRecords = [
            SELECT Request__c
            FROM Appointment__c 
            WHERE Request__c != null AND Id = :appointmentId
        ];

        if (appointmentRecords.isEmpty() || appointmentRecords[0].Request__c == null) {
            return result; // No related Request found, returning empty map
        }

        // Step 2: Collect all related Request__c IDs
        List<Id> requestIds = new List<Id>();
        for (Appointment__c appointment : appointmentRecords) {
            requestIds.add(appointment.Request__c);
        }

        // Step 3: Fetch related Tasks based on Request__c IDs
        List<Task> relatedTasks = [
            SELECT Id, WhatId, What.Name, Subject, Status, Priority, ActivityDate, Owner.Name
            FROM Task
            WHERE WhatId IN :requestIds
        ];
        result.put('Tasks', relatedTasks);

        // Step 4: Fetch related Events based on Request__c IDs
        List<Event> relatedEvents = [
            SELECT Id, WhatId, What.Name, Subject, ActivityDateTime, EndDateTime, Owner.Name, Description, Location
            FROM Event
            WHERE WhatId IN :requestIds
        ];
        result.put('Events', relatedEvents);

        // Step 5: Fetch related Files based on Request__c IDs
        List<ContentDocumentLink> relatedFiles = [
            SELECT LinkedEntity.Name, LinkedEntityId, ContentDocument.Id, ContentDocument.Title, ContentDocument.FileType, 
                   ContentDocument.LatestPublishedVersionId, ContentDocument.Owner.Name
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :requestIds
        ];
        result.put('Files', relatedFiles);
        System.debug(result);
        return result;

    }
}