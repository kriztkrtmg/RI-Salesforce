@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public with sharing class RI_AMSharing_Utility {
	public class AMSharingMapsWrapper {
		public Set<Id> agencyMembersOfAgency { get; set; }
		public Map<Id, Boolean> isAgencyMemberActiveUser { get; set; }
		public Map<Id, String> agencyMemberRoleMap { get; set; }
		public Set<Id> agencyMembersWithManagersRoles { get; set; }
		public Map<Id, Id> subProducerProducerIdMap { get; set; }

		public AMSharingMapsWrapper() {
			agencyMembersOfAgency = new Set<Id>();
			isAgencyMemberActiveUser = new Map<Id, Boolean>();
			agencyMemberRoleMap = new Map<Id, String>();
			agencyMembersWithManagersRoles = new Set<Id>();
			subProducerProducerIdMap = new Map<Id, Id>();
		}
	}

	public static Map<Id, AMSharingMapsWrapper> getAgencyWiseAMSharingMapsWrapper(Set<Id> agencyIds) {
		Map<Id, AMSharingMapsWrapper> agencyWiseAMSharingMapsWrapper = new Map<Id, AMSharingMapsWrapper>();
		Map<Id, List<Agency_Member__c>> agencyAgencyMembersMap = new Map<Id, List<Agency_Member__c>>();

		for (Agency_Member__c member : [
			SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive, Agency__c
			FROM Agency_Member__c
			WHERE Agency__c IN :agencyIds
		]) {
			if (!agencyAgencyMembersMap.containsKey(member.Agency__c)) {
				agencyAgencyMembersMap.put(member.Agency__c, new List<Agency_Member__c>());
			}
			agencyAgencyMembersMap.get(member.Agency__c).add(member);
		}

		for (Id agencyId : agencyAgencyMembersMap.keySet()) {
			agencyWiseAMSharingMapsWrapper.put(agencyId, getSharingMaps(agencyAgencyMembersMap.get(agencyId)));
		}
		return agencyWiseAMSharingMapsWrapper;
	}

	public static AMSharingMapsWrapper getSharingMaps(List<Agency_Member__c> agencyMembersList) {
		AMSharingMapsWrapper wrapper = new AMSharingMapsWrapper();
		for (Agency_Member__c agencyMember : agencyMembersList) {
			wrapper.agencyMembersOfAgency.add(agencyMember.User__c);
			wrapper.agencyMemberRoleMap.put(agencyMember.User__c, agencyMember.Agency_Member_Role__c);
			wrapper.isAgencyMemberActiveUser.put(agencyMember.User__c, agencyMember.User__r.IsActive);

			if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
				wrapper.subProducerProducerIdMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
			}
			if (RI_Agency_Member.MANAGER_ROLES.contains(agencyMember.Agency_Member_Role__c)) {
				wrapper.agencyMembersWithManagersRoles.add(agencyMember.User__c);
			}
		}

		return wrapper;
	}

	public static List<Agency_Member__c> getAgencyMembersOfAgency(Id agencyId) {
		List<Agency_Member__c> agencyMembersList = [
			SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive
			FROM Agency_Member__c
			WHERE Agency__c = :agencyId AND Agency__r.Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
		];
		return agencyMembersList;
	}

	public static Map<Id, Set<Id>> getAgencyMemberAgencyMap(Set<Id> ownerIds) {
		Map<Id, Set<Id>> agencyMemberAgencyMap = new Map<Id, Set<Id>>();

		for (AggregateResult result : [
			SELECT User__c, Agency__c
			FROM Agency_Member__c
			WHERE User__c IN :ownerIds AND Agency__r.Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
			GROUP BY User__c, Agency__c
		]) {
			if (!agencyMemberAgencyMap.containsKey((Id) result.get('User__c'))) {
				agencyMemberAgencyMap.put((Id) result.get('User__c'), new Set<Id>());
			}
			agencyMemberAgencyMap.get((Id) result.get('User__c')).add((Id) result.get('Agency__c'));
		}

		return agencyMemberAgencyMap;
	}

	public static Set<Id> getAllAgencyIds(Map<Id, Set<Id>> agencyMemberAgencyMap) {
		Set<Id> allAgencyIds = new Set<Id>();
		for (Set<Id> agencyIds : agencyMemberAgencyMap.values()) {
			allAgencyIds.addAll(agencyIds);
		}
		return allAgencyIds;
	}

	public static Map<Id, Agency__c> getAgencyInfoForAgencies(Set<Id> agencyIds) {
		return new Map<Id, Agency__c>([SELECT Id, Name, Agency_Type__c FROM Agency__c WHERE Id IN :agencyIds]);
	}
}
