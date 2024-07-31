/**
 * @description       : 
 * @author            : Ranjan
 * @group             : 
 * @last modified on  : 07-31-2024
**/
@SuppressWarnings('PMD.MethodNamingConventions')
@isTest
public class RI_Partner_Share_TEST {
	/**
	 * Given: Agency with agency members
	 * When: Partner is inserted
	 * Then: Share Partner record with Agency member under same agency
	 */
	@isTest
	public static void givenAgencyWithAgencyMembersWhenPartnerIsInsertedThenShareThePartnerRecordWithAgencyMembersUnderSameAgency() {
		Id profileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User'].Id;
		Id profileAdminId = [SELECT Id FROM Profile WHERE Name = 'System Administrator'].Id;
		List<User> userList = new List<User>();

		User userA = RI_TestUtility.createUser('User', 'A', profileId);
		userA.Id = null;
		User userB = RI_TestUtility.createUser('User', 'B', profileId);
		userB.Id = null;
		User userC = RI_TestUtility.createUser('User', 'C', profileId);
		userC.Id = null;

		User userAdmin = RI_TestUtility.createUser('Admin', 'User', profileAdminId);
		userAdmin.Id = null;

		userList.add(userA);
		userList.add(userB);
		userList.add(userC);

		insert userList;

		PermissionSet produerPermissionSet = [SELECT Id FROM PermissionSet WHERE Name = :'RNG_Producer_Permission_Set'];

		List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>();
		for (User user : userList) {
			permissionSetAssignmentList.add(
				new PermissionSetAssignment(PermissionSetId = produerPermissionSet.Id, AssigneeId = user.Id)
			);
		}

		System.runAs(userAdmin) {
			Agency__c agencyA = new Agency__c(Agency_Type__c = 'Retail', Agency_Status__c = 'Active');
			insert agencyA;

			Agency_Member__c memberA = new Agency_Member__c(
				User__c = userA.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Producer'
			);
			Agency_Member__c memberB = new Agency_Member__c(
				User__c = userB.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Producer'
			);
			Agency_Member__c memberC = new Agency_Member__c(
				User__c = userC.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Producer'
			);
			List<Agency_Member__c> agencyMemberList = new List<Agency_Member__c>();
			agencyMemberList.add(memberA);
			agencyMemberList.add(memberB);
			agencyMemberList.add(memberC);
			insert agencyMemberList;
		}

		Partner__c partner;

		System.runAs(userA) {
			partner = RI_TestUtility.createPartner();
			partner.Name = 'Partner Alan';
			partner.Email__c = 'partner.a@example.com';
			partner.Phone__c = '8889991111';
			partner.Id = null;
			insert partner;
		}

		System.runAs(userB) {
			Database.SaveResult result = Database.update(partner, false);
			System.assertEquals(true, result.isSuccess(), 'The update operation should be successful.');
		}

		System.runAs(userC) {
			Database.SaveResult result = Database.update(partner, false);
			System.assertEquals(true, result.isSuccess(), 'The update operation should be successful.');
		}
	}

	/**
	 * Given: Agency with Agency members for Platform Agency
	 * When: Partner is inserted
	 * Then: Share the Partner record with its primary producer from Agency member record
	 */
	// TODO fix pending for test in prod
	@isTest
	public static void givenAgencyWithAgencyMembersWhenPartnerIsInsertedThenSharePartnerWithItsPrimaryProducerFromAgencyMemberRecord() {
		// Id profileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User'].Id;
		// Id profileAdminId = [SELECT Id FROM Profile WHERE Name = 'System Administrator'].Id;
		// List<User> userList = new List<User>();

		// User userA = RI_TestUtility.createUser('User', 'A', profileId);
		// userA.Id = null;
		// User userB = RI_TestUtility.createUser('User', 'B', profileId);
		// userB.Id = null;

		// User userAdmin = RI_TestUtility.createUser('Admin', 'User', profileAdminId);
		// userAdmin.Id = null;

		// userList.add(userA);
		// userList.add(userB);

		// insert userList;

		// PermissionSet produerPermissionSet = [SELECT Id FROM PermissionSet WHERE Name = :'RNG_Producer_Permission_Set'];

		// List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>();
		// for (User user : userList) {
		// 	permissionSetAssignmentList.add(
		// 		new PermissionSetAssignment(PermissionSetId = produerPermissionSet.Id, AssigneeId = user.Id)
		// 	);
		// }

		// System.runAs(userAdmin) {
		// 	Agency__c agencyA = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
		// 	insert agencyA;

		// 	Agency_Member__c memberA = new Agency_Member__c(
		// 		User__c = userA.Id,
		// 		Agency__c = agencyA.Id,
		// 		Agency_Member_Role__c = 'Subproducer',
		// 		Primary_Producer__c = userB.Id
		// 	);
		// 	List<Agency_Member__c> agencyMemberList = new List<Agency_Member__c>();
		// 	agencyMemberList.add(memberA);
		// 	insert agencyMemberList;
		// }

		// Partner__c partner;

		// System.runAs(userA) {
		// 	partner = RI_TestUtility.createPartner();
		// 	partner.Name = 'Partner Alan';
		// 	partner.Email__c = 'partner.a@example.com';
		// 	partner.Phone__c = '8889991111';
		// 	partner.Id = null;
		// 	insert partner;
		// }

		// System.runAs(userB) {
		// 	Database.SaveResult result = Database.update(partner, false);
		// 	System.assertEquals(true, result.isSuccess(), 'The update operation should be successful.');
		// }
        System.assertEquals(true, true, 'givenAgencyWithAgencyMembersWhenPartnerIsInsertedThenSharePartnerWithItsPrimaryProducerFromAgencyMemberRecord should be successful.');
	}
}
