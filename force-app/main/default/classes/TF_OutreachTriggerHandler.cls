/**
 * @description       : Concrete Implementation for Outreach__c Trigger Handler.
 *                      Consolidates logic from RI_Outreach_Link_Email_To_Client_Trigger
 *                      and RI_Outreach_HandleFormsTrigger.
 * @author            : Renegade Engineering
 * @group             : Trigger Framework
 * @last modified on  : 03-04-2026
 * @last modified by  : Renegade Engineering
 **/

public class TF_OutreachTriggerHandler extends TF_TriggerHandlerBase {
    /**
     * @description Handles post-insert logic — processes outreach forms.
     * Migrated from RI_Outreach_HandleFormsTrigger.
     * @param newRecords List of newly inserted Outreach__c records.
     */
    public override void afterInsert(List<SObject> newRecords) {
        RI_Outreach_HandleForms.handleOutreachForms((List<Outreach__c>) newRecords);
    }

    /**
     * @description Handles post-update logic — sends outreach emails and updates policy links.
     * Migrated from RI_Outreach_Link_Email_To_Client_Trigger.
     * @param newRecords List of newly updated Outreach__c records.
     * @param oldRecordsMap Map of old Outreach__c records by ID.
     */
    public override void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap) {
        List<Outreach__c> newOutreaches = (List<Outreach__c>) newRecords;
        List<Outreach__c> oldOutreaches = oldRecordsMap != null
            ? (List<Outreach__c>) oldRecordsMap.values()
            : new List<Outreach__c>();
        Map<Id, Outreach__c> oldOutreachMap = oldRecordsMap != null
            ? (Map<Id, Outreach__c>) oldRecordsMap
            : new Map<Id, Outreach__c>();
        RI_Outreach_EmailLinkToClient.sendOutreach(newOutreaches, oldOutreaches);
        RI_OutreachLinkToPolicy.updatePolicyWithLink(newOutreaches, oldOutreachMap);
    }
}
