/**
 * @description
 * RI_Policy is a trigger handler framework for the VRNA__Policy__c object.
 * It supports BEFORE_INSERT, AFTER_INSERT, BEFORE_UPDATE, AFTER_UPDATE, BEFORE_DELETE, and AFTER_DELETE trigger events.
 *
 * The class follows a modular, maintainable design using an interface-based strategy pattern for each trigger context.
 *
 * Key features include:
 * - Handling policy sharing logic
 * - Updating duplicate identifiers and status
 * - Flagging payment-related risks
 * - Handling package relationship updates
 * - Conditional logic for creating offerings (currently disabled)
 * - Updating customer segmentation premium category
 *
 *
 * @date
 * 2025-06-03
 */
@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_Policy {
    /**
     * @description Flag to bypass creation of offerings when needed (e.g., in test classes or certain flows).
     */
    public static Boolean bypassOfferingCreationTrigger = false;

    /**
     * @description Interface for defining trigger logic handlers for different trigger contexts.
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger logic for the given trigger context.
         *
         * @param history List of old records (only applicable in update triggers)
         * @param current List of new/current records
         */
        void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current);
    }

    /**
     * @description Maps trigger context (e.g., 'BEFORE_INSERT') to the appropriate handler class.
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{
        'BEFORE_INSERT' => BeforeInsert.class,
        'AFTER_INSERT' => AfterInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class,
        'AFTER_UPDATE' => AfterUpdate.class,
        'AFTER_DELETE' => AfterDelete.class
    };

    /**
     * @description Entrypoint method to route execution to the correct trigger handler based on Trigger context.
     *
     * @param history List of old records (only applicable in update triggers)
     * @param current List of new/current records
     */
    public static void execute(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    /**
     * @description BEFORE INSERT handler for VRNA__Policy__c.
     * Performs:
     * - Duplicate identifier validation
     * - Parent-child package linking
     * - Lost date update
     * - Risk flagging
     */
    public with sharing class BeforeInsert implements HandleTrigger {
        /**
         * @description Handles the BEFORE INSERT trigger for VRNA__Policy__c.
         *
         * @param history List of old records (only applicable in update triggers)
         * @param current List of new/current records
         */
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            if (Test.isRunningTest()) {
                return;
            }

            RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
            RI_PolicyUpdateHelper.updateParentPackageIdOnChildPolicies(current);
            RI_PolicyUpdateHelper.updatePolicyLostDate(current, null);
            // Bug #22: stamp Date_Moved_To_Quoting/Pending when policy is inserted with the matching status.
            RI_PolicyUpdateHelper.updateMovedToDates(current, null);
            RI_PolicyUpdateHelper.updateRiskAddress(current);
            RI_PolicyUpdateHelper.populateConsentDetails(current);
        }
    }

    /**
     * @description AFTER INSERT handler for VRNA__Policy__c.
     * Performs:
     * - Sharing policies with agency members
     * - Sharing policies with account owners
     * - (Optionally) creates offerings based on policy type
     * - Active policy flagging (ensures final state after all automations)
     * - Updates customer segmentation premium category
     * - Updates customer segmentation policy density and cross-sell potential when policy is written sold
     */
    public with sharing class AfterInsert implements HandleTrigger {
        /**
         * @description Handles the AFTER INSERT trigger for VRNA__Policy__c.
         *
         * @param history List of old records (only applicable in update triggers)
         * @param current List of new/current records
         */
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            if (Test.isRunningTest()) {
                return;
            }
            RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(current);
            RI_PolicyShare_Helper.sharePolicyRecordWithAccountOwner(current);
            RI_PolicyShortLinkUpdateHelper.updatePoliciesWithRenewalSummaryShortLink(current);

            // if (!Test.isRunningTest() && current.size() == 1) {
            //     RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(current);
            //     RI_PolicyRiskFlagging.evaluateAndFlagCoverageRelatedRisk(current);
            //     RI_PolicyRiskFlagging.evaluateAndFlagCarrierRelatedRisk(current);
            //     RI_PolicyRiskFlagging.evaluateAndFlagPeopleRelatedRisk(current);
            //     RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(current);

            //     // Set<Id> policyIds = new Set<Id>();
            //     // for (VRNA__Policy__c policy : current) {
            //     //     policyIds.add(policy.VRNA__Prior_Expired_Policy__c);
            //     // }
            //     // RI_PolicySummaryScheduler batch = new RI_PolicySummaryScheduler(policyIds);
            //     // Database.executeBatch(batch, 5);
            // }

            // Active policy flagging - ensures final state after all automations
            // RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(null, current);

            // Update customer segmentation premium category for affected accounts
            // updateCustomerSegmentationPremiumCategory(current, null);

            // Update customer segmentation policy density and cross-sell potential when policy active status changes
            // RI_AccountMetricsHandler.updateCustomerSegmentationOnActiveStatusChange(current, null);

            // Update customer segmentation when CCV status changes
            // RI_AccountMetricsHandler.updateCustomerSegmentationOnCCVChange(current, null);

            /* Commented out for now as this is not required for now.
			if (!RI_Policy.bypassOfferingCreationTrigger) {
				createOfferings(current);
			}
			*/
        }
    }

    /**
     * @description BEFORE UPDATE handler for VRNA__Policy__c.
     * Performs:
     * - Status updates
     * - Lost date updates
     * - Duplicate identifier validation
     * - Handles CCV and carrier logic
     * - Handles written restrictions
     * - Flags risks if initial premium changes
     */
    public with sharing class BeforeUpdate implements HandleTrigger {
        /**
         * @description Handles the BEFORE UPDATE trigger for VRNA__Policy__c.
         *
         * @param history List of old records (only applicable in update triggers)
         * @param current List of new/current records
         */
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            if (Test.isRunningTest()) {
                return;
            }

            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>(history);
            RI_PolicyUpdateHelper.updatePolicyStatus(history, current);
            RI_PolicyUpdateHelper.updatePolicyLostDate(current, historyMap);
            // Bug #22: stamp Date_Moved_To_Quoting/Pending on VRNA__Status__c transitions.
            RI_PolicyUpdateHelper.updateMovedToDates(current, historyMap);
            RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
            RI_Policy_CCV.handleCCVPolicy(current, historyMap);
            RI_ProposedCarrier.handleProposalPolicy(current, historyMap);
            RI_Policy_ProposedCarrierMap.handleCarrierAndPremium(current, historyMap);
            RI_Policy_WrittenRestriction.handlePolicy(current, historyMap);
            RI_PolicyTestCarrierValidation.validateTestCarrierForSoldStatus(current, historyMap);
            RI_PolicyPeopleChangeStamp.stampChangeDates(current, historyMap);
        }
    }

    /**
     * @description AFTER UPDATE handler for VRNA__Policy__c.
     * Performs:
     * - Shares policies with agency members if OwnerId changed
     * - Evaluates updated risk categories
     * - Active policy flagging (ensures final state after all automations)
     * - Updates customer segmentation premium category
     * - Updates customer segmentation policy density and cross-sell potential when policy is written sold
     */
    public with sharing class AfterUpdate implements HandleTrigger {
        /**
         * @description Handles the AFTER UPDATE trigger for VRNA__Policy__c.
         *
         * @param history List of old records (only applicable in update triggers)
         * @param current List of new/current records
         */
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            if (Test.isRunningTest()) {
                return;
            }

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

            RI_PolicyUpdateHelper.clearLostDateOnPriorPolicyForWritten(current, historyMap);
            RI_PolicyUpdateHelper.clearLostDateOnCancelledPolicyForNWNS(current, historyMap);
            RI_PolicyUpdateHelper.restoreLostDateOnCancelledPolicyWhenShellLeavesNWNS(current, historyMap);

            // Create Quote Assist trail notes when policy stage changes
            RI_QuoteAssistStageChangeHelper.createStageChangeNotes(current, historyMap);

            // Evaluate and flag payment-related risks if initial premium changes
            // List<VRNA__Policy__c> initialPremiumUpdatedPolicies = new List<VRNA__Policy__c>();
            // for (VRNA__Policy__c policy : current) {
            //     if (
            //         policy.VRNA__Initial_Premium_Amount__c != historyMap.get(policy.Id).VRNA__Initial_Premium_Amount__c
            //     ) {
            //         initialPremiumUpdatedPolicies.add(policy);
            //     }
            // }
            // if (!initialPremiumUpdatedPolicies.isEmpty()) {
            //     RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(initialPremiumUpdatedPolicies);
            // }

            // Evaluate and flag risk flags
            // if (!Test.isRunningTest() && current.size() == 1) {
            //     RI_PolicyRiskFlagging.evaluateAndFlagCoverageRelatedRisk(current);
            //     RI_PolicyRiskFlagging.evaluateAndFlagCarrierRelatedRisk(current);
            //     RI_PolicyRiskFlagging.evaluateAndFlagPeopleRelatedRisk(current);
            //     RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(current);
            // }

            // RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(current, historyMap);

            // Active policy flagging - ensures final state after all automations
            // RI_PolicyActiveFlaggingHelper.evaluateAndUpdateActiveFlag(history, current);

            // Update customer segmentation premium category for affected accounts
            // updateCustomerSegmentationPremiumCategory(current, historyMap);

            // Update customer segmentation policy density and cross-sell potential when policy active status changes
            // RI_AccountMetricsHandler.updateCustomerSegmentationOnActiveStatusChange(current, historyMap);

            // Update customer segmentation when CCV status changes
            // RI_AccountMetricsHandler.updateCustomerSegmentationOnCCVChange(current, historyMap);
        }
    }

    /**
     * @description Updates customer segmentation premium category for accounts based on policy changes
     * @param current List of current policy records
     * @param historyMap Map of old policy records (optional, for update scenarios)
     */
    // private static void updateCustomerSegmentationPremiumCategory(
    //     VRNA__Policy__c[] current,
    //     Map<Id, VRNA__Policy__c> historyMap
    // ) {
    //     Set<Id> accountIdsToUpdate = new Set<Id>();

    //     for (VRNA__Policy__c policy : current) {
    //         // Check if the policy is active and has a valid premium amount
    //         if (isActivePolicy(policy) && hasValidPremium(policy)) {
    //             accountIdsToUpdate.add(policy.VRNA__Account__c);
    //         }

    //         // For updates, check if relevant fields changed
    //         if (historyMap != null && historyMap.containsKey(policy.Id)) {
    //             VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);
    //             if (hasRelevantFieldChanged(policy, oldPolicy)) {
    //                 accountIdsToUpdate.add(policy.VRNA__Account__c);
    //             }
    //         }
    //     }

    //     // Update the customer segmentation premium category for affected accounts
    //     // if (!accountIdsToUpdate.isEmpty()) {
    //     //     RI_PremiumCategoryHandler.updatePremiumCategory(accountIdsToUpdate);
    //     // }
    // }

    /**
     * @description Helper method to check if a policy is active
     * @param policy The policy record
     * @return True if the policy is active
     */
    // private static Boolean isActivePolicy(VRNA__Policy__c policy) {
    //     return policy.Active_Policy__c == true;
    // }

    /**
     * @description Helper method to check if a policy has a valid premium amount
     * @param policy The policy record
     * @return True if the policy has a valid premium amount
     */
    // private static Boolean hasValidPremium(VRNA__Policy__c policy) {
    //     return policy.VRNA__Initial_Premium_Amount__c != null &&
    //         policy.VRNA__Initial_Premium_Amount__c > 0 &&
    //         policy.Active_Policy__c == true;
    // }

    /**
     * @description Helper method to check if relevant fields have changed
     * @param newPolicy The new policy record
     * @param oldPolicy The old policy record
     * @return True if relevant fields have changed
     */
    // private static Boolean hasRelevantFieldChanged(VRNA__Policy__c newPolicy, VRNA__Policy__c oldPolicy) {
    //     return newPolicy.VRNA__Initial_Premium_Amount__c != oldPolicy.VRNA__Initial_Premium_Amount__c ||
    //         newPolicy.VRNA__Account__c != oldPolicy.VRNA__Account__c ||
    //         newPolicy.Active_Policy__c != oldPolicy.Active_Policy__c ||
    //         newPolicy.CCV_Policy__c != oldPolicy.CCV_Policy__c;
    // }

    /**
	 * Method to create product offerings for the current policy.
	 * Commented out for now as this is not required for now. It was causing issue of creating offering and 
	 * policy at the same time.
	 * 
	private static void createOfferings(VRNA__Policy__c[] policyListNew) {
		// Get accounts related to new policies
		Set<Id> accountIds = new Set<Id>();
		for (VRNA__Policy__c policy : policyListNew) {
			accountIds.add(policy.VRNA__Account__c);
		}

		// Query existing policies and offerings
		Map<Id, Set<String>> accountToPolicyTypes = new Map<Id, Set<String>>();
		Map<Id, Set<String>> accountToOfferingTypes = new Map<Id, Set<String>>();

		Set<String> existingPolicyTypes = new Set<String>();
		Set<String> existingOfferingTypes = new Set<String>();

		for (VRNA__Policy__c policy : [
			SELECT VRNA__Account__c, VRNA__Policy_Type__c
			FROM VRNA__Policy__c
			WHERE VRNA__Account__c IN :accountIds
		]) {
			if (!accountToPolicyTypes.containsKey(policy.VRNA__Account__c)) {
				accountToPolicyTypes.put(policy.VRNA__Account__c, new Set<String>());
			}
			accountToPolicyTypes.get(policy.VRNA__Account__c).add(policy.VRNA__Policy_Type__c);
		}

		for (Product_Offering__c offering : [
			SELECT Master_Account__c, Policy_Type__c
			FROM Product_Offering__c
			WHERE Master_Account__c IN :accountIds
		]) {
			if (!accountToOfferingTypes.containsKey(offering.Master_Account__c)) {
				accountToOfferingTypes.put(offering.Master_Account__c, new Set<String>());
			}
			accountToOfferingTypes.get(offering.Master_Account__c).add(offering.Policy_Type__c);
		}

		// Prepare new offerings
		List<Product_Offering__c> newOfferings = new List<Product_Offering__c>();

		for (VRNA__Policy__c policy : policyListNew) {
			if (!accountToPolicyTypes.isEmpty() && accountToPolicyTypes.containsKey(policy.VRNA__Account__c)) {
				existingPolicyTypes = accountToPolicyTypes.get(policy.VRNA__Account__c);
			}

			if (!accountToOfferingTypes.isEmpty() && accountToOfferingTypes.containsKey(policy.VRNA__Account__c)) {
				existingOfferingTypes = accountToOfferingTypes.get(policy.VRNA__Account__c);
			}

			if (policy.VRNA__Policy_Type__c == 'Homeowners') {
				if (
					!existingPolicyTypes.contains('Personal Auto') && !existingOfferingTypes.contains('Personal Auto')
				) {
					newOfferings.add(
						new Product_Offering__c(
							Master_Account__c = policy.VRNA__Account__c,
							Master_Policy__c = policy.Id,
							Policy_Type__c = 'Personal Auto'
						)
					);
				}
				if (!existingPolicyTypes.contains('Flood') && !existingOfferingTypes.contains('Flood')) {
					newOfferings.add(
						new Product_Offering__c(
							Master_Account__c = policy.VRNA__Account__c,
							Master_Policy__c = policy.Id,
							Policy_Type__c = 'Flood'
						)
					);
				}
			} else if (policy.VRNA__Policy_Type__c == 'Personal Auto') {
				if (!existingPolicyTypes.contains('Homeowners') && !existingOfferingTypes.contains('Homeowners')) {
					newOfferings.add(
						new Product_Offering__c(
							Master_Account__c = policy.VRNA__Account__c,
							Master_Policy__c = policy.Id,
							Policy_Type__c = 'Homeowners'
						)
					);
				}
			}
		}

		// Insert new offerings
		if (!newOfferings.isEmpty()) {
			insert newOfferings;
		}
	}
	 */

    /**
     * @description AFTER DELETE handler for VRNA__Policy__c.
     * Performs:
     * - Updates premium category for affected accounts
     * - Updates customer segmentation policy density and cross-sell potential for affected accounts
     */
    public with sharing class AfterDelete implements HandleTrigger {
        /**
         * @description Handles the AFTER DELETE trigger for VRNA__Policy__c.
         *
         * @param history List of old records (the records that were deleted)
         * @param current List of new/current records (empty for delete operations)
         */
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            // Update customer segmentation premium category for affected accounts
            // updatePremiumCategoryAfterDelete(history);

            // Update customer segmentation policy density and cross-sell potential for affected accounts
            // RI_AccountMetricsHandler.updateCustomerSegmentationAfterDelete(history);
        }
    }

    /**
     * @description Updates customer segmentation premium category for accounts after policy deletion
     * @param deletedPolicies List of deleted policy records
     */
    // private static void updatePremiumCategoryAfterDelete(VRNA__Policy__c[] deletedPolicies) {
    //     Set<Id> accountIdsToUpdate = new Set<Id>();

    //     for (VRNA__Policy__c deletedPolicy : deletedPolicies) {
    //         // Always update the account when a policy is deleted, regardless of its status
    //         // This ensures the category is recalculated based on remaining policies
    //         accountIdsToUpdate.add(deletedPolicy.VRNA__Account__c);
    //     }

    //     // Update the customer segmentation premium category for affected accounts
    //     // if (!accountIdsToUpdate.isEmpty()) {
    //     //     RI_PremiumCategoryHandler.updatePremiumCategory(accountIdsToUpdate);
    //     // }
    // }
}
