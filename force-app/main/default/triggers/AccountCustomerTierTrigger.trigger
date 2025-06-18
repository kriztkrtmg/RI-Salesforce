/**
 * @description       : Trigger to handle Account Customer Tier updates
 * @author            : Sumee
 * @group             :
 * @last modified on  : 06-16-2025
 * @last modified by  : Sumee
 **/
trigger AccountCustomerTierTrigger on Account(after insert, after update) {
    RI_AccountCustomerTierHandler.processRecords(Trigger.new, Trigger.oldMap);
}
