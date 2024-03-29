@SuppressWarnings('PMD.CognitiveComplexity')
public with sharing class RI_Partner {
	interface HandleTrigger {
		void handle(Partner__c[] history, Partner__c[] current);
	}

	static Type[] vTable = new List<Type>{
		DoNothing.class, // Before Insert
		AfterInsert.class, // After Insert
		DoNothing.class, // Before Update
		DoNothing.class, // After Update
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

	@SuppressWarnings('PMD.EmptyStatementBlock')
	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Partner__c[] history, Partner__c[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class AfterInsert implements HandleTrigger {
		public void handle(Partner__c[] history, Partner__c[] current) {
			sharePartnersWithAgencyMembers(current);
		}

		/**
		 * Method to share Partners records with Agency Members
		 * when the Partners record is inserted
		 */
		private void sharePartnersWithAgencyMembers(Partner__c[] current) {
			// Listing out all the partner's owner Ids
			Set<Id> partnerOwnerIdsSet = new Set<Id>();
			for (Partner__c partner : current) {
				partnerOwnerIdsSet.add(partner.OwnerId);
			}

			List<Agency_Member__c> agencyMemberList = new List<Agency_Member__c>();

			if (Schema.sObjectType.Agency_Member__c.isQueryable()) {
				agencyMemberList = [
					SELECT
						Id,
						User__c,
						Agency__c,
						Agency__r.Agency_Status__c,
						Agency__r.Agency_Type__c,
						Primary_Producer__c,
						Agency_Member_Role__c
					FROM Agency_Member__c
					WHERE User__c IN :partnerOwnerIdsSet
				];
			}

			Map<Id, Set<Id>> retailAgencyMemberAgencyMap = new Map<Id, Set<Id>>();
			Map<Id, Id> hiveAgencyMemberAgencyMap = new Map<Id, Id>();
			Map<Id, Id> subProducerToProducerUserMap = new Map<Id, Id>();
			Map<Id, Id> platformAgencyMemberAgencyMap = new Map<Id, Id>();

			List<Partner__Share> partnerShareList = new List<Partner__Share>();

			if (agencyMemberList.size() > 0) {
				for (Agency_Member__c agencyMember : agencyMemberList) {
					if (
						agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE &&
						agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
					) {
						//Assuming that a same user can belong to two different Agencies
						if (retailAgencyMemberAgencyMap.containsKey(agencyMember.User__c)) {
							retailAgencyMemberAgencyMap.get(agencyMember.User__c).add(agencyMember.Agency__c);
						} else {
							retailAgencyMemberAgencyMap.put(
								agencyMember.User__c,
								new Set<Id>{ agencyMember.Agency__c }
							);
						}
					} else if (
						agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE &&
						agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
					) {
						if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
							//Assuming a sub producer cannot have multiple primary producers
							subProducerToProducerUserMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
						}
						platformAgencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
					} else if (
						agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE &&
						agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
					) {
						if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
							subProducerToProducerUserMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
						}
						//create map of agencyMember and agency
						hiveAgencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
					}
				}

				if (retailAgencyMemberAgencyMap.size() > 0) {
					partnerShareList.addAll(getRetailPartnerShareList(current, retailAgencyMemberAgencyMap));
				}

				if (hiveAgencyMemberAgencyMap.size() > 0) {
					partnerShareList.addAll(getHivePartnerShareList(current, hiveAgencyMemberAgencyMap));
				}

				if (subProducerToProducerUserMap.size() > 0) {
					partnerShareList.addAll(getProducerSubProducerShareList(current, subProducerToProducerUserMap));
				}

				if (platformAgencyMemberAgencyMap.size() > 0) {
					partnerShareList.addAll(getPlatformPartnerShareList(current, platformAgencyMemberAgencyMap));
				}

				if (partnerShareList.size() > 0) {
					new RI_WO_Partner().insertPartnerShareObjects(partnerShareList);
				}
			}
		}

		/**
		 * Method to return Partner Share Object
		 * for Retail Agency
		 */
		private List<Partner__Share> getRetailPartnerShareList(
			List<Partner__c> partnerList,
			Map<Id, Set<Id>> retailAgencyMemberAgencyMap
		) {
			List<Partner__Share> partnerShareList = new List<Partner__Share>();
			Set<Id> allAgenciesSet = new Set<Id>();

			for (Set<Id> agency : retailAgencyMemberAgencyMap.values()) {
				allAgenciesSet.addAll(agency);
			}

			Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>(
				[
					SELECT Id, (SELECT Id, User__c, Agency_Member_Role__c FROM Agency_Members__r)
					FROM Agency__c
					WHERE Id IN :allAgenciesSet
				]
			);

			for (Partner__c partner : partnerList) {
				Id partnerId = partner.Id;
				Set<Id> agencyIds = retailAgencyMemberAgencyMap.get(partner.OwnerId);

				for (Id agencyId : agencyIds) {
					if (agencyMap.containsKey(agencyId)) {
						List<Agency_Member__c> siblingAgencyMembers = agencyMap.get(agencyId).Agency_Members__r;
						for (Agency_Member__c agencyMember : siblingAgencyMembers) {
							if (partner.OwnerId != agencyMember.User__c) {
								if (
									agencyMember.Agency_Member_Role__c !=
									RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
								) {
									partnerShareList.add(
										new Partner__Share(
											ParentId = partner.Id,
											AccessLevel = 'Edit',
											RowCause = 'Manual',
											UserOrGroupId = agencyMember.User__c
										)
									);
								}
							}
						}
					}
				}
			}
			return partnerShareList;
		}

		/**
		 * Method to return partner Share Object
		 * based on Producer SubProducer hierarchy
		 */
		private List<Partner__Share> getProducerSubProducerShareList(
			List<Partner__c> partnerList,
			Map<Id, Id> subProducerToProducerUserMap
		) {
			List<Partner__Share> partnerShareList = new List<Partner__Share>();

			for (Partner__c partner : partnerList) {
				if (subProducerToProducerUserMap.containsKey(partner.OwnerId)) {
					partnerShareList.add(
						new Partner__Share(
							ParentId = partner.Id,
							AccessLevel = 'Edit',
							RowCause = 'Manual',
							UserOrGroupId = subProducerToProducerUserMap.get(partner.OwnerId)
						)
					);
				}
			}

			return partnerShareList;
		}

		/**
		 * Method to return partner Share Object
		 * for Hive Agency
		 */
		private List<Partner__Share> getHivePartnerShareList(
			List<Partner__c> partnerList,
			Map<Id, Id> hiveAgencyMemberAgencyMap
		) {
			List<Partner__Share> partnerShareList = new List<Partner__Share>();

			Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>(
				[
					SELECT
						Id,
						(
							SELECT Id, User__c
							FROM Agency_Members__r
							WHERE Agency_Member_Role__c IN :RI_Agency_Member.MANAGER_ROLES
						)
					FROM Agency__c
					WHERE Id IN :hiveAgencyMemberAgencyMap.values()
				]
			);

			for (Partner__c partner : partnerList) {
				Id partnerId = partner.Id;
				Id agencyId = hiveAgencyMemberAgencyMap.get(partner.OwnerId);

				if (agencyMap.containsKey(agencyId)) {
					List<Agency_Member__c> hiverManagers = agencyMap.get(agencyId).Agency_Members__r;
					for (Agency_Member__c agencyMember : hiverManagers) {
						if (partner.OwnerId != agencyMember.User__c) {
							partnerShareList.add(
								new Partner__Share(
									ParentId = partner.Id,
									AccessLevel = 'Edit',
									RowCause = 'Manual',
									UserOrGroupId = agencyMember.User__c
								)
							);
						}
					}
				}
			}
			return partnerShareList;
		}

		/**
		 * Method to return Partner Share Object
		 * for Platform Agency
		 */
		private List<Partner__Share> getPlatformPartnerShareList(
			List<Partner__c> partnerList,
			Map<Id, Id> platformAgencyMemberAgencyMap
		) {
			List<Partner__Share> partnerShareList = new List<Partner__Share>();

			Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>(
				[
					SELECT
						Id,
						(
							SELECT Id, User__c
							FROM Agency_Members__r
							WHERE Agency_Member_Role__c IN :RI_Agency_Member.MANAGER_ROLES
						)
					FROM Agency__c
					WHERE Id IN :platformAgencyMemberAgencyMap.values()
				]
			);

			for (Partner__c partner : partnerList) {
				Id partnerId = partner.Id;
				Id agencyId = platformAgencyMemberAgencyMap.get(partner.OwnerId);

				if (agencyMap.containsKey(agencyId)) {
					List<Agency_Member__c> platformManagers = agencyMap.get(agencyId).Agency_Members__r;
					for (Agency_Member__c agencyMember : platformManagers) {
						if (partner.OwnerId != agencyMember.User__c) {
							partnerShareList.add(
								new Partner__Share(
									ParentId = partner.Id,
									AccessLevel = 'Edit',
									RowCause = 'Manual',
									UserOrGroupId = agencyMember.User__c
								)
							);
						}
					}
				}
			}
			return partnerShareList;
		}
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
