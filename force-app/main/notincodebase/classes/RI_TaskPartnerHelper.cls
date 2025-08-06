/**
 * @description Helper class for Task Partner operations and visit management
 * @author      : Assistant
 * @group       : Task Management
 * @last modified on : 05-28-2025
 **/
public with sharing class RI_TaskPartnerHelper {
    /**
     * @description Partner prefix
     */
    private static final String PARTNER_PREFIX = Schema.SObjectType.Partner__c.getKeyPrefix();
    /**
     * @description In person meeting record type ID
     */
    public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('In_Person_Meeting')
        .getRecordTypeId();
    
    /**
     * @description Collects partner IDs that need visit updates from a list of tasks
     * @param tasks List of tasks to process
     * @return Set of partner IDs that need updates
     */
    public static Set<Id> collectPartnerIdsForVisitUpdates(List<Task> tasks) {
        Set<Id> partnerIds = new Set<Id>();
        
        for (Task task : tasks) {
            if (isPartnerVisitTask(task)) {
                // Check if this specific visit date has already been processed
                Date visitDate = task.Visit_Meeting_Date__c != null ? task.Visit_Meeting_Date__c : null;
                if (visitDate == null || !RI_TaskRecursionHandler.isPartnerProcessedWithVisitDate(task.WhatId, visitDate)) {
                    partnerIds.add(task.WhatId);
                }
            }
        }
        
        return partnerIds;
    }
    
    /**
     * @description Collects partner IDs that need visit updates from updated tasks
     * @param newTasks List of new tasks
     * @param oldTasks Map of old tasks
     * @return Set of partner IDs that need updates
     */
    public static Set<Id> collectPartnerIdsForVisitUpdates(List<Task> newTasks, Map<Id, Task> oldTasks) {
        Set<Id> partnerIds = new Set<Id>();
        
        for (Task task : newTasks) {
            if (isPartnerVisitTask(task)) {
                // Check if this specific visit date has already been processed
                Date visitDate = task.Visit_Meeting_Date__c != null ? task.Visit_Meeting_Date__c : null;
                if (visitDate == null || !RI_TaskRecursionHandler.isPartnerProcessedWithVisitDate(task.WhatId, visitDate)) {
                    partnerIds.add(task.WhatId);
                }
            }
        }
        
        return partnerIds;
    }
    
    /**
     * @description Determines if a task is a partner visit task that needs processing
     * @param task Task to check
     * @return True if it's a partner visit task
     */
    public static Boolean isPartnerVisitTask(Task task) {
        return whatIdIsPartner(task.WhatId) && 
               task.RecordTypeId == IN_PERSON_MEETING && 
               task.Status == 'Completed';
    }
    
    /**
     * @description Checks if WhatId belongs to a Partner record
     * @param whatId WhatId to check
     * @return True if it's a partner ID
     */
    public static Boolean whatIdIsPartner(String whatId) {
        return String.isNotEmpty(whatId) && whatId.startsWith(PARTNER_PREFIX);
    }
    
    /**
     * @description Bulk update partners with latest visit information
     * @param partnerIds Set of partner IDs to update
     */
    public static void updatePartnersWithLatestVisit(Set<Id> partnerIds) {
        if (partnerIds.isEmpty()) {
            return;
        }
        
        try {
            // Query partners and their latest visit tasks in a single operation
            Map<Id, Partner__c> partnersToUpdate = new Map<Id, Partner__c>([
                SELECT Id, Name, Last_Visited_Date__c, Last_Visit_Outcome__c
                FROM Partner__c
                WHERE Id IN :partnerIds
            ]);

            if(!Schema.sObjectType.Task.isAccessible()) {
                return;
            }

            // Query all visit tasks for these partners in a single query
            List<Task> visitTasks = [
                SELECT Id, WhatId, Subject, Visit_Meeting_Date__c, Outcome__c
                FROM Task
                WHERE WhatId IN :partnerIds 
                AND RecordTypeId = :IN_PERSON_MEETING 
                AND Status = 'Completed'
                ORDER BY WhatId, Visit_Meeting_Date__c DESC
            ];

            // Process visit tasks to find latest for each partner
            Map<Id, Task> latestVisitTasks = buildLatestVisitTasksMap(visitTasks);

            // Update partners with latest visit information
            List<Partner__c> partnersToUpdateList = buildPartnersToUpdateList(partnersToUpdate, latestVisitTasks);

            if (!partnersToUpdateList.isEmpty() && Schema.sObjectType.Partner__c.isUpdateable()) {
                update partnersToUpdateList;
                
                // Mark partners as processed with their specific visit dates to prevent recursion
                for (Partner__c partner : partnersToUpdateList) {
                    Task latestVisitTask = latestVisitTasks.get(partner.Id);
                    if (latestVisitTask != null && latestVisitTask.Visit_Meeting_Date__c != null) {
                        RI_TaskRecursionHandler.markPartnerProcessedWithVisitDate(
                            partner.Id, 
                            latestVisitTask.Visit_Meeting_Date__c
                        );
                    }
                }
            }
        } catch (Exception e) {
            Logger.info('Error updating partners with latest visit: ' + e.getMessage());
            Logger.saveLog();
        }
    }
    
    /**
     * @description Builds a map of partner ID to their latest visit task
     * @param visitTasks List of visit tasks
     * @return Map of partner ID to latest visit task
     */
    private static Map<Id, Task> buildLatestVisitTasksMap(List<Task> visitTasks) {
        Map<Id, Task> latestVisitTasks = new Map<Id, Task>();
        
        for (Task task : visitTasks) {
            if (!latestVisitTasks.containsKey(task.WhatId)) {
                latestVisitTasks.put(task.WhatId, task);
            }
        }
        
        return latestVisitTasks;
    }
    
    /**
     * @description Builds the list of partners that need to be updated
     * @param partnersToUpdate Map of partners to update
     * @param latestVisitTasks Map of latest visit tasks
     * @return List of partners to update
     */
    private static List<Partner__c> buildPartnersToUpdateList(Map<Id, Partner__c> partnersToUpdate, Map<Id, Task> latestVisitTasks) {
        List<Partner__c> partnersToUpdateList = new List<Partner__c>();
        
        for (Partner__c partner : partnersToUpdate.values()) {
            Task latestVisitTask = latestVisitTasks.get(partner.Id);
            if (latestVisitTask != null) {
                partner.Last_Visited_Date__c = latestVisitTask.Visit_Meeting_Date__c;
                partner.Last_Visit_Outcome__c = latestVisitTask.Outcome__c;
                partnersToUpdateList.add(partner);
            }
        }
        
        return partnersToUpdateList;
    }
}