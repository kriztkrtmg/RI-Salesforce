@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class RI_AMSharing_Utility {
	public class AMSharingMapsWrapper {
		public Map<Id, Id> subProducerProducerIdMap { get; set; }
		public Map<Id, Set<Id>> agencyAgencyMembersWithManagersRolesMap { get; set; }
		public Map<Id, Id> agencyMembersAgencyMap { get; set; }
		public Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap { get; set; }
		public Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap { get; set; }

		public AMSharingMapsWrapper(
			Map<Id, Id> subProducerProducerIdMap,
			Map<Id, Set<Id>> agencyAgencyMembersWithManagersRolesMap,
			Map<Id, Id> agencyMembersAgencyMap,
			Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap,
			Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap
		) {
			this.subProducerProducerIdMap = subProducerProducerIdMap;
			this.agencyAgencyMembersWithManagersRolesMap = agencyAgencyMembersWithManagersRolesMap;
			this.agencyMembersAgencyMap = agencyMembersAgencyMap;
			this.agencyMemberAgencyRoleMap = agencyMemberAgencyRoleMap;
			this.agencyAgencyMemberUserIdsMap = agencyAgencyMemberUserIdsMap;
		}
	}

	public static AMSharingMapsWrapper getSharingMaps(String agencyType) {
		List<Agency__c> agencyList = getAgencyWithAgencyMembersBasedOnAgencyType(agencyType);

		Map<Id, Id> subProducerProducerIdMap = new Map<Id, Id>();
		Map<Id, Set<Id>> agencyAgencyMembersWithManagersRolesMap = new Map<Id, Set<Id>>();
		Map<Id, Id> agencyMembersAgencyMap = new Map<Id, Id>();
		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap = new Map<Id, Map<Id, String>>();
		Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap = new Map<Id, Set<Id>>();

		if (
			agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
			agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
		) {
			processPlatformOrHiveAgencyMembers(
				agencyList,
				subProducerProducerIdMap,
				agencyAgencyMembersWithManagersRolesMap,
				agencyMembersAgencyMap
			);
		} else if (agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL) {
			processRetailAgencyMembers(agencyList, agencyMemberAgencyRoleMap, agencyAgencyMemberUserIdsMap);
		} else {
			System.debug('Invalid Agency Type For The Agency Member');
		}

		return new AMSharingMapsWrapper(
			subProducerProducerIdMap,
			agencyAgencyMembersWithManagersRolesMap,
			agencyMembersAgencyMap,
			agencyMemberAgencyRoleMap,
			agencyAgencyMemberUserIdsMap
		);
	}

	public static List<Agency__c> getAgencyWithAgencyMembersBasedOnAgencyType(String agencyType) {
		List<Agency__c> agencyList = [
			SELECT
				Id,
				(
					SELECT
						Id,
						Agency_Member_Role__c,
						Employee_Record_Account__c,
						Primary_Producer__c,
						User__c,
						User__r.IsActive,
						Agency__c
					FROM Agency_Members__r
					WHERE User__r.IsActive = TRUE
				)
			FROM Agency__c
			WHERE Agency_Type__c = :agencyType AND Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
		];
		return agencyList;
	}

	private static void processPlatformOrHiveAgencyMembers(
		List<Agency__c> agencyList,
		Map<Id, Id> subProducerProducerIdMap,
		Map<Id, Set<Id>> agencyAgencyMembersWithManagersRolesMap,
		Map<Id, Id> agencyMembersAgencyMap
	) {
		for (Agency__c agency : agencyList) {
			for (Agency_Member__c agencyMember : agency.Agency_Members__r) {
				if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
					subProducerProducerIdMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
				}
				if (RI_Agency_Member.MANAGER_ROLES.contains(agencyMember.Agency_Member_Role__c)) {
					if (!agencyAgencyMembersWithManagersRolesMap.containsKey(agencyMember.Agency__c)) {
						agencyAgencyMembersWithManagersRolesMap.put(agencyMember.Agency__c, new Set<Id>());
					}
					agencyAgencyMembersWithManagersRolesMap.get(agencyMember.Agency__c).add(agencyMember.User__c);
				}
				agencyMembersAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
			}
		}
	}

	private static void processRetailAgencyMembers(
		List<Agency__c> agencyList,
		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap,
		Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap
	) {
		for (Agency__c agency : agencyList) {
			for (Agency_Member__c agencyMember : agency.Agency_Members__r) {
				if (agencyMemberAgencyRoleMap.containsKey(agencyMember.User__c)) {
					Map<Id, String> agencyRoleMap = agencyMemberAgencyRoleMap.get(agencyMember.User__c);
					agencyRoleMap.put(agency.Id, agencyMember.Agency_Member_Role__c);
					agencyMemberAgencyRoleMap.put(agencyMember.User__c, agencyRoleMap);
				} else {
					Map<Id, String> agencyRoleMap = new Map<Id, String>();
					agencyRoleMap.put(agency.Id, agencyMember.Agency_Member_Role__c);
					agencyMemberAgencyRoleMap.put(agencyMember.User__c, agencyRoleMap);
				}
				if (agencyAgencyMemberUserIdsMap.containsKey(agency.Id)) {
					agencyAgencyMemberUserIdsMap.get(agency.Id).add(agencyMember.User__c);
				} else {
					agencyAgencyMemberUserIdsMap.put(agency.Id, new Set<Id>{ agencyMember.User__c });
				}
			}
		}
	}
}
