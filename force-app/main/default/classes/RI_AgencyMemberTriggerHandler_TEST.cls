@isTest
private class RI_AgencyMemberTriggerHandler_TEST {
	@isTest
	private static void testGetEmployeeUserMap() {
		User adminUser = RI_TestUtility.createAdminUser();
		Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

		User userA = RI_TestUtility.createUser('Test', 'UserA', profileId);
		userA.Username = 'test.user.a@yopmail.com';
		userA.Email = 'test.user.a@yopmail.com';
		userA.Id = null;
		insert userA;

		User userB = RI_TestUtility.createUser('Test', 'UserB', profileId);
		userB.Username = 'test.user.b@yopmail.com';
		userB.Email = 'test.user.b@yopmail.com';
		userB.Id = null;
		insert userB;

		// Create mock accounts
		System.runAs(adminUser) {
            Account employeeRecordAccount;
            Account primaryProducer;

			employeeRecordAccount = RI_TestUtility.createEmployeeAccount('User A', userA.Id);
            employeeRecordAccount.VRNA__Email__c = 'test.user.a@yopmail.com';
			insert employeeRecordAccount;
			
            primaryProducer = RI_TestUtility.createEmployeeAccount('User B', userB.Id);
            primaryProducer.VRNA__Email__c = 'test.user.b@yopmail.com';
			insert primaryProducer;

			Agency__c platformAgency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
			platformAgency.Name = 'PlatformTest';
			platformAgency.Id = null;
			insert platformAgency;

			Agency_Member__c agencyMember = new Agency_Member__c(
				Employee_Record_Account__c = employeeRecordAccount.Id,
				Primary_Producer_Employee_Record__c = primaryProducer.Id,
				Agency__c = platformAgency.Id,
				Agency_Member_Role__c = 'Subproducer'
			);
			insert agencyMember;

			// Verify the result
			Agency_Member__c agencyMemberToTest = [
				SELECT Id, User__c, Primary_Producer__c
				FROM Agency_Member__c
				WHERE Id = :agencyMember.Id
			];
			System.assertEquals(userA.Id, agencyMemberToTest.User__c, 'User__c field did not update successfully');
			System.assertEquals(
				userB.Id,
				agencyMemberToTest.Primary_Producer__c,
				'Primary_Producer__c field did not update successfully'
			);
		}
	}
}
