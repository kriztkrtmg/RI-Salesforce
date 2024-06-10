@SuppressWarnings('PMD.NcssMethodCount')
@isTest
public class RI_Account_AMSharing_TEST {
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

		// As an individual User Create Account Objects
		Account accountA;
		Account accountB;
		Account accountC;
		Account accountD;
		Account accountE;
		Account accountF;
		Account accountG;
		Account accountH;
		Account accountI;

		System.runAs(userA) {
			accountA = RI_TestUtility.createAccount('TestA Account');
			accountA.VRNA__Email__c = 'account.a@yopmail.com';
			accountA.Phone = '9998881111';
			accountA.Id = null;
			insert accountA;
		}

		System.runAs(userB) {
			accountB = RI_TestUtility.createAccount('TestB Account');
			accountB.VRNA__Email__c = 'account.b@yopmail.com';
			accountB.Phone = '9998882222';
			accountB.Id = null;
			insert accountB;
		}

		System.runAs(userC) {
			accountC = RI_TestUtility.createAccount('TestC Account');
			accountC.VRNA__Email__c = 'account.c@example.com';
			accountC.Phone = '9998883333';
			accountC.Id = null;
			insert accountC;
		}

		System.runAs(userD) {
			accountD = RI_TestUtility.createAccount('TestD Account');
			accountD.VRNA__Email__c = 'account.d@example.com';
			accountD.Phone = '9998884444';
			accountD.Id = null;
			insert accountD;
		}

		System.runAs(userE) {
			accountE = RI_TestUtility.createAccount('TestE Account');
			accountE.VRNA__Email__c = 'account.e@example.com';
			accountE.Phone = '9998885555';
			accountE.Id = null;
			insert accountE;
		}

		System.runAs(userF) {
			accountF = RI_TestUtility.createAccount('TestF Account');
			accountF.VRNA__Email__c = 'account.f@example.com';
			accountF.Phone = '9998886666';
			accountF.Id = null;
			insert accountF;
		}

		System.runAs(userG) {
			accountG = RI_TestUtility.createAccount('TestG Account');
			accountG.VRNA__Email__c = 'account.g@example.com';
			accountG.Phone = '9998887777';
			accountG.Agency__c = 'Renegade Insurance';
			accountG.Branch__c = 'HIG Insurance';
			accountG.Id = null;
			insert accountG;
		}

		System.runAs(userH) {
			accountH = RI_TestUtility.createAccount('TestH Account');
			accountH.VRNA__Email__c = 'account.h@example.com';
			accountH.Phone = '9998888888';
			accountH.Agency__c = 'Renegade Insurance';
			accountH.Branch__c = 'HIG Insurance';
			accountH.Id = null;
			insert accountH;
		}

		System.runAs(userI) {
			accountI = RI_TestUtility.createAccount('TestI Account');
			accountI.VRNA__Email__c = 'account.i@example.com';
			accountI.Phone = '9998889999';
			accountI.Agency__c = 'Renegade Insurance';
			accountI.Branch__c = 'HIG Insurance';
			accountI.Id = null;
			insert accountI;
		}

