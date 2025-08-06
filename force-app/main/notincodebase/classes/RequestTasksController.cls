public with sharing class RequestTasksController {
    @AuraEnabled(cacheable=true)
    public static List<Task> getTasksForRequest(Id requestId) {
        // Query the Appointment__c record associated with the Request__c record
        Appointment__c appointment = [SELECT Id, (SELECT Id, Subject, Status, ActivityDate FROM Tasks) 
                                      FROM Appointment__c 
                                      WHERE Request__c = :requestId 
                                      LIMIT 1];

        // If the Appointment__c is found, return related Tasks
        if (appointment != null) {
            return appointment.Tasks;
        }
        return new List<Task>();
    }
}