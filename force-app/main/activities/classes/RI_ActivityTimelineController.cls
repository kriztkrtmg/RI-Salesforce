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
     * @return            : A list of ActivityWrapper objects
     */
    @AuraEnabled(cacheable=true)
    public static List<ActivityWrapper> getActivities(Id recordId) {
        List<ActivityWrapper> activities = new List<ActivityWrapper>();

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
    private static void getEmails(Id recordId, List<ActivityWrapper> activities) {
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
                activities.add(new ActivityWrapper(e, null));
            }
        }
    }

    /**
     * @description       : Get the tasks for the given record
     * @param recordId    : The ID of the record to get the tasks for
     * @param activities  : The list of activities to add the tasks to
     */
    private static void getTasks(Id recordId, List<ActivityWrapper> activities) {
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
                activities.add(new ActivityWrapper(t, null));
            }
        }
    }

    /**
     * @description       : Get the events for the given record
     * @param recordId    : The ID of the record to get the events for
     * @param activities  : The list of activities to add the events to
     */
    private static void getEvents(Id recordId, List<ActivityWrapper> activities) {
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
                activities.add(new ActivityWrapper(e, null));
            }
        }
    }
    /**
     * @description       : Get the activities for the given policy
     * @param policyId    : The ID of the policy to get the activities for
     * @return            : A list of ActivityWrapper objects
     */
    @AuraEnabled(cacheable=true)
    public static List<ActivityWrapper> getPriorPolicyActivities(Id policyId) {
        List<ActivityWrapper> activities = new List<ActivityWrapper>();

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
        List<ActivityWrapper> activities,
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
                activities.add(new ActivityWrapper(t, priorPolicies));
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
        List<ActivityWrapper> activities,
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
                activities.add(new ActivityWrapper(e, priorPolicies));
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
        List<ActivityWrapper> activities,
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
                activities.add(new ActivityWrapper(e, priorPolicies));
            }
        }
    }

    /**
     * @description       : Wrapper class for the activities
     * @author            : Binod Mishra
     * @group             : RI_ActivityTimeline
     * @last modified on  : 06/15/2025
     * @last modified by  : Binod Mishra
     */
    public class ActivityWrapper {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String subject;
        @AuraEnabled
        public String description;
        @AuraEnabled
        public String activityType;
        @AuraEnabled
        public DateTime dueDate;
        @AuraEnabled
        public DateTime startDateTime;
        @AuraEnabled
        public DateTime createdDate;
        @AuraEnabled
        public String type;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public String priority;
        @AuraEnabled
        public String relatedToName;
        @AuraEnabled
        public String relatedToId;
        @AuraEnabled
        public String docLink;
        @AuraEnabled
        public String assignedTo;
        @AuraEnabled
        public String fromName;
        @AuraEnabled
        public String toName;
        @AuraEnabled
        public String assignedToId;
        @AuraEnabled
        public Boolean isEoChecked;
        /**
         * @description       : Constructor for the Task wrapper
         * @param t           : The Task object
         * @param priorPolicies : The map of prior policies
         */
        public ActivityWrapper(Task t, Map<Id, VRNA__Policy__c> priorPolicies) {
            this.id = t.Id;
            this.subject = t.Subject;
            this.description = t.Description;
            this.activityType = 'Task';
            this.dueDate = t.ActivityDate;
            this.type = t.Type;
            this.status = t.Status;
            this.priority = t.Priority;
            this.relatedToName = priorPolicies != null ? priorPolicies.get(t.WhatId).Name : 'Self';
            this.relatedToId = t.WhatId;
            this.assignedTo = t.Owner.Name;
            this.assignedToId = t.OwnerId;
        }

        /**
         * @description       : Constructor for the Event wrapper
         * @param e           : The Event object
         * @param priorPolicies : The map of prior policies
         */
        public ActivityWrapper(Event e, Map<Id, VRNA__Policy__c> priorPolicies) {
            this.id = e.Id;
            this.subject = e.Subject;
            this.description = e.Description;
            this.activityType = 'Event';
            this.startDateTime = e.StartDateTime;
            this.type = e.Type;
            this.status = e.EndDateTime > System.now() ? 'Upcoming' : 'Completed';
            this.priority = 'Medium';
            this.relatedToName = priorPolicies != null ? priorPolicies.get(e.WhatId).Name : 'Self';
            this.relatedToId = e.WhatId;
            this.docLink = e.Document_E_O_Checked__c ? e.Document_Download_URL__c : null;
            this.assignedTo = e.Owner.Name;
            this.assignedToId = e.OwnerId;
            this.isEoChecked = e.Document_E_O_Checked__c;
        }

        /**
         * @description       : Constructor for the EmailMessage wrapper
         * @param e           : The EmailMessage object
         * @param priorPolicies : The map of prior policies
         */
        public ActivityWrapper(EmailMessage e, Map<Id, VRNA__Policy__c> priorPolicies) {
            this.id = e.Id;
            this.subject = e.Subject;
            this.description = e.TextBody;
            this.activityType = 'Email';
            this.createdDate = e.MessageDate;
            this.type = 'Email';
            this.priority = 'Medium';
            this.relatedToName = priorPolicies != null ? priorPolicies.get(e.RelatedToId).Name : 'Self';
            this.relatedToId = e.RelatedToId;
            this.fromName = e.FromName;
            this.toName = e.ToAddress;
            switch on e.Status {
                when '0' {
                    this.status = 'New';
                }
                when '1' {
                    this.status = 'Read';
                }
                when '2' {
                    this.status = 'Replied';
                }
                when '3' {
                    this.status = 'Sent';
                }
                when '4' {
                    this.status = 'Forwarded';
                }
                when '5' {
                    this.status = 'Draft';
                }
                when else {
                    this.status = 'Unknown';
                }
            }
        }
    }
}
