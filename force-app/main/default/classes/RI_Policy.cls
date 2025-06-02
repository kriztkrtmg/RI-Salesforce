@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity, PMD.ApexCRUDViolation')
public with sharing class RI_Policy {
    public static Boolean bypassOfferingCreationTrigger = false;

    interface HandleTrigger {
        void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current);
    }

    static Map<String, Type> handlerMap = new Map<String, Type>{
        'BEFORE_INSERT' => BeforeInsert.class,
        'AFTER_INSERT' => AfterInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class,
        'AFTER_UPDATE' => AfterUpdate.class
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
            updateParentPackageIdOnChildPolicies(current);
            updatePolicyLostDate(current, null);
            RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(current);
        }
    }

    public with sharing class AfterInsert implements HandleTrigger {
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            if (!Test.isRunningTest()) {
                RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(current);
            }
            RI_PolicyShare_Helper.sharePolicyRecordWithAccountOwner(current);

            /* Commented out for now as this is not required for now.
			if (!RI_Policy.bypassOfferingCreationTrigger) {
				createOfferings(current);
			}
				*/
        }
    }

    public with sharing class BeforeUpdate implements HandleTrigger {
        public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>(history);
            updatePolicyStatus(history, current);
            updatePolicyLostDate(current, historyMap);
            RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
            RI_Policy_CCV.handleCCVPolicy(current, historyMap);
            RI_ProposedCarrier.handleProposalPolicy(current, historyMap);
            RI_Policy_ProposedCarrierMap.handleCarrierAndPremium(current, historyMap);
            RI_Policy_WrittenRestriction.handlePolicy(current, historyMap);

            List<VRNA__Policy__c> initialPremiumUpdatedPolicies = new List<VRNA__Policy__c>();
            for (VRNA__Policy__c policy : current) {
                if (
                    policy.VRNA__Initial_Premium_Amount__c != historyMap.get(policy.Id).VRNA__Initial_Premium_Amount__c
                ) {
                    initialPremiumUpdatedPolicies.add(policy);
                }
            }
            if (!initialPremiumUpdatedPolicies.isEmpty()) {
                RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(initialPremiumUpdatedPolicies);
            }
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

    private static void updateParentPackageIdOnChildPolicies(VRNA__Policy__c[] policyListNew) {
        List<String> uniqueIds = new List<String>();
        Map<String, Id> parentPackageMap = new Map<String, Id>();
        for (VRNA__Policy__c policy : policyListNew) {
            if (policy.Parent_Child_Relation_Id__c != null && policy.VRNA__Package_Type__c == 'Package LOB') {
                uniqueIds.add(policy.Parent_Child_Relation_Id__c);
            }
        }
        if (!uniqueIds.isEmpty()) {
            List<VRNA__Policy__c> parentPackage = [
                SELECT Id, Parent_Child_Relation_Id__c
                FROM VRNA__Policy__c
                WHERE
                    VRNA__LOBs_Parent_Policy__c = NULL
                    AND VRNA__Package_Type__c = 'Package Parent'
                    AND Parent_Child_Relation_Id__c IN :uniqueIds
            ];

            for (VRNA__Policy__c parent : parentPackage) {
                parentPackageMap.put(parent.Parent_Child_Relation_Id__c, parent.Id);
            }
            for (VRNA__Policy__c policy : policyListNew) {
                if (parentPackageMap.containsKey(policy.Parent_Child_Relation_Id__c)) {
                    policy.VRNA__LOBs_Parent_Policy__c = parentPackageMap.get(policy.Parent_Child_Relation_Id__c);
                }
            }
        }
    }

    /**
     * Method to update the Policy status comparing the effective date and expiration date
     */
    private static void updatePolicyStatus(VRNA__Policy__c[] policyListOld, VRNA__Policy__c[] policyListNew) {
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>(policyListOld);
        for (VRNA__Policy__c policy : policyListNew) {
            if (
                (policy.VRNA__Cancellation_Date__c != oldPolicyMap.get(policy.Id).VRNA__Cancellation_Date__c ||
                policy.VRNA__Effective_Date__c != oldPolicyMap.get(policy.Id).VRNA__Effective_Date__c) &&
                policy.VRNA__Cancellation_Date__c != null &&
                policy.VRNA__Effective_Date__c != null &&
                policy.VRNA__Cancellation_Date__c <= policy.VRNA__Effective_Date__c
            ) {
                policy.VRNA__Status__c = 'Flat Cancelled';
            }
        }
    }

    /**
     * Method to update the Policy Lost Date based on the policy status change
     * Only updates Lost Date if the status has changed from previous value
     * Business Rules:
     * - If policy status is 'Cancelled', Lost Date is set to Cancellation Date
     * - If policy status is 'Not Written (Not Sold)' or 'Flat Cancelled', Lost Date is set to Expiration Date
     */
    public static void updatePolicyLostDate(VRNA__Policy__c[] policies, Map<Id, VRNA__Policy__c> oldMap) {
        if (policies == null || policies.isEmpty()) {
            return;
        }
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldMap != null ? oldMap.get(policy.Id) : null;
            if (oldMap == null || (oldPolicy != null && policy.VRNA__Status__c != oldPolicy.VRNA__Status__c)) {
                switch on policy.VRNA__Status__c {
                    when 'Cancelled', 'Flat Cancelled' {
                        policy.Lost_Date__c = policy.VRNA__Cancellation_Date__c;
                    }
                    when 'Not Written (Not Sold)' {
                        policy.Lost_Date__c = policy.VRNA__Expiration_Date__c;
                    }
                }
            }
        }
    }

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
}
