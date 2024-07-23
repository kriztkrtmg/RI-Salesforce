public with sharing class RI_PolicyShare_Helper {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	/**
	 * Method to share the Policy record that
	 * was inserted with Account Owner if the
	 * Account Owner is different that Policy Owner
	 */
	public static void sharePolicyRecordWithAccountOwner(VRNA__Policy__c[] policyList) {
		Set<Id> accountIds = new Set<Id>();
		for (VRNA__Policy__c policy : policyList) {
			accountIds.add(policy.VRNA__Account__c);
		}

		if (!accountIds.isEmpty()) {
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
					policyShareList.add(createPolicyShare(policy, account.OwnerId));
				}
			}

			if (!policyShareList.isEmpty()) {
				new RI_Without_Sharing_Policy().insertPolicyShares(policyShareList);
			}
		}
	}

	/**
	 * Method to share Policy records with Agency Members
	 */
	@SuppressWarnings('PMD.CognitiveComplexity')
	public static void sharePoliciesWithAgencyMembers(VRNA__Policy__c[] policyList) {
		// Listing out all the policy's owner Ids
		Set<Id> policyOwnerIdsSet = new Set<Id>();
		for (VRNA__Policy__c policy : policyList) {
			policyOwnerIdsSet.add(policy.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(policyOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseAMSharingMapsWrapper = RI_AMSharing_Utility.getagencyWiseAMSharingMapsWrapper(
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
							generatePolicySharesForRetail(policy, agencyWiseAMSharingMapsWrapper.get(agencyId))
						);
					} else if (
						(agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM) && policy.VRNA__Branch__c == 'Platform'
					) {
						policyShareList.addAll(
							generatePolicySharesForPlatformOrHive(policy, agencyWiseAMSharingMapsWrapper.get(agencyId))
						);
					} else {
						Logger.error('Invalid Agency Type');
					}
				}
			}
		}

		if (!policyShareList.isEmpty()) {
			new RI_Without_Sharing_Policy().insertPolicyShares(policyShareList);
		}
	}

	private static List<VRNA__Policy__Share> generatePolicySharesForPlatformOrHive(
		VRNA__Policy__c policy,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (policy.OwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(policy.OwnerId)) {
					policyShares.add(createPolicyShare(policy, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(policy.OwnerId);
		if (
			producerId != null &&
			!sharingCreatedForIds.contains(producerId) &&
			sharingMaps.isAgencyMemberActiveUser.get(producerId)
		) {
			policyShares.add(createPolicyShare(policy, producerId));
		}

		return policyShares;
	}

	private static List<VRNA__Policy__Share> generatePolicySharesForRetail(
		VRNA__Policy__c policy,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<VRNA__Policy__Share> policyShares = new List<VRNA__Policy__Share>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(policy.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
				RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
				sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
			) {
				policyShares.add(createPolicyShare(policy, siblingUserId));
			}
		}
		return policyShares;
	}

	private static VRNA__Policy__Share createPolicyShare(VRNA__Policy__c policy, Id userOrGroupId) {
		return new VRNA__Policy__Share(
			ParentId = policy.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_Without_Sharing_Policy {
		private void insertPolicyShares(List<VRNA__Policy__Share> policyShareList) {
			List<Database.SaveResult> result = Database.insert(policyShareList, false);
		}
	}
}
