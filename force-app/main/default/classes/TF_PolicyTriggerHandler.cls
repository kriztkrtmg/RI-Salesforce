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
        // Update Agency and Branch from Account if not already populated
        TF_PolicyFieldUpdateService.updateAgencyAndBranch(newPolicies, null);

        //Update Commission Status for late submissions
        TF_PolicyFieldUpdateService.updateCommissionStatus(newPolicies, null);

        // Migrated from RI_Policy.BeforeInsert
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) newPolicies;
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policies);
        RI_PolicyUpdateHelper.updateParentPackageIdOnChildPolicies(policies);
        RI_PolicyUpdateHelper.updatePolicyLostDate(policies, null);
        RI_PolicyUpdateHelper.updateRiskAddress(policies);
        RI_PolicyUpdateHelper.populateConsentDetails(policies);
    }

    /**
     * @description Handles before-update logic, such as triggering other actions.
     * @param newPolicies List of newly updated VRNA__Policy__c records.
     * @param oldPoliciesMap Map of old VRNA__Policy__c records by ID.
     */
    public override void beforeUpdate(List<SObject> newPolicies, Map<Id, SObject> oldPoliciesMap) {
        // Update Agency and Branch from Account if not already populated
        TF_PolicyFieldUpdateService.updateAgencyAndBranch(newPolicies, oldPoliciesMap);

        // Update Policy Term and Expiration Date based on changes
        TF_PolicyFieldUpdateService.updatePolicyTermAndExpiration(newPolicies, oldPoliciesMap);

        // Update Commission Status for late submissions
        TF_PolicyFieldUpdateService.updateCommissionStatus(newPolicies, oldPoliciesMap);

        // Update Follow Up Count when Follow Up Date is updated
        TF_PolicyFieldUpdateService.updateFollowUpCount(newPolicies, oldPoliciesMap);

        // Migrated from RI_Policy.BeforeUpdate
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) newPolicies;
        Map<Id, VRNA__Policy__c> oldPolicyMap = (Map<Id, VRNA__Policy__c>) oldPoliciesMap;
        List<VRNA__Policy__c> oldPolicies = oldPolicyMap.values();
        RI_PolicyUpdateHelper.updatePolicyStatus(oldPolicies, policies);
        RI_PolicyUpdateHelper.updatePolicyLostDate(policies, oldPolicyMap);
        RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(policies);
        RI_Policy_CCV.handleCCVPolicy(policies, oldPolicyMap);
        RI_ProposedCarrier.handleProposalPolicy(policies, oldPolicyMap);
        RI_Policy_ProposedCarrierMap.handleCarrierAndPremium(policies, oldPolicyMap);
        RI_Policy_WrittenRestriction.handlePolicy(policies, oldPolicyMap);
        RI_PolicyTestCarrierValidation.validateTestCarrierForSoldStatus(policies, oldPolicyMap);
    }

    /**
     * @description Handles before-delete logic, such as triggering other actions.
     * @param oldPolicies List of deleted VRNA__Policy__c records.
     */
    // public override void beforeDelete(List<SObject> oldPolicies) {
    // }

    /**
     * @description Handles post-insert logic — sharing and short link generation.
     * Migrated from RI_Policy.AfterInsert.
     * @param newPolicies List of newly inserted VRNA__Policy__c records.
     */
    public override void afterInsert(List<SObject> newPolicies) {
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) newPolicies;
        RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(policies);
        RI_PolicyShare_Helper.sharePolicyRecordWithAccountOwner(policies);
        RI_PolicyShortLinkUpdateHelper.updatePoliciesWithRenewalSummaryShortLink(policies);
    }

    /**
     * @description Handles post-update logic — re-shares policies when owner changes.
     * Migrated from RI_Policy.AfterUpdate.
     * @param newPolicies List of newly updated VRNA__Policy__c records.
     * @param oldPoliciesMap Map of old VRNA__Policy__c records by ID.
     */
    public override void afterUpdate(List<SObject> newPolicies, Map<Id, SObject> oldPoliciesMap) {
        List<VRNA__Policy__c> ownerUpdatedPolicies = new List<VRNA__Policy__c>();
        for (SObject sobj : newPolicies) {
            VRNA__Policy__c policy = (VRNA__Policy__c) sobj;
            VRNA__Policy__c oldPolicy = (VRNA__Policy__c) oldPoliciesMap.get(policy.Id);
            if (policy.OwnerId != oldPolicy.OwnerId) {
                ownerUpdatedPolicies.add(policy);
            }
        }
        if (!ownerUpdatedPolicies.isEmpty()) {
            RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(ownerUpdatedPolicies);
        }
    }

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
