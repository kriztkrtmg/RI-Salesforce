trigger RI_Policy_UpdateCustomEffectiveDate_Trigger on VRNA__Policy__c (before insert, before update) {
    for (VRNA__Policy__c policy : Trigger.new) {
        // Check if the Effective Date field has changed and is not null
        if ((Trigger.isUpdate && policy.VRNA__Effective_Date__c != Trigger.oldMap.get(policy.Id).VRNA__Effective_Date__c) ||
            (Trigger.isInsert && policy.VRNA__Effective_Date__c != null)) {
            // Update the Custom Effective Date field with the same value as Effective Date
            policy.Custom_Effective_Date__c = String.valueOf(policy.VRNA__Effective_Date__c);
        }
        // Additional condition to check if Custom Effective Date field is null
        else if (Trigger.isUpdate && policy.Custom_Effective_Date__c == null) {
            // Update the Custom Effective Date field with the same value as Effective Date
            policy.Custom_Effective_Date__c = String.valueOf(policy.VRNA__Effective_Date__c);
        }
    }
}