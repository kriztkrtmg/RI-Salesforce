@SuppressWarnings('PMD.NcssMethodCount')
@isTest
public class RI_Partner_AMSharing_Platform_TEST {
	@isTest
	public static void givenAgencyWithAgencyMembersWhenBatchScriptIsRunThenShareThePartnersRecordsWithAgencyMembers() {
		Id profileId = [SELECT Id FROM Profile WHERE Name = 'Standard Platform User'].Id;
		Id profileAdminId = [SELECT Id FROM Profile WHERE Name = 'System Administrator'].Id;
		List<User> userList = new List<User>();

		User userA = RI_TestUtility.createUser('User', 'UserA', profileId);
		userA.Username = userA.Username + 'a';
		userA.Email = userA.Email + 'a';
		userA.Id = null;

		User userB = RI_TestUtility.createUser('User', 'UserB', profileId);
		userB.Username = userB.Username + 'b';
		userB.Email = userB.Email + 'b';
		userB.Id = null;

		User userC = RI_TestUtility.createUser('User', 'UserC', profileId);
		userC.Username = userC.Username + 'c';
		userC.Email = userC.Email + 'c';
		userC.Id = null;

		User userD = RI_TestUtility.createUser('User', 'UserD', profileId);
		userD.Username = userD.Username + 'd';
		userD.Email = userD.Email + 'd';
		userD.Id = null;

		User userE = RI_TestUtility.createUser('User', 'UserE', profileId);
		userE.Username = userE.Username + 'e';
		userE.Email = userE.Email + 'e';
		userE.Id = null;

		User userF = RI_TestUtility.createUser('User', 'UserF', profileId);
		userF.Username = userF.Username + 'f';
		userF.Email = userF.Email + 'f';
		userF.Id = null;

		user userAdmin = RI_TestUtility.createUser('Admin', 'UserUser', profileAdminId);
		userAdmin.Username = userAdmin.Username + 'admin';
		userAdmin.Email = userAdmin.Email + 'admin';
		userAdmin.Id = null;

		userList.add(userA);
		userList.add(userB);
		userList.add(userC);
		userList.add(userD);
		userList.add(userE);
		userList.add(userF);
		userList.add(userAdmin);

		insert userList;

		PermissionSet produerPermissionSet = [SELECT Id FROM PermissionSet WHERE Name = :'RNG_Producer_Permission_Set'];

		List<PermissionSetAssignment> existingPsAssignment = [
			SELECT Id, AssigneeId, PermissionSetId
			FROM PermissionSetAssignment
			WHERE AssigneeId IN :userList AND PermissionSetId = :produerPermissionSet.Id
		];

		Set<Id> userIds = new Set<Id>();
		for (PermissionSetAssignment psAssign : existingPsAssignment) {
			userIds.add(psAssign.AssigneeId);
		}

		List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>();
		for (User user : userList) {
			if (!userIds.contains(user.Id)) {
				permissionSetAssignmentList.add(
					new PermissionSetAssignment(PermissionSetId = produerPermissionSet.Id, AssigneeId = user.Id)
				);
			}
		}

		Database.insert(permissionSetAssignmentList, false);

		Partner__c partnerA;
		Partner__c partnerB;
		Partner__c partnerC;
		Partner__c partnerD;
		Partner__c partnerE;
		Partner__c partnerF;

		System.runAs(userA) {
			partnerA = RI_TestUtility.createPartner();
			partnerA.Name = 'Partner Alan';
			partnerA.Email__c = 'partner.a@example.com';
			partnerA.Phone__c = '8889991111';
			partnerA.Id = null;
			insert partnerA;
		}

		System.runAs(userB) {
			partnerB = RI_TestUtility.createPartner();
			partnerB.Name = 'Partner Bob';
			partnerB.Email__c = 'partner.b@example.com';
			partnerB.Phone__c = '8889992222';
			partnerB.Id = null;
			insert partnerB;
		}

		System.runAs(userC) {
			partnerC = RI_TestUtility.createPartner();
			partnerC.Name = 'Partner Chris';
			partnerC.Email__c = 'partner.c@example.com';
			partnerC.Phone__c = '8889993333';
			partnerC.Id = null;
			insert partnerC;
		}

		System.runAs(userD) {
			partnerD = RI_TestUtility.createPartner();
			partnerD.Name = 'Partner Dan';
			partnerD.Email__c = 'partner.d@example.com';
			partnerD.Phone__c = '8889994444';
			partnerD.Id = null;
			insert partnerD;
		}

		System.runAs(userE) {
			partnerE = RI_TestUtility.createPartner();
			partnerE.Name = 'Partner Eren';
			partnerE.Email__c = 'partner.e@example.com';
			partnerE.Phone__c = '8889995555';
			partnerE.Id = null;
			insert partnerE;
		}

		System.runAs(userF) {
			partnerF = RI_TestUtility.createPartner();
			partnerF.Name = 'Partner Figo';
			partnerF.Email__c = 'partner.f@example.com';
			partnerF.Phone__c = '8889996666';
			partnerF.Id = null;
			insert partnerF;
		}

		System.runAs(userA) {
			Database.SaveResult resultA1 = Database.update(partnerA, false);
			System.assertEquals(true, resultA1.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA2 = Database.update(partnerB, false);
			System.assertEquals(false, resultA2.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA3 = Database.update(partnerC, false);
			System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA4 = Database.update(partnerD, false);
			System.assertEquals(false, resultA4.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA5 = Database.update(partnerE, false);
			System.assertEquals(false, resultA5.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA6 = Database.update(partnerF, false);
			System.assertEquals(false, resultA6.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userB) {
			Database.SaveResult resultA1 = Database.update(partnerA, false);
			System.assertEquals(false, resultA1.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA2 = Database.update(partnerB, false);
			System.assertEquals(true, resultA2.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA3 = Database.update(partnerC, false);
			System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA4 = Database.update(partnerD, false);
			System.assertEquals(false, resultA4.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA5 = Database.update(partnerE, false);
			System.assertEquals(false, resultA5.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA6 = Database.update(partnerF, false);
			System.assertEquals(false, resultA6.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userAdmin) {
			Agency__c agencyA = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
			insert agencyA;

			Agency_Member__c memberA = new Agency_Member__c(
				User__c = userA.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Producer'
			);
			Agency_Member__c memberB = new Agency_Member__c(
				User__c = userB.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userA.Id
			);
			Agency_Member__c memberC = new Agency_Member__c(
				User__c = userC.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userA.Id
			);

			Agency_Member__c memberD = new Agency_Member__c(
				User__c = userD.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Producer'
			);
			Agency_Member__c memberE = new Agency_Member__c(
				User__c = userE.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userD.Id
			);
			Agency_Member__c memberF = new Agency_Member__c(
				User__c = userF.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userD.Id
			);

			List<Agency_Member__c> agencyMemberList = new List<Agency_Member__c>();
			agencyMemberList.add(memberA);
			agencyMemberList.add(memberB);
			agencyMemberList.add(memberC);
			agencyMemberList.add(memberD);
			agencyMemberList.add(memberE);
			agencyMemberList.add(memberF);
			insert agencyMemberList;
		}

		Test.startTest();
		Database.executeBatch(new RI_Partner_AMSharing_Platform());
		Test.stopTest();

		System.runAs(userA) {
			Database.SaveResult resultA1 = Database.update(partnerA, false);
			System.assertEquals(true, resultA1.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA2 = Database.update(partnerB, false);
			System.assertEquals(true, resultA2.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA3 = Database.update(partnerC, false);
			System.assertEquals(true, resultA3.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA4 = Database.update(partnerD, false);
			System.assertEquals(false, resultA4.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userB) {
			Database.SaveResult resultA1 = Database.update(partnerB, false);
			System.assertEquals(true, resultA1.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA2 = Database.update(partnerA, false);
			System.assertEquals(false, resultA2.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA3 = Database.update(partnerC, false);
			System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA4 = Database.update(partnerD, false);
			System.assertEquals(false, resultA4.isSuccess(), 'The update should not be successful');
		}

		List<PermissionSetAssignment> psAssignment = [
			SELECT Id
			FROM PermissionSetAssignment
			WHERE Id IN :permissionSetAssignmentList
		];
		delete psAssignment;
	}
}
