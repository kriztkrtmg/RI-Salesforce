/**
 * @description       : Wrapper class for the activities
 * @author            : Binod Mishra
 * @group             : RI_ActivityTimeline
 * @last modified on  : 06/15/2025
 * @last modified by  : Binod Mishra
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields')
public with sharing class RI_ActivityWrapper {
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
    /**
     * @description       : Constructor for the Task wrapper
     * @param t           : The Task object
     * @param priorPolicies : The map of prior policies
     */
    public RI_ActivityWrapper(Task t, Map<Id, VRNA__Policy__c> priorPolicies) {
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
    public RI_ActivityWrapper(Event e, Map<Id, VRNA__Policy__c> priorPolicies) {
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
        this.docLink = e.Document_E_O_Checked__c && e.Type == 'E&O Notes' ? e.Document_Download_URL__c : null;
        this.assignedTo = e.Owner.Name;
        this.assignedToId = e.OwnerId;
    }

    /**
     * @description       : Constructor for the EmailMessage wrapper
     * @param e           : The EmailMessage object
     * @param priorPolicies : The map of prior policies
     */
    public RI_ActivityWrapper(EmailMessage e, Map<Id, VRNA__Policy__c> priorPolicies) {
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

    /**
     * @description       : Constructor for the Notes__c wrapper
     * @param n           : The Notes__c object
     * @param priorPolicies : The map of prior policies
     */
    public RI_ActivityWrapper(RI_Notes__c n, Map<Id, VRNA__Policy__c> priorPolicies) {
        this.id = n.Id;
        this.subject = n.Name;
        this.description = n.Content__c;
        this.activityType = 'Note';
        this.createdDate = n.CreatedDate;
        this.type = 'E&O';
        this.priority = n.Priority__c;
        this.relatedToName = priorPolicies != null ? priorPolicies.get(n.Policy__c).Name : 'Self';
        this.relatedToId = n.Policy__c;
        this.assignedTo = n.Owner.Name;
        this.assignedToId = n.OwnerId;
    }
}
