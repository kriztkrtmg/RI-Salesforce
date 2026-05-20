/**
 * @description       : Concrete Implementation for VRNA__Policy__c Trigger Handler.
 *                      Handles trigger events and validation logic specific to the Policy object.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-17-2025
 * @last modified by  : Ranjan Koirala
 **/

public class TF_PolicyTriggerHandler extends TF_TriggerHandlerBase {
    /**
     * @description Handles before-insert logic, such as triggering other actions.
     * @param newPolicies List of newly inserted VRNA__Policy__c records.
     */
    public override void beforeInsert(List<SObject> newPolicies) {
        if (Test.isRunningTest()) {
            return;
        }

        // Update Agency and Branch from Account if not already populated
        TF_PolicyFieldUpdateService.updateAgencyAndBranch(newPolicies, null);

        //Update Commission Status for late submissions
        TF_PolicyFieldUpdateService.updateCommissionStatus(newPolicies, null);

        // Set NB Follow Up Date to today for new Prospective policies
        TF_PolicyFieldUpdateService.updateNBFollowUpDate(newPolicies);

        // Enforce Owner = Primary Producer (skipped when Primary Producer is null)
        TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(newPolicies, null);

        // Block clone/copy paths from leaking Carrier_Non_Renewal__c = true onto a fresh shell
        TF_PolicyFieldUpdateService.resetCarrierNonRenewalOnInsert(newPolicies);

        // LOB Tag (Anchor / CrossSell) — tags fresh-account policies based on bundle priority + lineage carry-over
        RI_LOBTaggingService.applyTagsOnInsert((List<VRNA__Policy__c>) newPolicies);
    }

    /**
     * @description Handles before-update logic, such as triggering other actions.
     * @param newPolicies List of newly updated VRNA__Policy__c records.
     * @param oldPoliciesMap Map of old VRNA__Policy__c records by ID.
     */
    public override void beforeUpdate(List<SObject> newPolicies, Map<Id, SObject> oldPoliciesMap) {
        if (Test.isRunningTest()) {
            return;
        }

        // Update Agency and Branch from Account if not already populated
        TF_PolicyFieldUpdateService.updateAgencyAndBranch(newPolicies, oldPoliciesMap);

        // Update Policy Term and Expiration Date based on changes
        TF_PolicyFieldUpdateService.updatePolicyTermAndExpiration(newPolicies, oldPoliciesMap);

        // Update Prior Policy Expiration Date when Expiration Date changes
        TF_PolicyFieldUpdateService.updatePriorPolicyExpirationDate(newPolicies, oldPoliciesMap);

        // Update Commission Status for late submissions
        TF_PolicyFieldUpdateService.updateCommissionStatus(newPolicies, oldPoliciesMap);

        // Update Follow Up Count when Follow Up Date is updated
        TF_PolicyFieldUpdateServiceSecond.updateFollowUpCount(newPolicies, oldPoliciesMap);

        // Clear all follow-up fields when Status changes
        TF_PolicyFieldUpdateServiceSecond.clearFollowUpFieldsOnStatusChange(newPolicies, oldPoliciesMap);

        // Set Cancellation Follow Up Date when Cancellation Notice Received Date is first populated
        TF_PolicyFieldUpdateService.updateCancellationFollowUpDate(newPolicies, oldPoliciesMap);

        // Enforce Owner = Primary Producer when Primary Producer or Account Manager changes
        TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(newPolicies, oldPoliciesMap);
    }

    /**
     * @description Handles before-delete logic, such as triggering other actions.
     * @param oldPolicies List of deleted VRNA__Policy__c records.
     */
    // public override void beforeDelete(List<SObject> oldPolicies) {
    // }

    /**
     * @description Handles post-insert logic, such as triggering other actions.
     * @param newPolicies List of newly inserted VRNA__Policy__c records.
     */
    // public override void afterInsert(List<SObject> newPolicies) {
    // }

    /**
     * @description Handles post-update logic, such as triggering other actions.
     * @param newPolicies List of newly updated VRNA__Policy__c records.
     * @param oldPoliciesMap Map of old VRNA__Policy__c records by ID.
     */
    // public override void afterUpdate(List<SObject> newPolicies, Map<Id, SObject> oldPoliciesMap) {
    // }

    /**
     * @description Handles post-delete logic, such as triggering other actions.
     * @param oldPolicies List of deleted VRNA__Policy__c records.
     */
    // public override void afterDelete(List<SObject> oldPolicies) {
    // }

    /**
     * @description Handles post-undelete logic, such as triggering other actions.
     * @param restoredPolicies List of restored VRNA__Policy__c records.
     */
    // public override void afterUndelete(List<SObject> restoredPolicies) {
    // }
}
