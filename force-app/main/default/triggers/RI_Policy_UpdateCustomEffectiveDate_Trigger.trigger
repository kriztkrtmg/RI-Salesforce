trigger RI_Policy_UpdateCustomEffectiveDate_Trigger on VRNA__Policy__c (before insert, before update) {
    //if (Trigger.isBefore && (Trigger.isInsert || Trigger.isUpdate)) {
    //    RI_Policy_UpdateCustomEffectiveDate.handleCustomEffectiveDate(Trigger.new, Trigger.oldMap);
    //}
    RI_Policy_UpdateCustomEffectiveDate.handleCustomEffectiveDate(Trigger.new, Trigger.oldMap);
}