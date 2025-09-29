/**
 * @description       : Service class for Task partner-related operations.
 * @author            : Kishan
 * @group             : Task Trigger Services
 * @last modified on  : 08-05-2025
 * @last modified by  : Kishan
 **/

public without sharing class TFS_TaskPartnerService {
    private static final String PARTNER_PREFIX = Schema.SObjectType.Partner__c.getKeyPrefix();
    public static final Id IN_PERSON_MEETING = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
        .get('In_Person_Meeting')
        .getRecordTypeId();

    /**
     * @description Update partner records when tasks are inserted
     * @param tasks List of Task records to process
     */
    public static void updatePartnerOnTaskInsert(List<SObject> tasks) {
        Set<Id> partnerIds = getCompletedPartnerMeetingIds(tasks);
        if (!partnerIds.isEmpty()) {
            updatePartnersWithLatestVisit(partnerIds);
        }
    }

    /**
     * @description Update partner records when tasks are updated
     * @param tasks List of Task records to process
     */
    public static void updatePartnerOnTaskUpdate(List<SObject> tasks) {
        try {
            Set<Id> partnerIds = getCompletedPartnerMeetingIds(tasks);
            if (!partnerIds.isEmpty()) {
                updatePartnersWithLatestVisit(partnerIds);
            }
        } catch (Exception e) {
            Logger.info(e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Get partner IDs from completed partner meeting tasks
     * @param tasks List of Task records to process
     * @return Set<Id> Set of partner IDs
     */
    private static Set<Id> getCompletedPartnerMeetingIds(List<SObject> tasks) {
        Set<Id> partnerIds = new Set<Id>();
        for (SObject task : tasks) {
            Task taskRecord = (Task) task;
            if (isCompletedPartnerMeeting(taskRecord)) {
                partnerIds.add(taskRecord.WhatId);
            }
        }
        return partnerIds;
    }

    /**
     * @description Check if task is a completed partner meeting
     * @param task Task record to check
     * @return Boolean True if task is completed partner meeting
     */
    private static Boolean isCompletedPartnerMeeting(Task task) {
        String whatIdStr = (String) task.WhatId;
        Boolean isPartner = String.isNotEmpty(whatIdStr) && whatIdStr.startsWith(PARTNER_PREFIX);
        Boolean isInPersonMeeting = task.RecordTypeId == IN_PERSON_MEETING;
        Boolean isCompleted = task.Status == 'Completed';

        return isPartner && isInPersonMeeting && isCompleted;
    }

    /**
     * @description Update partner records with latest visit information
     * @param partnerIds Set of partner IDs to update
     */
    private static void updatePartnersWithLatestVisit(Set<Id> partnerIds) {
        // Check CRUD permissions for Partner__c
        if (!Schema.sObjectType.Partner__c.isAccessible() || !Schema.sObjectType.Partner__c.isUpdateable()) {
            return;
        }

        List<Partner__c> partners = [SELECT Id, Name FROM Partner__c WHERE Id IN :partnerIds];
        Map<Id, Task> latestTasks = getLatestVisitTasks(partnerIds);

        for (Partner__c partner : partners) {
            Task latestTask = latestTasks.get(partner.Id);
            if (latestTask != null) {
                partner.Last_Visited_Date__c = latestTask.Visit_Meeting_Date__c;
                partner.Last_Visit_Outcome__c = latestTask.Outcome__c;
            }
        }

        update partners;
    }

    /**
     * @description Get latest visit tasks for partner IDs
     * @param partnerIds Set of partner IDs
     * @return Map<Id, Task> Map of partner ID to latest visit task
     */
    private static Map<Id, Task> getLatestVisitTasks(Set<Id> partnerIds) {
        // Check CRUD permissions for Task
        if (!Schema.sObjectType.Task.isAccessible()) {
            return new Map<Id, Task>();
        }

        Map<Id, Task> latestTasks = new Map<Id, Task>();
        List<Task> visitTasks = [
            SELECT Id, WhatId, Subject, Visit_Meeting_Date__c, Outcome__c
            FROM Task
            WHERE WhatId IN :partnerIds AND RecordTypeId = :IN_PERSON_MEETING AND Status = 'Completed'
            ORDER BY WhatId, Visit_Meeting_Date__c DESC
        ];

        for (Task task : visitTasks) {
            if (!latestTasks.containsKey(task.WhatId)) {
                latestTasks.put(task.WhatId, task);
            }
        }
        return latestTasks;
    }
}
