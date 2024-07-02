@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class RI_AMSharing_Utility {
	public class AMSharingMapsWrapper {
		public Set<Id> agencyMembersOfAgency { get; set; }
		public Map<Id, Boolean> isAgencyMemberActiveUser { get; set; }
		public Map<Id, String> agencyMemberRoleMap { get; set; }
		public Set<Id> agencyMembersWithManagersRoles { get; set; }
		public Map<Id, Id> subProducerProducerIdMap { get; set; }

		public AMSharingMapsWrapper(
			Set<Id> agencyMembersOfAgency,
			Map<Id, Boolean> isAgencyMemberActiveUser,
			Map<Id, String> agencyMemberRoleMap,
			Set<Id> agencyMembersWithManagersRoles,
			Map<Id, Id> subProducerProducerIdMap
		) {
			this.agencyMembersOfAgency = agencyMembersOfAgency;
			this.isAgencyMemberActiveUser = isAgencyMemberActiveUser;
			this.agencyMemberRoleMap = agencyMemberRoleMap;
			this.agencyMembersWithManagersRoles = agencyMembersWithManagersRoles;
			this.subProducerProducerIdMap = subProducerProducerIdMap;
		}
	}

	public static AMSharingMapsWrapper getSharingMaps(Id agencyId) {
		List<Agency_Member__c> agencyMembersList = getAgencyMembersOfAgency(agencyId);

		Set<Id> agencyMembersOfAgency = new Set<Id>();
		Map<Id, Boolean> isAgencyMemberActiveUser = new Map<Id, Boolean>();
		Map<Id, String> agencyMemberRoleMap = new Map<Id, String>();
		Set<Id> agencyMembersWithManagersRoles = new Set<Id>();
		Map<Id, Id> subProducerProducerIdMap = new Map<Id, Id>();

		for (Agency_Member__c agencyMember : agencyMembersList) {
			agencyMembersOfAgency.add(agencyMember.User__c);
			agencyMemberRoleMap.put(agencyMember.User__c, agencyMember.Agency_Member_Role__c);
			isAgencyMemberActiveUser.put(agencyMember.User__c, agencyMember.User__r.IsActive);

			if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
				subProducerProducerIdMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
			}
			if (RI_Agency_Member.MANAGER_ROLES.contains(agencyMember.Agency_Member_Role__c)) {
				agencyMembersWithManagersRoles.add(agencyMember.User__c);
			}
		}

		return new AMSharingMapsWrapper(
			agencyMembersOfAgency,
			isAgencyMemberActiveUser,
			agencyMemberRoleMap,
			agencyMembersWithManagersRoles,
			subProducerProducerIdMap
		);
	}

	public static List<Agency_Member__c> getAgencyMembersOfAgency(Id agencyId) {
		List<Agency_Member__c> agencyMembersList = [
			SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive
			FROM Agency_Member__c
			WHERE Agency__c = :agencyId AND Agency__r.Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
		];
		return agencyMembersList;
	}
}
