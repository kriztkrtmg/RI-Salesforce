/**
 * @description       : Controller for the RI_ActivityTimeline component
 * @author            : Binod Mishra
 * @group             : RI_ActivityTimeline
 * @last modified on  : 06/15/2025
 * @last modified by  : Binod Mishra
 * Modifications Log
 * Ver   Date         Author       Modification
 * 1.0   06/15/2025   Binod Mishra   Initial Version
 */
public with sharing class RI_ActivityTimelineController {
    /**
     * @description       : Get the activities for the given record
     * @param recordId    : The ID of the record to get the activities for
     * @return            : A list of RI_ActivityWrapper objects
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ActivityWrapper> getActivities(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Record ID is required');
        }

        List<RI_ActivityWrapper> activities = new List<RI_ActivityWrapper>();

        getTasks(recordId, activities);

        getEvents(recordId, activities);

        getEmails(recordId, activities);

        return activities;
    }

    /**
     * @description       : Get the emails for the given record
     * @param recordId    : The ID of the record to get the emails for
     * @param activities  : The list of activities to add the emails to
     */
    private static void getEmails(Id recordId, List<RI_ActivityWrapper> activities) {
        if (Schema.sObjectType.EmailMessage.isAccessible()) {
            // Get Emails
            List<EmailMessage> emails = [
                SELECT Id, Subject, TextBody, MessageDate, Status, FromAddress, ToAddress, RelatedToId, FromName
                FROM EmailMessage
                WHERE RelatedToId = :recordId
                ORDER BY MessageDate DESC
            ];
            // Process Emails
            for (EmailMessage e : emails) {
                activities.add(new RI_ActivityWrapper(e, null));
            }
        }
    }

    /**
     * @description       : Get the tasks for the given record
     * @param recordId    : The ID of the record to get the tasks for
     * @param activities  : The list of activities to add the tasks to
     */
    private static void getTasks(Id recordId, List<RI_ActivityWrapper> activities) {
        // Get Tasks
        if (Schema.sObjectType.Task.isAccessible()) {
            List<Task> tasks = [
                SELECT
                    Id,
                    Subject,
                    Description,
                    ActivityDate,
                    Status,
                    Priority,
                    Type,
                    WhatId,
                    WhoId,
                    Owner.Name,
                    Owner.Id
                FROM Task
                WHERE WhatId = :recordId OR WhoId = :recordId
                ORDER BY ActivityDate DESC
            ];
            // Process Tasks
            for (Task t : tasks) {
                activities.add(new RI_ActivityWrapper(t, null));
            }
        }
    }

    /**
     * @description       : Get the events for the given record
     * @param recordId    : The ID of the record to get the events for
     * @param activities  : The list of activities to add the events to
     */
    private static void getEvents(Id recordId, List<RI_ActivityWrapper> activities) {
        if (Schema.sObjectType.Event.isAccessible()) {
            // Get Events
            List<Event> events = [
                SELECT
                    Id,
                    Subject,
                    Description,
                    StartDateTime,
                    EndDateTime,
                    Type,
                    WhatId,
                    WhoId,
                    Document_Download_URL__c,
                    Document_E_O_Checked__c,
                    Owner.Name,
                    Owner.Id
                FROM Event
                WHERE WhatId = :recordId OR WhoId = :recordId
                ORDER BY StartDateTime DESC
            ];
            // Process Events
            for (Event e : events) {
                activities.add(new RI_ActivityWrapper(e, null));
            }
        }
    }
    /**
     * @description       : Get the activities for the given policy
     * @param policyId    : The ID of the policy to get the activities for
     * @return            : A list of RI_ActivityWrapper objects
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_ActivityWrapper> getPriorPolicyActivities(Id policyId) {
        List<RI_ActivityWrapper> activities = new List<RI_ActivityWrapper>();

        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            // Get the current policy
            VRNA__Policy__c currentPolicy = [
                SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c, Name
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];

            // Get prior policies with same policy type
            Map<Id, VRNA__Policy__c> priorPolicies = new Map<Id, VRNA__Policy__c>(
                [
                    SELECT Id, Name
                    FROM VRNA__Policy__c
                    WHERE
                        VRNA__Account__c = :currentPolicy.VRNA__Account__c
                        AND VRNA__Policy_Type__c = :currentPolicy.VRNA__Policy_Type__c
                        AND Id != :policyId
                ]
            );

            Set<Id> priorPolicyIds = priorPolicies.keySet();

            // Get activities for prior policies
            if (!priorPolicyIds.isEmpty()) {
                getPriorPolicyTasks(priorPolicyIds, activities, priorPolicies);

                getPriorPolicyEvents(priorPolicyIds, activities, priorPolicies);

                getPriorPolicyEmails(priorPolicyIds, activities, priorPolicies);
            }
        }
        return activities;
    }

    /**
     * @description       : Get the tasks for the given prior policies
     * @param priorPolicyIds : The IDs of the prior policies to get the tasks for
     * @param activities     : The list of activities to add the tasks to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getPriorPolicyTasks(
        Set<Id> priorPolicyIds,
        List<RI_ActivityWrapper> activities,
        Map<Id, VRNA__Policy__c> priorPolicies
    ) {
        // Get Tasks
        if (Schema.sObjectType.Task.isAccessible()) {
            List<Task> tasks = [
                SELECT
                    Id,
                    Subject,
                    Description,
                    ActivityDate,
                    Status,
                    Priority,
                    Type,
                    WhatId,
                    WhoId,
                    Owner.Name,
                    Owner.Id
                FROM Task
                WHERE WhatId IN :priorPolicyIds
                ORDER BY ActivityDate DESC
            ];
            // Process Tasks
            for (Task t : tasks) {
                activities.add(new RI_ActivityWrapper(t, priorPolicies));
            }
        }
    }

    /**
     * @description       : Get the events for the given prior policies
     * @param priorPolicyIds : The IDs of the prior policies to get the events for
     * @param activities     : The list of activities to add the events to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getPriorPolicyEvents(
        Set<Id> priorPolicyIds,
        List<RI_ActivityWrapper> activities,
        Map<Id, VRNA__Policy__c> priorPolicies
    ) {
        // Get Events
        if (Schema.sObjectType.Event.isAccessible()) {
            List<Event> events = [
                SELECT
                    Id,
                    Subject,
                    Description,
                    StartDateTime,
                    EndDateTime,
                    Type,
                    WhatId,
                    WhoId,
                    Document_Download_URL__c,
                    Document_E_O_Checked__c,
                    Owner.Name,
                    Owner.Id
                FROM Event
                WHERE WhatId IN :priorPolicyIds
                ORDER BY StartDateTime DESC
            ];
            // Process Events
            for (Event e : events) {
                activities.add(new RI_ActivityWrapper(e, priorPolicies));
            }
        }
    }

    /**
     * @description       : Get the emails for the given prior policies
     * @param priorPolicyIds : The IDs of the prior policies to get the emails for
     * @param activities     : The list of activities to add the emails to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getPriorPolicyEmails(
        Set<Id> priorPolicyIds,
        List<RI_ActivityWrapper> activities,
        Map<Id, VRNA__Policy__c> priorPolicies
    ) {
        // Get Emails
        if (Schema.sObjectType.EmailMessage.isAccessible()) {
            List<EmailMessage> emails = [
                SELECT Id, Subject, TextBody, MessageDate, Status, FromName, ToAddress, FromAddress, RelatedToId
                FROM EmailMessage
                WHERE RelatedToId IN :priorPolicyIds
                ORDER BY MessageDate DESC
            ];
            // Process Emails
            for (EmailMessage e : emails) {
                activities.add(new RI_ActivityWrapper(e, priorPolicies));
            }
        }
    }
}
