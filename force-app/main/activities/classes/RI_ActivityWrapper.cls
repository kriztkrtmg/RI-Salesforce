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
    /** @description Description */
    @AuraEnabled
    public String description;
    /** @description Activity type */
    @AuraEnabled
    public String activityType;
    /** @description Due date */
    @AuraEnabled
    public DateTime dueDate;
    /** @description Start date time */
    @AuraEnabled
    public DateTime startDateTime;
    /** @description End date time */
    @AuraEnabled
    public DateTime endDateTime;
    /** @description Created date */
    @AuraEnabled
    public DateTime createdDate;
    /** @description Type */
    @AuraEnabled
    public String type;
    /** @description Status */
    @AuraEnabled
    public String status;
    /** @description Priority */
    @AuraEnabled
    public String priority;
    /** @description Related to name */
    @AuraEnabled
    public String relatedToName;
    /** @description Related to id */
    @AuraEnabled
    public String relatedToId;
    /** @description Doc link */
    @AuraEnabled
    public String docLink;
    /** @description Assigned to */
    @AuraEnabled
    public String assignedTo;
    /** @description From name */
    @AuraEnabled
    public String fromName;
    /** @description To name */
    @AuraEnabled
    public String toName;
    /** @description Assigned to id */
    @AuraEnabled
    public String assignedToId;
    /** @description Premium */
    @AuraEnabled
    public Decimal premium;
    /** @description Carrier name */
    @AuraEnabled
    public String carrierName;
    /** @description Term */
    @AuraEnabled
    public String term;
    /** @description Endorsement effective date */
    @AuraEnabled
    public Date endorsementEffectiveDate;
    /** @description App updated */
    @AuraEnabled
    public Boolean appUpdated;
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
        this.createdDate = t.CreatedDate;
        this.type = t.Type;
        this.status = t.Status;
        this.priority = t.Priority;
        this.relatedToName = (priorPolicies != null && priorPolicies.containsKey(t.WhatId))
            ? priorPolicies.get(t.WhatId).Name
            : 'Self';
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
        this.endDateTime = e.EndDateTime;
        this.type = e.Type;
        this.status = e.EndDateTime > System.now() ? 'Upcoming' : 'Completed';
        this.priority = 'Medium';
        this.relatedToName = (priorPolicies != null && priorPolicies.containsKey(e.WhatId))
            ? priorPolicies.get(e.WhatId).Name
            : 'Self';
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
        String body = e.TextBody;
        if (String.isNotBlank(e.Subject) && String.isNotBlank(body) && body.startsWith(e.Subject)) {
            body = body.substring(e.Subject.length()).trim();
        }
        this.description = body;
        this.activityType = 'Email';
        this.createdDate = e.MessageDate;
        this.type = 'Email';
        this.priority = 'Medium';
        this.relatedToName = (priorPolicies != null && priorPolicies.containsKey(e.RelatedToId))
            ? priorPolicies.get(e.RelatedToId).Name
            : 'Self';
        this.relatedToId = e.RelatedToId;
        this.fromName = e.FromName;
        this.toName = e.ToAddress;
        // Use IsOpened to determine status since Status is always 'Sent' (3) for outbound emails
        this.status = e.IsOpened ? 'Opened' : 'Sent';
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
        this.relatedToName = (priorPolicies != null && priorPolicies.containsKey(n.Policy__c))
            ? priorPolicies.get(n.Policy__c).Name
            : 'Self';
        this.relatedToId = n.Partner__c != null ? n.Partner__c : n.Policy__c;
        this.assignedTo = n.Owner.Name;
        this.assignedToId = n.OwnerId;
    }

    /**
     * @description       : Constructor for the Proposed_Carrier__c wrapper (Quotes Uploaded)
     * @param pc          : The Proposed_Carrier__c object
     * @param priorPolicies : The map of prior policies
     */
    public RI_ActivityWrapper(Proposed_Carrier__c pc, Map<Id, VRNA__Policy__c> priorPolicies) {
        this.id = pc.Id;
        String carrier = pc.Carrier_Name__r != null ? pc.Carrier_Name__r.Name : pc.Name;
        String formattedPremium = pc.Premium__c != null ? '$' + pc.Premium__c.setScale(2).format() : '';
        this.subject = carrier + ' - ' + formattedPremium;
        this.description = pc.Comments__c;
        this.activityType = 'Quote';
        this.createdDate = pc.CreatedDate;
        this.type = 'Quote';
        this.status = pc.Status__c;
        this.premium = pc.Premium__c;
        this.term = pc.Policy_Term__c;
        this.carrierName = carrier;
    }

    /**
     * @description       : Constructor for the VRNA__Change_Request_Endorsement__c wrapper (Policy Changes)
     * @param cre         : The VRNA__Change_Request_Endorsement__c object
     * @param priorPolicies : The map of prior policies
     */
    public RI_ActivityWrapper(VRNA__Change_Request_Endorsement__c cre, Map<Id, VRNA__Policy__c> priorPolicies) {
        this.id = cre.Id;
        this.subject = 'Policy Change - ' + cre.Name + (cre.VRNA__Type__c != null ? ' - ' + cre.VRNA__Type__c : '');
        this.description = cre.VRNA__Description__c;
        this.activityType = 'PolicyChange';
        this.createdDate = cre.CreatedDate;
        this.type = 'PolicyChange';
        this.status = cre.VRNA__Status__c;
        this.endorsementEffectiveDate = cre.VRNA__Endorsement_Effective_Date__c;
        this.appUpdated = cre.VRNA__Is_Pushed__c == true;
        this.relatedToName = (priorPolicies != null && priorPolicies.containsKey(cre.VRNA__Policy__c))
            ? priorPolicies.get(cre.VRNA__Policy__c).Name
            : 'Self';
        this.relatedToId = cre.VRNA__Policy__c;
        this.assignedTo = cre.CreatedBy.Name;
        this.assignedToId = cre.CreatedById;
    }
}
