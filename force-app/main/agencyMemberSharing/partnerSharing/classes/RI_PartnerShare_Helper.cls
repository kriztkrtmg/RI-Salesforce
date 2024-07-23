public with sharing class RI_PartnerShare_Helper {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	/**
	 * Method to share Partner records with Agency Members
	 */
	@SuppressWarnings('PMD.CognitiveComplexity')
	private static void sharePartnersWithAgencyMembers(Partner__c[] partnerList) {
		// Listing out all the partner's owner Ids
		Set<Id> partnerOwnerIdsSet = new Set<Id>();
		for (Partner__c partner : partnerList) {
			partnerOwnerIdsSet.add(partner.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(partnerOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseAMSharingMapsWrapper = RI_AMSharing_Utility.getagencyWiseAMSharingMapsWrapper(
			allAgencyIds
		);

		List<Partner__Share> partnerShareList = new List<Partner__Share>();

		for (Partner__c partner : partnerList) {
			if (agencyMemberAgencyMap.containsKey(partner.OwnerId)) {
				Set<Id> partnerOwnerAgencyIds = agencyMemberAgencyMap.get(partner.OwnerId);
				for (Id agencyId : partnerOwnerAgencyIds) {
					if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
					) {
						partnerShareList.addAll(
							generatePartnerSharesForRetail(partner, agencyWiseAMSharingMapsWrapper.get(agencyId))
						);
					} else if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
					) {
						partnerShareList.addAll(
							generatePartnerSharesForPlatformOrHive(
								partner,
								agencyWiseAMSharingMapsWrapper.get(agencyId)
							)
						);
					} else {
						Logger.error('Invalid Agency Type');
					}
				}
			}
		}

		if (partnerShareList.size() > 0) {
			new RI_Without_Sharing_Partner().insertPartnerShares(partnerShareList);
		}
	}

	private static List<Partner__Share> generatePartnerSharesForPlatformOrHive(
		Partner__c partner,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Partner__Share> partnerShares = new List<Partner__Share>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (partner.OwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(partner.OwnerId)) {
					partnerShares.add(createPartnerShare(partner, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(partner.OwnerId);
		if (
			producerId != null &&
			!sharingCreatedForIds.contains(producerId) &&
			sharingMaps.isAgencyMemberActiveUser.get(partner.OwnerId)
		) {
			partnerShares.add(createPartnerShare(partner, producerId));
		}

		return partnerShares;
	}

	private static List<Partner__Share> generatePartnerSharesForRetail(
		Partner__c partner,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Partner__Share> partnerShares = new List<Partner__Share>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(partner.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
				RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
				sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
			) {
				partnerShares.add(createPartnerShare(partner, siblingUserId));
			}
		}
		return partnerShares;
	}

	private static Partner__Share createPartnerShare(Partner__c partner, Id userOrGroupId) {
		return new Partner__Share(
			ParentId = partner.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_Without_Sharing_Partner {
		private void insertPartnerShares(List<Partner__Share> partnerShareList) {
			List<Database.SaveResult> result = Database.insert(partnerShareList, false);
		}
	}
}
