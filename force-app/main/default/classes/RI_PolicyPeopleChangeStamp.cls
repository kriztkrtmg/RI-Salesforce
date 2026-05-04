/**
 * @description
 * Stamps Producer_Changed_Date__c, CSR_Changed_Date__c, and
 * Account_Manager_Changed_Date__c on VRNA__Policy__c when the Primary Producer,
 * Customer Service Representative, or Account Manager changes.
 * Drives the "Recent_Change_in_Producer" / "Recent_Change_in_Service_Staff"
 * People Related Risk flags via RI_PeopleRelatedRiskFlaggingHelper (180-day window).
 */
public with sharing class RI_PolicyPeopleChangeStamp {
    /**
     * @description Stamps change dates for policies where the producer or CSR changed.
     * Must be invoked from a BEFORE UPDATE trigger context so the assigned values
     * persist with the in-flight DML rather than requiring a follow-up update.
     *
     * @param current List of policy records being updated
     * @param historyMap Map of prior policy state keyed by Id
     */
    public static void stampChangeDates(List<VRNA__Policy__c> current, Map<Id, VRNA__Policy__c> historyMap) {
        if (current == null || current.isEmpty() || historyMap == null) {
            return;
        }

        Date today = Date.today();

        for (VRNA__Policy__c policy : current) {
            VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);
            if (oldPolicy == null) {
                continue;
            }

            if (policy.VRNA__Primary_Producer__c != oldPolicy.VRNA__Primary_Producer__c) {
                policy.Producer_Changed_Date__c = today;
            }

            if (policy.Customer_Service_Representative__c != oldPolicy.Customer_Service_Representative__c) {
                policy.CSR_Changed_Date__c = today;
            }

            if (policy.VRNA__Account_Manager__c != oldPolicy.VRNA__Account_Manager__c) {
                policy.Account_Manager_Changed_Date__c = today;
            }
        }
    }
}
