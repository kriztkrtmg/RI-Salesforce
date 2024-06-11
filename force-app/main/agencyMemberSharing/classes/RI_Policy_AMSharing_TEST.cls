@SuppressWarnings('PMD.NcssMethodCount')
@isTest
public class RI_Policy_AMSharing_TEST {
	@isTest
	static void testBatch() {
		Id platformAgencyId;
		Id hiveAgencyId;
		Id retailAgencyId;

		// Create Admin User
		User adminUser = RI_TestUtility.createAdminUser();
		
		// Create Users to add into Agency
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
		List<User> userList = new List<User>();

		User userA = RI_TestUtility.createUser('Test', 'UserA', profileId);
		userA.Username = 'test.user.a@yopmail.com';
		userA.Email = 'test.user.a@yopmail.com';
		userA.Id = null;

		User userB = RI_TestUtility.createUser('Test', 'UserB', profileId);
		userB.Username = 'test.user.b@yopmail.com';
		userB.Email = 'test.user.b@yopmail.com';
		userB.Id = null;

		User userC = RI_TestUtility.createUser('Test', 'UserC', profileId);
		userC.Username = 'test.user.c@yopmail.com';
		userC.Email = 'test.user.c@yopmail.com';
		userC.Id = null;

		User userD = RI_TestUtility.createUser('Test', 'UserD', profileId);
		userD.Username = 'test.user.d@yopmail.com';
		userD.Email = 'test.user.d@yopmail.com';
		userD.Id = null;

		User userE = RI_TestUtility.createUser('Test', 'UserE', profileId);
		userE.Username = 'test.user.e@yopmail.com';
		userE.Email = 'test.user.e@yopmail.com';
		userE.Id = null;

		User userF = RI_TestUtility.createUser('Test', 'UserF', profileId);
		userF.Username = 'test.user.f@yopmail.com';
		userF.Email = 'test.user.f@yopmail.com';
		userF.Id = null;

		User userG = RI_TestUtility.createUser('Test', 'UserG', profileId);
		userG.Username = 'test.user.g@yopmail.com';
		userG.Email = 'test.user.g@yopmail.com';
		userG.Id = null;

		User userH = RI_TestUtility.createUser('Test', 'userH', profileId);
		userH.Username = 'test.user.h@yopmail.com';
		userH.Email = 'test.user.h@yopmail.com';
		userH.Id = null;

		User userI = RI_TestUtility.createUser('Test', 'userI', profileId);
		userI.Username = 'test.user.i@yopmail.com';
		userI.Email = 'test.user.i@yopmail.com';
		userI.Id = null;

		userList.add(userA);
		userList.add(userB);
		userList.add(userC);
		userList.add(userD);
		userList.add(userE);
		userList.add(userF);
		userList.add(userG);
		userList.add(userH);
		userList.add(userI);

		insert userList;

		// As an individual User Create Policy Objects
		Account accountA;
		Account accountB;
		Account accountC;
		Account accountD;
		Account accountE;
		Account accountF;
		Account accountG;
		Account accountH;
		Account accountI;

		VRNA__Policy__c policyA;
		VRNA__Policy__c policyB;
		VRNA__Policy__c policyC;
		VRNA__Policy__c policyD;
		VRNA__Policy__c policyE;
		VRNA__Policy__c policyF;
		VRNA__Policy__c policyG;
		VRNA__Policy__c policyH;
		VRNA__Policy__c policyI;

		System.runAs(userA) {
			accountA = RI_TestUtility.createAccount('TestA Account');
			accountA.VRNA__Email__c = 'account.a@yopmail.com';
			accountA.Phone = '9998881111';
			accountA.Id = null;
			insert accountA;

			policyA = RI_TestUtility.createPolicy(accountA.Id, null, false);
            insert policyA;
		}

		System.runAs(userB) {
			accountB = RI_TestUtility.createAccount('TestB Account');
			accountB.VRNA__Email__c = 'account.b@yopmail.com';
			accountB.Phone = '9998882222';
			accountB.Id = null;
			insert accountB;

			policyB = RI_TestUtility.createPolicy(accountB.Id, null, false);
            insert policyB;
		}

		System.runAs(userC) {
			accountC = RI_TestUtility.createAccount('TestC Account');
			accountC.VRNA__Email__c = 'account.c@example.com';
			accountC.Phone = '9998883333';
			accountC.Id = null;
			insert accountC;

			policyC = RI_TestUtility.createPolicy(accountC.Id, null, false);
            insert policyC;
		}

		System.runAs(userD) {
			accountD = RI_TestUtility.createAccount('TestD Account');
			accountD.VRNA__Email__c = 'account.d@example.com';
			accountD.Phone = '9998884444';
			accountD.Id = null;
			insert accountD;

			policyD = RI_TestUtility.createPolicy(accountD.Id, null, false);
            insert policyD;
		}

		System.runAs(userE) {
			accountE = RI_TestUtility.createAccount('TestE Account');
			accountE.VRNA__Email__c = 'account.e@example.com';
			accountE.Phone = '9998885555';
			accountE.Id = null;
			insert accountE;

			policyE = RI_TestUtility.createPolicy(accountE.Id, null, false);
            insert policyE;
		}

		System.runAs(userF) {
			accountF = RI_TestUtility.createAccount('TestF Account');
			accountF.VRNA__Email__c = 'account.f@example.com';
			accountF.Phone = '9998886666';
			accountF.Id = null;
			insert accountF;

			policyF = RI_TestUtility.createPolicy(accountF.Id, null, false);
            insert policyF;
		}

		System.runAs(userG) {
			accountG = RI_TestUtility.createAccount('TestG Account');
			accountG.VRNA__Email__c = 'account.g@example.com';
			accountG.Phone = '9998887777';
			accountG.Agency__c = 'Renegade Insurance';
			accountG.Branch__c = 'HIG Insurance';
			accountG.Id = null;
			insert accountG;

			policyG = RI_TestUtility.createPolicy(accountG.Id, null, false);
			policyG.VRNA__Agency__c = 'Renegade Insurance';
			policyG.VRNA__Branch__c = 'HIG Insurance';
            insert policyG;
		}

		System.runAs(userH) {
			accountH = RI_TestUtility.createAccount('TestH Account');
			accountH.VRNA__Email__c = 'account.h@example.com';
			accountH.Phone = '9998888888';
			accountH.Agency__c = 'Renegade Insurance';
			accountH.Branch__c = 'HIG Insurance';
			accountH.Id = null;
			insert accountH;

			policyH = RI_TestUtility.createPolicy(accountH.Id, null, false);
			policyH.VRNA__Agency__c = 'Renegade Insurance';
			policyH.VRNA__Branch__c = 'HIG Insurance';
            insert policyH;
		}

		System.runAs(userI) {
			accountI = RI_TestUtility.createAccount('TestI Account');
			accountI.VRNA__Email__c = 'account.i@example.com';
			accountI.Phone = '9998889999';
			accountI.Agency__c = 'Renegade Insurance';
			accountI.Branch__c = 'HIG Insurance';
			accountI.Id = null;
			insert accountI;

			policyI = RI_TestUtility.createPolicy(accountI.Id, null, false);
			policyI.VRNA__Agency__c = 'Renegade Insurance';
			policyI.VRNA__Branch__c = 'HIG Insurance';
            insert policyI;
		}

		// Test the Accessibility Scenarios before sharing batch execution
		System.runAs(userA) {
			Database.SaveResult userApolicyA = Database.update(policyA, false);
			System.assertEquals(true, userApolicyA.isSuccess(), 'The update should be successful');

			Database.SaveResult userApolicyB = Database.update(policyB, false);
			System.assertEquals(false, userApolicyB.isSuccess(), 'The update should not be successful');

			Database.SaveResult userApolicyC = Database.update(policyC, false);
			System.assertEquals(false, userApolicyC.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userB) {
			Database.SaveResult userBpolicyB = Database.update(policyB, false);
			System.assertEquals(true, userBpolicyB.isSuccess(), 'The update should be successful');

			Database.SaveResult userBpolicyG = Database.update(policyG, false);
			System.assertEquals(false, userBpolicyG.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userE) {
			Database.SaveResult userEpolicyD = Database.update(policyD, false);
			System.assertEquals(false, userEpolicyD.isSuccess(), 'The update should not be successful');

			Database.SaveResult userEpolicyE = Database.update(policyE, false);
			System.assertEquals(true, userEpolicyE.isSuccess(), 'The update should be successful');

			Database.SaveResult userEpolicyF = Database.update(policyF, false);
			System.assertEquals(false, userEpolicyF.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userF) {
			Database.SaveResult userFpolicyF = Database.update(policyF, false);
			System.assertEquals(true, userFpolicyF.isSuccess(), 'The update should be successful');

			Database.SaveResult userFpolicyC = Database.update(policyC, false);
			System.assertEquals(false, userFpolicyC.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userH) {
			Database.SaveResult userHpolicyH = Database.update(policyH, false);
			System.assertEquals(true, userHpolicyH.isSuccess(), 'The update should be successful');

			Database.SaveResult userHpolicyD = Database.update(policyD, false);
			System.assertEquals(false, userHpolicyD.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userI) {
			Database.SaveResult userIpolicyG = Database.update(policyG, false);
			System.assertEquals(false, userIpolicyG.isSuccess(), 'The update should not be successful');

			Database.SaveResult userIpolicyH = Database.update(policyH, false);
			System.assertEquals(false, userIpolicyH.isSuccess(), 'The update should not be successful');

			Database.SaveResult userIpolicyI = Database.update(policyI, false);
			System.assertEquals(true, userIpolicyI.isSuccess(), 'The update should be successful');
		}

		// Create Agencies and Assign different Users to Different Agency
		System.runAs(adminUser) {
			// Platform Agency
			Agency__c platformAgency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
			platformAgency.Name = 'PlatformTest';
			platformAgency.Id = null;
			insert platformAgency;

			Agency_Member__c memberA = new Agency_Member__c(
				User__c = userA.Id,
				Agency__c = platformAgency.Id,
				Agency_Member_Role__c = 'Agency Manager'
			);

			Agency_Member__c memberB = new Agency_Member__c(
				User__c = userB.Id,
				Agency__c = platformAgency.Id,
				Agency_Member_Role__c = 'Producer'
			);

			Agency_Member__c memberC = new Agency_Member__c(
				User__c = userC.Id,
				Agency__c = platformAgency.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userB.Id
			);

			// Hive Agency
			Agency__c hiveAgency = new Agency__c(Agency_Type__c = 'Hive', Agency_Status__c = 'Active');
			hiveAgency.Name = 'HiveTest';
			hiveAgency.Id = null;
			insert hiveAgency;

			Agency_Member__c memberD = new Agency_Member__c(
				User__c = userD.Id,
				Agency__c = hiveAgency.Id,
				Agency_Member_Role__c = 'Hive Manager'
			);

			Agency_Member__c memberE = new Agency_Member__c(
				User__c = userE.Id,
				Agency__c = hiveAgency.Id,
				Agency_Member_Role__c = 'Producer'
			);

			Agency_Member__c memberF = new Agency_Member__c(
				User__c = userF.Id,
				Agency__c = hiveAgency.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userE.Id
			);

			// Retail Agency
			Agency__c retailAgency = new Agency__c(Agency_Type__c = 'Retail', Agency_Status__c = 'Active');
			retailAgency.Name = 'HIG Insurance';
			retailAgency.Id = null;
			insert retailAgency;

			Agency_Member__c memberG = new Agency_Member__c(
				User__c = userG.Id,
				Agency__c = retailAgency.Id,
				Agency_Member_Role__c = 'Agency Manager'
			);

			Agency_Member__c memberH = new Agency_Member__c(
				User__c = userH.Id,
				Agency__c = retailAgency.Id,
				Agency_Member_Role__c = 'Producer'
			);

			Agency_Member__c memberI = new Agency_Member__c(
				User__c = userI.Id,
				Agency__c = retailAgency.Id,
				Agency_Member_Role__c = 'Subproducer',
				Primary_Producer__c = userH.Id
			);

			List<Agency_Member__c> agencyMemberList = new List<Agency_Member__c>();
			agencyMemberList.add(memberA);
			agencyMemberList.add(memberB);
			agencyMemberList.add(memberC);
			agencyMemberList.add(memberD);
			agencyMemberList.add(memberE);
			agencyMemberList.add(memberF);
			agencyMemberList.add(memberG);
			agencyMemberList.add(memberH);
			agencyMemberList.add(memberI);
			insert agencyMemberList;

			platformAgencyId = platformAgency.Id;
			hiveAgencyId = hiveAgency.Id;
			retailAgencyId = retailAgency.Id;
		}

		// Execute the batch
		Test.startTest();
		Database.executeBatch(new RI_Policy_AMSharing(platformAgencyId));
		Database.executeBatch(new RI_Policy_AMSharing(hiveAgencyId));
		Database.executeBatch(new RI_Policy_AMSharing(retailAgencyId));
		Test.stopTest();

		// Test the Accessibility Scenarios after sharing batch execution
		System.runAs(userA) {
			Database.SaveResult userApolicyB = Database.update(policyB, false);
			System.assertEquals(true, userApolicyB.isSuccess(), 'The update should be successful');

			Database.SaveResult userApolicyC = Database.update(policyC, false);
			System.assertEquals(true, userApolicyC.isSuccess(), 'The update should be successful');

			Database.SaveResult userApolicyE = Database.update(policyE, false);
			System.assertEquals(false, userApolicyE.isSuccess(), 'The update should not be successful');

			Database.SaveResult userApolicyI = Database.update(policyI, false);
			System.assertEquals(false, userApolicyI.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userB) {
			Database.SaveResult userBpolicyA = Database.update(policyA, false);
			System.assertEquals(false, userBpolicyA.isSuccess(), 'The update should not be successful');

			Database.SaveResult userBpolicyC = Database.update(policyC, false);
			System.assertEquals(true, userBpolicyC.isSuccess(), 'The update should be successful');

			Database.SaveResult userBpolicyF = Database.update(policyF, false);
			System.assertEquals(false, userBpolicyF.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userC) {
			Database.SaveResult userCpolicyA = Database.update(policyA, false);
			System.assertEquals(false, userCpolicyA.isSuccess(), 'The update should not be successful');

			Database.SaveResult userCpolicyB = Database.update(policyB, false);
			System.assertEquals(false, userCpolicyB.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userD) {
			Database.SaveResult userDpolicyA = Database.update(policyA, false);
			System.assertEquals(false, userDpolicyA.isSuccess(), 'The update should not be successful');

			Database.SaveResult userDpolicyE = Database.update(policyE, false);
			System.assertEquals(true, userDpolicyE.isSuccess(), 'The update should be successful');

			Database.SaveResult userDpolicyF = Database.update(policyF, false);
			System.assertEquals(true, userDpolicyF.isSuccess(), 'The update should be successful');
		}

		System.runAs(userE) {
			Database.SaveResult userEpolicyD = Database.update(policyD, false);
			System.assertEquals(false, userEpolicyD.isSuccess(), 'The update should not be successful');

			Database.SaveResult userEpolicyF = Database.update(policyF, false);
			System.assertEquals(true, userEpolicyF.isSuccess(), 'The update should be successful');
		}

		System.runAs(userF) {
			Database.SaveResult userFpolicyD = Database.update(policyD, false);
			System.assertEquals(false, userFpolicyD.isSuccess(), 'The update should not be successful');

			Database.SaveResult userFpolicyE = Database.update(policyE, false);
			System.assertEquals(false, userFpolicyE.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userG) {
			Database.SaveResult userGpolicyH = Database.update(policyH, false);
			System.assertEquals(true, userGpolicyH.isSuccess(), 'The update should be successful');

			Database.SaveResult userGpolicyI = Database.update(policyI, false);
			System.assertEquals(true, userGpolicyI.isSuccess(), 'The update should be successful');
		}

		System.runAs(userH) {
			Database.SaveResult userHpolicyG = Database.update(policyG, false);
			System.assertEquals(true, userHpolicyG.isSuccess(), 'The update should be successful');

			Database.SaveResult userHpolicyI = Database.update(policyI, false);
			System.assertEquals(true, userHpolicyI.isSuccess(), 'The update should be successful');
		}

		System.runAs(userI) {
			Database.SaveResult userIpolicyG = Database.update(policyG, false);
			System.assertEquals(false, userIpolicyG.isSuccess(), 'The update should not be successful');

			Database.SaveResult userIpolicyH = Database.update(policyH, false);
			System.assertEquals(false, userIpolicyH.isSuccess(), 'The update should not be successful');
		}
	}
}
