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
    @AuraEnabled(cacheable=false)
    public static List<RI_ActivityWrapper> getActivities(Id recordId) {
        if (recordId == null) {
            throw new AuraHandledException('Record ID is required');
        }

        Set<Id> recordIds = new Set<Id>{ recordId };
        Map<Id, VRNA__Policy__c> priorPolicies = new Map<Id, VRNA__Policy__c>();

        if (
            recordId.getSObjectType() == VRNA__Policy__c.SObjectType &&
            Schema.sObjectType.VRNA__Policy__c.isAccessible()
        ) {
            priorPolicies = fetchPriorPolicies(recordId);
            recordIds.addAll(priorPolicies.keySet());
        }

        List<RI_ActivityWrapper> activities = new List<RI_ActivityWrapper>();
        getTasks(recordIds, activities, priorPolicies);
        getEvents(recordIds, activities, priorPolicies);
        getEmails(recordIds, activities, priorPolicies);
        getNotes(recordIds, activities, priorPolicies);
        getQuotes(recordIds, activities, priorPolicies);
        getPolicyChanges(recordIds, activities, priorPolicies);

        return activities;
    }

    /**
     * @description Fetches up to 2 levels of prior expired policies for the given policy.
     * @param recordId : The ID of the current policy
     * @return         : A map of prior policy IDs to policy records (empty if none)
     */
    private static Map<Id, VRNA__Policy__c> fetchPriorPolicies(Id recordId) {
        Map<Id, VRNA__Policy__c> priorPolicies = new Map<Id, VRNA__Policy__c>();

        VRNA__Policy__c current = [
            SELECT
                Id,
                VRNA__Prior_Expired_Policy__c,
                VRNA__Prior_Expired_Policy__r.Name,
                VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__r.Name
            FROM VRNA__Policy__c
            WHERE Id = :recordId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (current.VRNA__Prior_Expired_Policy__c == null) {
            return priorPolicies;
        }

        Id level1Id = current.VRNA__Prior_Expired_Policy__c;
        priorPolicies.put(
            level1Id,
            new VRNA__Policy__c(Id = level1Id, Name = current.VRNA__Prior_Expired_Policy__r.Name)
        );

        if (current.VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c == null) {
            return priorPolicies;
        }

        Id level2Id = current.VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c;
        priorPolicies.put(
            level2Id,
            new VRNA__Policy__c(
                Id = level2Id,
                Name = current.VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__r.Name
            )
        );

        return priorPolicies;
    }
    /**
     * @description       : Get the activities for the given policy
     * @param policyId    : The ID of the policy to get the activities for
     * @return            : A list of RI_ActivityWrapper objects
     */
    @AuraEnabled(cacheable=false)
    public static List<RI_ActivityWrapper> getPriorPolicyActivities(Id policyId) {
        if (policyId == null) {
            throw new AuraHandledException('Policy ID is required');
        }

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
                getTasks(priorPolicyIds, activities, priorPolicies);

                getEvents(priorPolicyIds, activities, priorPolicies);

                getEmails(priorPolicyIds, activities, priorPolicies);

                getNotes(priorPolicyIds, activities, priorPolicies);

                getQuotes(priorPolicyIds, activities, priorPolicies);

                getPolicyChanges(priorPolicyIds, activities, priorPolicies);
            }
        }
        return activities;
    }

    /**
     * @description       : Get the tasks for the given prior policies
     * @param policyIds   : The IDs of the policies to get the tasks for
     * @param activities  : The list of activities to add the tasks to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getTasks(
        Set<Id> policyIds,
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
                    CreatedDate,
                    Status,
                    Priority,
                    Type,
                    WhatId,
                    WhoId,
                    Owner.Name,
                    Owner.Id
                FROM Task
                WHERE WhatId IN :policyIds AND (NOT Subject LIKE 'Email: %')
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
     * @param policyIds   : The IDs of the policies to get the events for
     * @param activities  : The list of activities to add the events to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getEvents(
        Set<Id> policyIds,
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
                WHERE WhatId IN :policyIds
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
     * @param policyIds   : The IDs of the policies to get the emails for
     * @param activities  : The list of activities to add the emails to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getEmails(
        Set<Id> policyIds,
        List<RI_ActivityWrapper> activities,
        Map<Id, VRNA__Policy__c> priorPolicies
    ) {
        // Get Emails
        if (Schema.sObjectType.EmailMessage.isAccessible()) {
            List<EmailMessage> emails = [
                SELECT
                    Id,
                    Subject,
                    TextBody,
                    MessageDate,
                    Status,
                    FromName,
                    ToAddress,
                    FromAddress,
                    RelatedToId,
                    IsOpened
                FROM EmailMessage
                WHERE RelatedToId IN :policyIds
                ORDER BY MessageDate DESC
            ];
            // Process Emails
            for (EmailMessage e : emails) {
                activities.add(new RI_ActivityWrapper(e, priorPolicies));
            }
        }
    }

    /**
     * @description       : Get the notes for the given prior policies
     * @param policyIds   : The IDs of the policies to get the notes for
     * @param activities  : The list of activities to add the notes to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getNotes(
        Set<Id> policyIds,
        List<RI_ActivityWrapper> activities,
        Map<Id, VRNA__Policy__c> priorPolicies
    ) {
        // Get Notes
        if (Schema.sObjectType.RI_Notes__c.isAccessible()) {
            List<RI_Notes__c> notes = [
                SELECT Id, Name, Content__c, CreatedDate, Owner.Name, Owner.Id, Policy__c, Partner__c, Priority__c
                FROM RI_Notes__c
                WHERE Policy__c IN :policyIds OR Partner__c IN :policyIds
                ORDER BY CreatedDate DESC
            ];
            for (RI_Notes__c n : notes) {
                activities.add(new RI_ActivityWrapper(n, priorPolicies));
            }
        }
    }

    /**
     * @description       : Get the proposed carriers (quotes uploaded) for the given policies
     * @param policyIds   : The IDs of the policies to get the quotes for
     * @param activities  : The list of activities to add the quotes to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getQuotes(
        Set<Id> policyIds,
        List<RI_ActivityWrapper> activities,
        Map<Id, VRNA__Policy__c> priorPolicies
    ) {
        if (Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            List<Proposed_Carrier__c> carriers = [
                SELECT
                    Id,
                    CreatedDate,
                    CreatedBy.Name,
                    CreatedById,
                    Carrier_Name__c,
                    Carrier_Name__r.Name,
                    Billing_Company__c,
                    Billing_Company__r.Name,
                    Policy_Term__c,
                    Status__c,
                    Comments__c,
                    Premium__c,
                    Policy__c
                FROM Proposed_Carrier__c
                WHERE Policy__c IN :policyIds
                ORDER BY CreatedDate DESC
            ];
            for (Proposed_Carrier__c pc : carriers) {
                activities.add(new RI_ActivityWrapper(pc, priorPolicies));
            }
        }
    }

    /**
     * @description       : Get the policy changes (endorsements) for the given policies
     * @param policyIds   : The IDs of the policies to get the changes for
     * @param activities  : The list of activities to add the changes to
     * @param priorPolicies  : The map of prior policies
     */
    private static void getPolicyChanges(
        Set<Id> policyIds,
        List<RI_ActivityWrapper> activities,
        Map<Id, VRNA__Policy__c> priorPolicies
    ) {
        if (Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            List<VRNA__Change_Request_Endorsement__c> endorsements = [
                SELECT
                    Id,
                    Name,
                    CreatedDate,
                    CreatedById,
                    CreatedBy.Name,
                    VRNA__Policy__c,
                    VRNA__Description__c,
                    VRNA__Endorsement_Effective_Date__c,
                    VRNA__Type__c,
                    VRNA__Status__c,
                    VRNA__Is_Pushed__c
                FROM VRNA__Change_Request_Endorsement__c
                WHERE VRNA__Policy__c IN :policyIds
                ORDER BY CreatedDate DESC
            ];
            for (VRNA__Change_Request_Endorsement__c cre : endorsements) {
                activities.add(new RI_ActivityWrapper(cre, priorPolicies));
            }
        }
    }
}
