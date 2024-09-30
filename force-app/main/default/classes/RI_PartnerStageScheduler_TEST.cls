@isTest
private class RI_PartnerStageScheduler_TEST {
	@IsTest
	private static void testPartnerStageScheduler() {
		// Create test data: Partners and related Accounts
		Partner__c partner1 = new Partner__c(Name = 'Partner 1', CreatedDate = Date.today().addDays(-61));
		Partner__c partner2 = new Partner__c(Name = 'Partner 2', CreatedDate = Date.today().addDays(-61));
		Partner__c partner3 = new Partner__c(Name = 'Partner 3', CreatedDate = Date.today().addDays(-30));
		Partner__c partner4 = new Partner__c(Name = 'Partner 4', CreatedDate = Date.today().addDays(-61));

		insert new List<Partner__c>{ partner1, partner2, partner3, partner4 };

		// Create Accounts associated with partners
		Account account1 = RI_TestUtility.createAccountWithPartner('Test1', partner1.Id);
		account1.VRNA__Email__c = String.valueOf(Math.random()) + '@test1.com';
		account1.Phone = String.valueOf(Math.round(Math.random() * 9));
		Account account2 = RI_TestUtility.createAccountWithPartner('Test2', partner1.Id);
		account2.VRNA__Email__c = String.valueOf(Math.random()) + '@test2.com';
		account2.Phone = String.valueOf(Math.round(Math.random() * 9));
		Account account3 = RI_TestUtility.createAccountWithPartner('Test3', partner1.Id);
		account3.VRNA__Email__c = String.valueOf(Math.random()) + '@test3.com';
		account3.Phone = String.valueOf(Math.round(Math.random() * 9));
		Account account4 = RI_TestUtility.createAccountWithPartner('Test4', partner1.Id);
		account4.VRNA__Email__c = String.valueOf(Math.random()) + '@test4.com';
		account4.Phone = String.valueOf(Math.round(Math.random() * 9));
		Account account5 = RI_TestUtility.createAccountWithPartner('Test5', partner2.Id);
		account5.VRNA__Email__c = String.valueOf(Math.random()) + '@test5.com';
		account5.Phone = String.valueOf(Math.round(Math.random() * 9));
		Account account6 = RI_TestUtility.createAccountWithPartner('Test6', partner2.Id);
		account6.VRNA__Email__c = String.valueOf(Math.random()) + '@test6.com';
		account6.Phone = String.valueOf(Math.round(Math.random() * 9));

		insert new List<Account>{ account1, account2, account3, account4, account5, account6 };

		// Start batch job
		Test.startTest();
		RI_PartnerStageScheduler scheduler = new RI_PartnerStageScheduler();
		Database.executeBatch(scheduler);
		Test.stopTest();

		// Verify results
		partner1 = [SELECT Id, Stage__c FROM Partner__c WHERE Id = :partner1.Id];
		partner2 = [SELECT Id, Stage__c FROM Partner__c WHERE Id = :partner2.Id];
		partner3 = [SELECT Id, Stage__c FROM Partner__c WHERE Id = :partner3.Id];
		partner4 = [SELECT Id, Stage__c FROM Partner__c WHERE Id = :partner4.Id];

		System.assertEquals('Active', partner1.Stage__c, 'Partner 1 should be Active');
		System.assertEquals('In-play', partner2.Stage__c, 'Partner 2 should be In-play');
		System.assertEquals('Engaging', partner3.Stage__c, 'Partner 3 should be Engaging');
		System.assertEquals('Inactive', partner4.Stage__c, 'Partner 4 should be Inactive');
	}
}
