public with sharing class RI_IBLFShare_Helper {
	private static final String ACCESS_LEVEL = 'Edit';
	private static final String ROW_CAUSE = 'Manual';

	/**
	 * Method to share IBLF records with Agency Members
	 */
	@SuppressWarnings('PMD.CognitiveComplexity')
	public static void shareIBLFWithAgencyMembers(Inbound_Lead_Form__c[] iblfList) {
		// Listing out all the IBLF's owner Ids
		Set<Id> iblfOwnerIdsSet = new Set<Id>();
		for (Inbound_Lead_Form__c iblf : iblfList) {
			iblfOwnerIdsSet.add(iblf.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Utility.getAgencyMemberAgencyMap(iblfOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Utility.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Utility.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Utility.AMSharingMapsWrapper> agencyWiseAMSharingMapsWrapper = RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper(
			allAgencyIds
		);

		List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();

		for (Inbound_Lead_Form__c iblf : iblfList) {
			if (agencyMemberAgencyMap.containsKey(iblf.OwnerId)) {
				Set<Id> iblfOwnerAgencyIds = agencyMemberAgencyMap.get(iblf.OwnerId);
				for (Id agencyId : iblfOwnerAgencyIds) {
					if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
					) {
						iblfShareList.addAll(
							generateIBLFSharesForRetail(iblf, agencyWiseAMSharingMapsWrapper.get(agencyId))
						);
					} else if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
					) {
						iblfShareList.addAll(
							generateIBLFSharesForPlatformOrHive(iblf, agencyWiseAMSharingMapsWrapper.get(agencyId))
						);
					} else {
						Logger.error('Invalid Agency Type');
					}
				}
			}
		}

		if (!iblfShareList.isEmpty()) {
			new RI_Without_Sharing_IBLF().insertIBLFShares(iblfShareList);
		}
	}

	private static List<Inbound_Lead_Form__Share> generateIBLFSharesForPlatformOrHive(
		Inbound_Lead_Form__c iblf,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (iblf.OwnerId != agencyManager && sharingMaps.isAgencyMemberActiveUser.get(iblf.OwnerId)) {
					iblfShares.add(getIBLFShare(iblf, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(iblf.OwnerId);
		if (
			producerId != null &&
			!sharingCreatedForIds.contains(producerId) &&
			sharingMaps.isAgencyMemberActiveUser.get(producerId)
		) {
			iblfShares.add(getIBLFShare(iblf, producerId));
		}

		return iblfShares;
	}

	private static List<Inbound_Lead_Form__Share> generateIBLFSharesForRetail(
		Inbound_Lead_Form__c iblf,
		RI_AMSharing_Utility.AMSharingMapsWrapper sharingMaps
	) {
		List<Inbound_Lead_Form__Share> iblfShares = new List<Inbound_Lead_Form__Share>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(iblf.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) !=
				RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
				sharingMaps.isAgencyMemberActiveUser.get(siblingUserId)
			) {
				iblfShares.add(getIBLFShare(iblf, siblingUserId));
			}
		}
		return iblfShares;
	}

	private static Inbound_Lead_Form__Share getIBLFShare(Inbound_Lead_Form__c iblf, Id userOrGroupId) {
		return new Inbound_Lead_Form__Share(
			ParentId = iblf.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = ACCESS_LEVEL,
			RowCause = ROW_CAUSE
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_Without_Sharing_IBLF {
		private void insertIBLFShares(List<Inbound_Lead_Form__Share> iblfShareList) {
			List<Database.SaveResult> result = Database.insert(iblfShareList, false);
		}
	}
}
