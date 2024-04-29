trigger RI_Policy_UpdateCustomEffectiveDate_Trigger on VRNA__Policy__c (before insert, before update) {
    RI_Policy_UpdateCustomEffectiveDate.handleCustomEffectiveDate(Trigger.new, Trigger.oldMap);
}