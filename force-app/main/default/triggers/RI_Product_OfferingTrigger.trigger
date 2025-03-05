trigger RI_Product_OfferingTrigger on Product_Offering__c (before insert, after insert) {
    RI_Product_OfferingHandler.execute(Trigger.new);
}