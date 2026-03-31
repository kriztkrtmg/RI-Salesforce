/**
 * @description
 * DEPRECATED: This class is no longer invoked from any trigger as of the trigger consolidation migration.
 * All Policy trigger logic is now handled by TF_PolicyTriggerHandler via TF_TriggerHandlerFactory.
 * The execute() method and inner handler classes below are dead code.
 * Retained temporarily for reference during validation — safe to remove once TF_PolicyTriggerHandler
 * is confirmed stable in all environments.
 *
 * @date
 * 2025-06-03
 */
@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_Policy {
    public static Boolean bypassOfferingCreationTrigger = false;

    interface HandleTrigger {
        void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current);
    }

    static Map<String, Type> handlerMap = new Map<String, Type>{
        'BEFORE_INSERT' => BeforeInsert.class,
        'AFTER_INSERT' => AfterInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class,
        'AFTER_UPDATE' => AfterUpdate.class,
        'AFTER_DELETE' => AfterDelete.class
    };

    public static void execute(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    public with sharing class BeforeInsert implements HandleTrigger {
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
            RI_PolicyUpdateHelper.updateParentPackageIdOnChildPolicies(current);
            RI_PolicyUpdateHelper.updatePolicyLostDate(current, null);
            RI_PolicyUpdateHelper.updateRiskAddress(current);
            RI_PolicyUpdateHelper.populateConsentDetails(current);
        }
    }

    public with sharing class AfterInsert implements HandleTrigger {
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(current);
            RI_PolicyShare_Helper.sharePolicyRecordWithAccountOwner(current);
            RI_PolicyShortLinkUpdateHelper.updatePoliciesWithRenewalSummaryShortLink(current);
        }
    }

    public with sharing class BeforeUpdate implements HandleTrigger {
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>(history);
            RI_PolicyUpdateHelper.updatePolicyStatus(history, current);
            RI_PolicyUpdateHelper.updatePolicyLostDate(current, historyMap);
            RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
            RI_Policy_CCV.handleCCVPolicy(current, historyMap);
            RI_ProposedCarrier.handleProposalPolicy(current, historyMap);
            RI_Policy_ProposedCarrierMap.handleCarrierAndPremium(current, historyMap);
            RI_Policy_WrittenRestriction.handlePolicy(current, historyMap);
            RI_PolicyTestCarrierValidation.validateTestCarrierForSoldStatus(current, historyMap);
        }
    }

    public with sharing class AfterUpdate implements HandleTrigger {
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            List<VRNA__Policy__c> ownerUpdatedPolicies = new List<VRNA__Policy__c>();
            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>(history);
            for (VRNA__Policy__c policy : current) {
                if (policy.OwnerId != historyMap.get(policy.Id).OwnerId) {
                    ownerUpdatedPolicies.add(policy);
                }
            }
            if (!ownerUpdatedPolicies.isEmpty()) {
                RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(ownerUpdatedPolicies);
            }
        }
    }

    public with sharing class AfterDelete implements HandleTrigger {
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
        }
    }
}
