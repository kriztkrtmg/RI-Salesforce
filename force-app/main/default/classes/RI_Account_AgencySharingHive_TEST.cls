@SuppressWarnings('PMD.MethodNamingConventions,PMD.NcssMethodCount,PMD.OneDeclarationPerLine')
@isTest
public class RI_Account_AgencySharingHive_TEST {
	@isTest
	public static void givenAgencyWithAgencyMembers_WhenBatchScriptIsRun_ThenShareTheAccountContactPolicyAndInboundLeadFormRecordsWithAgencyMembers() {
		//Arrange: Create Users, Accounts

		Id profileId = [SELECT Id FROM Profile WHERE Name = 'Veruna Lite User'].Id;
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

		List<PermissionSetAssignment> permissionSetAssignmentList = new List<PermissionSetAssignment>();
		for (User user : userList) {
			permissionSetAssignmentList.add(
				new PermissionSetAssignment(PermissionSetId = produerPermissionSet.Id, AssigneeId = user.Id)
			);
		}

		Database.insert(permissionSetAssignmentList, false);

		Account accountA, accountB, accountC, accountD, accountE, accountF;

		Id accountSuspect = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
			.get('Individual_Account_Suspect_Prospect')
			.getRecordTypeId();

		System.runAs(userA) {
			accountA = RI_TestUtility.createAccount('Account A');
			accountA.VRNA__Email__c = 'account.a@example.com';
			accountA.Phone = '8882221212';
			accountA.Id = null;
			accountA.RecordTypeId = accountSuspect;
			insert accountA;
		}

		System.runAs(userB) {
			accountB = RI_TestUtility.createAccount('Account B');
			accountB.VRNA__Email__c = 'account.b@example.com';
			accountB.Phone = '8881212333';
			accountB.Id = null;
			accountA.RecordTypeId = accountSuspect;
			insert accountB;
		}

		System.runAs(userC) {
			accountC = RI_TestUtility.createAccount('Account C');
			accountC.VRNA__Email__c = 'account.c@example.com';
			accountC.Phone = '8889898765';
			accountC.Id = null;
			accountA.RecordTypeId = accountSuspect;
			insert accountC;
		}

		System.runAs(userD) {
			accountD = RI_TestUtility.createAccount('Account D');
			accountD.VRNA__Email__c = 'account.d@example.com';
			accountD.Phone = '8881200234';
			accountD.Id = null;
			accountA.RecordTypeId = accountSuspect;
			insert accountD;
		}

		System.runAs(userE) {
			accountE = RI_TestUtility.createAccount('Account E');
			accountE.VRNA__Email__c = 'account.e@example.com';
			accountE.Phone = '8881233434';
			accountE.Id = null;
			accountA.RecordTypeId = accountSuspect;
			insert accountE;
		}

		System.runAs(userF) {
			accountF = RI_TestUtility.createAccount('Account F');
			accountF.VRNA__Email__c = 'account.f@example.com';
			accountF.Phone = '8886681989';
			accountF.Id = null;
			accountA.RecordTypeId = accountSuspect;
			insert accountF;
		}

		System.runAs(userA) {
			Database.SaveResult resultA1 = Database.update(accountA, false);
			System.assertEquals(true, resultA1.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA2 = Database.update(accountB, false);
			System.assertEquals(false, resultA2.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA3 = Database.update(accountC, false);
			System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA4 = Database.update(accountD, false);
			System.assertEquals(false, resultA4.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA5 = Database.update(accountE, false);
			System.assertEquals(false, resultA5.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA6 = Database.update(accountF, false);
			System.assertEquals(false, resultA6.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userB) {
			Database.SaveResult resultA1 = Database.update(accountA, false);
			System.assertEquals(false, resultA1.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA2 = Database.update(accountB, false);
			System.assertEquals(true, resultA2.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA3 = Database.update(accountC, false);
			System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA4 = Database.update(accountD, false);
			System.assertEquals(false, resultA4.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA5 = Database.update(accountE, false);
			System.assertEquals(false, resultA5.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA6 = Database.update(accountF, false);
			System.assertEquals(false, resultA6.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userAdmin) {
			Agency__c agencyA = new Agency__c(Agency_Type__c = 'Hive', Agency_Status__c = 'Active');
			insert agencyA;

			Agency__c agencyB = new Agency__c(Agency_Type__c = 'Hive', Agency_Status__c = 'Active');
			insert agencyB;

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
				Agency_Member_Role__c = 'Hive Manager'
			);
			Agency_Member__c memberD = new Agency_Member__c(
				User__c = userD.Id,
				Agency__c = agencyA.Id,
				Agency_Member_Role__c = 'Hive Manager'
			);
			Agency_Member__c memberE = new Agency_Member__c(
				User__c = userE.Id,
				Agency__c = agencyB.Id,
				Agency_Member_Role__c = 'Producer'
			);
			Agency_Member__c memberF = new Agency_Member__c(
				User__c = userF.Id,
				Agency__c = agencyB.Id,
				Agency_Member_Role__c = 'Hive Manager'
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
		Database.executeBatch(new RI_Account_AgencySharingHive());
		Test.stopTest();

		System.runAs(userA) {
			Database.SaveResult resultA1 = Database.update(accountA, false);
			System.assertEquals(true, resultA1.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA2 = Database.update(accountB, false);
			System.assertEquals(true, resultA2.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA3 = Database.update(accountC, false);
			System.assertEquals(false, resultA3.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userC) {
			Database.SaveResult resultA1 = Database.update(accountC, false);
			System.assertEquals(true, resultA1.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA2 = Database.update(accountA, false);
			System.assertEquals(true, resultA2.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA3 = Database.update(accountB, false);
			System.assertEquals(true, resultA3.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA4 = Database.update(accountD, false);
			System.assertEquals(true, resultA4.isSuccess(), 'The update should be successful');

			Database.SaveResult resultA5 = Database.update(accountE, false);
			System.assertEquals(false, resultA5.isSuccess(), 'The update should not be successful');

			Database.SaveResult resultA6 = Database.update(accountF, false);
			System.assertEquals(false, resultA6.isSuccess(), 'The update should not be successful');
		}

		List<PermissionSetAssignment> psAssignment = [
			SELECT Id
			FROM PermissionSetAssignment
			WHERE Id IN :permissionSetAssignmentList
		];
		delete psAssignment;
	}
}