		// Test the Accessibility Scenarios before sharing batch execution
		System.runAs(userA) {
			Database.SaveResult userAaccountA = Database.update(accountA, false);
			System.assertEquals(true, userAaccountA.isSuccess(), 'The update should be successful');

			Database.SaveResult userAaccountB = Database.update(accountB, false);
			System.assertEquals(false, userAaccountB.isSuccess(), 'The update should not be successful');

			Database.SaveResult userAaccountC = Database.update(accountC, false);
			System.assertEquals(false, userAaccountC.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userB) {
			Database.SaveResult userBaccountB = Database.update(accountB, false);
			System.assertEquals(true, userBaccountB.isSuccess(), 'The update should be successful');

			Database.SaveResult userBaccountG = Database.update(accountG, false);
			System.assertEquals(false, userBaccountG.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userE) {
			Database.SaveResult userEaccountD = Database.update(accountD, false);
			System.assertEquals(false, userEaccountD.isSuccess(), 'The update should not be successful');

			Database.SaveResult userEaccountE = Database.update(accountE, false);
			System.assertEquals(true, userEaccountE.isSuccess(), 'The update should be successful');

			Database.SaveResult userEaccountF = Database.update(accountF, false);
			System.assertEquals(false, userEaccountF.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userF) {
			Database.SaveResult userFaccountF = Database.update(accountF, false);
			System.assertEquals(true, userFaccountF.isSuccess(), 'The update should be successful');

			Database.SaveResult userFaccountC = Database.update(accountC, false);
			System.assertEquals(false, userFaccountC.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userH) {
			Database.SaveResult userHaccountH = Database.update(accountH, false);
			System.assertEquals(true, userHaccountH.isSuccess(), 'The update should be successful');

			Database.SaveResult userHaccountD = Database.update(accountD, false);
			System.assertEquals(false, userHaccountD.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userI) {
			Database.SaveResult userIaccountG = Database.update(accountG, false);
			System.assertEquals(false, userIaccountG.isSuccess(), 'The update should not be successful');

			Database.SaveResult userIaccountH = Database.update(accountH, false);
			System.assertEquals(false, userIaccountH.isSuccess(), 'The update should not be successful');

			Database.SaveResult userIaccountI = Database.update(accountI, false);
			System.assertEquals(true, userIaccountI.isSuccess(), 'The update should be successful');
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
		Database.executeBatch(new RI_Account_AMSharing(platformAgencyId));
		Database.executeBatch(new RI_Account_AMSharing(hiveAgencyId));
		Database.executeBatch(new RI_Account_AMSharing(retailAgencyId));
		Test.stopTest();

		// Test the Accessibility Scenarios after sharing batch execution
		System.runAs(userA) {
			Database.SaveResult userAaccountB = Database.update(accountB, false);
			System.assertEquals(true, userAaccountB.isSuccess(), 'The update should be successful');

			Database.SaveResult userAaccountC = Database.update(accountC, false);
			System.assertEquals(true, userAaccountC.isSuccess(), 'The update should be successful');

			Database.SaveResult userAaccountE = Database.update(accountE, false);
			System.assertEquals(false, userAaccountE.isSuccess(), 'The update should not be successful');

			Database.SaveResult userAaccountI = Database.update(accountI, false);
			System.assertEquals(false, userAaccountI.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userB) {
			Database.SaveResult userBaccountA = Database.update(accountA, false);
			System.assertEquals(false, userBaccountA.isSuccess(), 'The update should not be successful');

			Database.SaveResult userBaccountC = Database.update(accountC, false);
			System.assertEquals(true, userBaccountC.isSuccess(), 'The update should be successful');

			Database.SaveResult userBaccountF = Database.update(accountF, false);
			System.assertEquals(false, userBaccountF.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userC) {
			Database.SaveResult userCaccountA = Database.update(accountA, false);
			System.assertEquals(false, userCaccountA.isSuccess(), 'The update should not be successful');

			Database.SaveResult userCaccountB = Database.update(accountB, false);
			System.assertEquals(false, userCaccountB.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userD) {
			Database.SaveResult userDaccountA = Database.update(accountA, false);
			System.assertEquals(false, userDaccountA.isSuccess(), 'The update should not be successful');

			Database.SaveResult userDaccountE = Database.update(accountE, false);
			System.assertEquals(true, userDaccountE.isSuccess(), 'The update should be successful');

			Database.SaveResult userDaccountF = Database.update(accountF, false);
			System.assertEquals(true, userDaccountF.isSuccess(), 'The update should be successful');
		}

		System.runAs(userE) {
			Database.SaveResult userEaccountD = Database.update(accountD, false);
			System.assertEquals(false, userEaccountD.isSuccess(), 'The update should not be successful');

			Database.SaveResult userEaccountF = Database.update(accountF, false);
			System.assertEquals(true, userEaccountF.isSuccess(), 'The update should be successful');
		}

		System.runAs(userF) {
			Database.SaveResult userFaccountD = Database.update(accountD, false);
			System.assertEquals(false, userFaccountD.isSuccess(), 'The update should not be successful');

			Database.SaveResult userFaccountE = Database.update(accountE, false);
			System.assertEquals(false, userFaccountE.isSuccess(), 'The update should not be successful');
		}

		System.runAs(userG) {
			Database.SaveResult userGaccountH = Database.update(accountH, false);
			System.assertEquals(true, userGaccountH.isSuccess(), 'The update should be successful');

			Database.SaveResult userGaccountI = Database.update(accountI, false);
			System.assertEquals(true, userGaccountI.isSuccess(), 'The update should be successful');
		}

		System.runAs(userH) {
			Database.SaveResult userHaccountG = Database.update(accountG, false);
			System.assertEquals(true, userHaccountG.isSuccess(), 'The update should be successful');

			Database.SaveResult userHaccountI = Database.update(accountI, false);
			System.assertEquals(true, userHaccountI.isSuccess(), 'The update should be successful');
		}

		System.runAs(userI) {
			Database.SaveResult userIaccountG = Database.update(accountG, false);
			System.assertEquals(false, userIaccountG.isSuccess(), 'The update should not be successful');

			Database.SaveResult userIaccountH = Database.update(accountH, false);
			System.assertEquals(false, userIaccountH.isSuccess(), 'The update should not be successful');
		}
	}
}
