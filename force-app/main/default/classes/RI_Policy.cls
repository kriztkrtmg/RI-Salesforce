@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Policy {
	interface HandleTrigger {
		void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current);
	}

	static Type[] vTable = new List<Type>{
		BeforeInsert.class, // Before Insert
		AfterInsert.class, // After Insert
		BeforeUpdate.class, // Before Update
		AfterUpdate.class, // After Update
		DoNothing.class, // Before Delete
		DoNothing.class, // After Delete
		DoNothing.class, // Before Undelete
		DoNothing.class // After Undelete
	};

	public static void execute(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
		((HandleTrigger) (vTable[
					(Trigger.isBefore ? 0 : 1) +
					(Trigger.isInsert ? 0 : Trigger.isUpdate ? 2 : Trigger.isDelete ? 4 : 6)
				]
				.newInstance()))
			.handle(history, current);
	}

	public with sharing class DoNothing implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			sharePoliciesWithAgencyMembers(current);
			sharePolicyRecordWithAccountOwner(current);
		}
	}

	public with sharing class BeforeUpdate implements HandleTrigger {
		public void handle(VRNA__Policy__c[] history, VRNA__Policy__c[] current) {
			Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>(history);
			updatePolicyStatus(history, current);
			RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(current);
			RI_Policy_CCV.handleCCVPolicy(current, historyMap);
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
			if (ownerUpdatedPolicies.size() > 0){
				sharePoliciesWithAgencyMembers(ownerUpdatedPolicies);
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
	 * Method to share the Policy record that
	 * was inserted with Account Owner if the
	 * Account Owner is different that Policy Owner
	 */
	private static void sharePolicyRecordWithAccountOwner(VRNA__Policy__c[] policyList) {
		Set<Id> accountIds = new Set<Id>();
		for (VRNA__Policy__c policy : policyList) {
			accountIds.add(policy.VRNA__Account__c);
		}

		if (accountIds.size() > 0) {
			Map<Id, Account> accountMap = new Map<Id, Account>(
				[
					SELECT Id, OwnerId
					FROM Account
					WHERE Id IN :accountIds
				]
			);

			List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();

			for (VRNA__Policy__c policy : policyList) {
				Account account = accountMap.get(policy.VRNA__Account__c);
				if (account != null && account.OwnerId != policy.OwnerId) {
					policyShareList.add(
						new VRNA__Policy__Share(
							ParentId = policy.Id,
							UserOrGroupId = account.OwnerId,
							RowCause = 'Manual',
							AccessLevel = 'Edit'
						)
					);
				}
			}

			if (policyShareList.size() > 0) {
				new RI_WO_Policy().insertPolicyShareObjects(policyShareList);
			}
		}
	}

	/**
	 * Method to share Policy records with Agency Members
	 */
	private static void sharePoliciesWithAgencyMembers(VRNA__Policy__c[] policyList) {
		// Listing out all the policy's owner Ids
		Set<Id> policyOwnerIdsSet = new Set<Id>();
		for (VRNA__Policy__c policy : policyList) {
			policyOwnerIdsSet.add(policy.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Helper.getAgencyMemberAgencyMap(policyOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Helper.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Helper.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Helper.MapsWrapperForAMSharing> agencyWiseMapsWrapper = RI_AMSharing_Helper.getAgencyWiseMapsWrapper(
			allAgencyIds
		);

		List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();

		for (VRNA__Policy__c policy : policyList) {
			if (agencyMemberAgencyMap.containsKey(policy.OwnerId)) {
				Set<Id> policyOwnerAgencyIds = agencyMemberAgencyMap.get(policy.OwnerId);
				for (Id agencyId : policyOwnerAgencyIds) {
					if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL &&
						agencyInfoForAgencies.get(agencyId).Name == policy.VRNA__Branch__c
					) {
						policyShareList.addAll(
							generatePolicySharesForRetail(policy, agencyWiseMapsWrapper.get(agencyId))
						);
					} else if (
						(agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM) && policy.VRNA__Branch__c == 'Platform'
					) {
						policyShareList.addAll(
							generatePolicySharesForPlatformOrHive(policy, agencyWiseMapsWrapper.get(agencyId))
						);
					} else {
						System.debug('Invalid Agency Type');
					}
				}
			}
		}

		if (policyShareList.size() > 0) {
			new RI_WO_Policy().insertPolicyShareObjects(policyShareList);
		}
	}

	private static List<VRNA__Policy__Share> generatePolicySharesForPlatformOrHive(
		VRNA__Policy__c policy,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (policy.OwnerId != agencyManager) {
					policyShares.add(getPolicyShare(policy, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(policy.OwnerId);
		if (producerId != null && !sharingCreatedForIds.contains(producerId)) {
			policyShares.add(getPolicyShare(policy, producerId));
		}

		return policyShares;
	}

	private static List<VRNA__Policy__Share> generatePolicySharesForRetail(
		VRNA__Policy__c policy,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(policy.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
			) {
				policyShares.add(getPolicyShare(policy, siblingUserId));
			}
		}
		return policyShares;
	}

	private static VRNA__Policy__Share getPolicyShare(VRNA__Policy__c policy, Id userOrGroupId) {
		return new VRNA__Policy__Share(
			ParentId = policy.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = 'Edit',
			RowCause = 'Manual'
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_WO_Policy {
		private void insertPolicyShareObjects(List<VRNA__Policy__Share> policyShareList) {
			List<Database.SaveResult> result = Database.insert(policyShareList, false);
		}
	}
}