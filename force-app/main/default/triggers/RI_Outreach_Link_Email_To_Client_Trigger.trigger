trigger RI_Outreach_Link_Email_To_Client_Trigger on Outreach__c (after update) {
    
    RI_Outreach_EmailLinkToClient.sendOutreach(Trigger.new, Trigger.old);
    RI_OutreachLinkToPolicy.updatePolicyWithLink(Trigger.new, Trigger.oldMap);
}