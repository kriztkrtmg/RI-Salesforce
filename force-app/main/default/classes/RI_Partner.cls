@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_Partner {
	interface HandleTrigger {
		void handle(Partner__c[] history, Partner__c[] current);
	}

	static Type[] vTable = new List<Type>{
		DoNothing.class, // Before Insert
		AfterInsert.class, // After Insert
		DoNothing.class, // Before Update
		AfterUpdate.class, // After Update
		DoNothing.class, // Before Delete
		DoNothing.class, // After Delete
		DoNothing.class, // Before Undelete
		DoNothing.class // After Undelete
	};

	public static void execute(Partner__c[] history, Partner__c[] current) {
		((HandleTrigger) (vTable[
					(Trigger.isBefore ? 0 : 1) +
					(Trigger.isInsert ? 0 : Trigger.isUpdate ? 2 : Trigger.isDelete ? 4 : 6)
				]
				.newInstance()))
			.handle(history, current);
	}

	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Partner__c[] history, Partner__c[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Partner__c[] history, Partner__c[] current) {
			sharePartnersWithAgencyMembers(current);
		}
	}

	public with sharing class AfterUpdate implements HandleTrigger {
		public void handle(Partner__c[] history, Partner__c[] current) {
			List<Partner__c> ownerUpdatedPartners = new List<Partner__c>();
			Map<Id, Partner__c> historyMap = new Map<Id, Partner__c>(history);
			for (Partner__c partner : current) {
				if (partner.OwnerId != historyMap.get(partner.Id).OwnerId) {
					ownerUpdatedPartners.add(partner);
				}
			}
			if (ownerUpdatedPartners.size() > 0){
				sharePartnersWithAgencyMembers(ownerUpdatedPartners);
			}
		}
	}

	/**
	 * Method to share Partner records with Agency Members
	 */
	private static void sharePartnersWithAgencyMembers(Partner__c[] partnerList) {
		// Listing out all the partner's owner Ids
		Set<Id> partnerOwnerIdsSet = new Set<Id>();
		for (Partner__c partner : partnerList) {
			partnerOwnerIdsSet.add(partner.OwnerId);
		}

		Map<Id, Set<Id>> agencyMemberAgencyMap = RI_AMSharing_Helper.getAgencyMemberAgencyMap(partnerOwnerIdsSet);
		Set<Id> allAgencyIds = RI_AMSharing_Helper.getAllAgencyIds(agencyMemberAgencyMap);
		Map<Id, Agency__c> agencyInfoForAgencies = RI_AMSharing_Helper.getAgencyInfoForAgencies(allAgencyIds);
		Map<Id, RI_AMSharing_Helper.MapsWrapperForAMSharing> agencyWiseMapsWrapper = RI_AMSharing_Helper.getAgencyWiseMapsWrapper(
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
							generatePartnerSharesForRetail(partner, agencyWiseMapsWrapper.get(agencyId))
						);
					} else if (
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
						agencyInfoForAgencies.get(agencyId).Agency_Type__c ==
						RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
					) {
						partnerShareList.addAll(
							generatePartnerSharesForPlatformOrHive(partner, agencyWiseMapsWrapper.get(agencyId))
						);
					} else {
						System.debug('Invalid Agency Type');
					}
				}
			}
		}

		if (partnerShareList.size() > 0) {
			new RI_WO_Partner().insertPartnerShareObjects(partnerShareList);
		}
	}

	private static List<Partner__Share> generatePartnerSharesForPlatformOrHive(
		Partner__c partner,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<Partner__Share> partnerShares = new List<Partner__Share>();
		List<Id> sharingCreatedForIds = new List<Id>();

		Set<Id> agencyManagers = sharingMaps.agencyMembersWithManagersRoles;
		if (!agencyManagers.isEmpty()) {
			for (Id agencyManager : agencyManagers) {
				if (partner.OwnerId != agencyManager) {
					partnerShares.add(getPartnerShare(partner, agencyManager));
					sharingCreatedForIds.add(agencyManager);
				}
			}
		}

		Id producerId = sharingMaps.subProducerProducerIdMap.get(partner.OwnerId);
		if (producerId != null && !sharingCreatedForIds.contains(producerId)) {
			partnerShares.add(getPartnerShare(partner, producerId));
		}

		return partnerShares;
	}

	private static List<Partner__Share> generatePartnerSharesForRetail(
		Partner__c partner,
		RI_AMSharing_Helper.MapsWrapperForAMSharing sharingMaps
	) {
		List<Partner__Share> partnerShares = new List<Partner__Share>();

		Set<Id> siblingUserIds = sharingMaps.agencyMembersOfAgency.clone();
		siblingUserIds.remove(partner.OwnerId);

		for (Id siblingUserId : siblingUserIds) {
			if (
				sharingMaps.agencyMemberRoleMap.get(siblingUserId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
			) {
				partnerShares.add(getPartnerShare(partner, siblingUserId));
			}
		}
		return partnerShares;
	}

	private static Partner__Share getPartnerShare(Partner__c partner, Id userOrGroupId) {
		return new Partner__Share(
			ParentId = partner.Id,
			UserOrGroupId = userOrGroupId,
			AccessLevel = 'Edit',
			RowCause = 'Manual'
		);
	}

	/**
	 * Without Sharing is used because we are trying to give access
	 * of records to the User who doesn't have the access
	 */
	private without sharing class RI_WO_Partner {
		private void insertPartnerShareObjects(List<Partner__Share> partnerShareList) {
			List<Database.SaveResult> result = Database.insert(partnerShareList, false);
		}
	}
}
