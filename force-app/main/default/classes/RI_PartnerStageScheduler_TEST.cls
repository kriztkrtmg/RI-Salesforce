@isTest
private class RI_PartnerStageScheduler_TEST {
    @IsTest
    private static void testPartnerStageScheduler() {
        // Create test data: Partners and related Accounts
        Partner__c partner1 = RI_TestUtility.createPartner();
        partner1.Name = 'Partner 1';
        partner1.CreatedDate = Date.today().addDays(-61);
        partner1.Claim_Status__c = 'Claimed';

        Partner__c partner2 = RI_TestUtility.createPartner();
        partner2.Name = 'Partner 2';
        partner2.CreatedDate = Date.today().addDays(-61);
        partner2.Claim_Status__c = 'Claimed';

        Partner__c partner3 = RI_TestUtility.createPartner();
        partner3.Name = 'Partner 3';
        partner3.CreatedDate = Date.today().addDays(-30);
        partner3.Stage__c = 'Nurturing'; // Set initial stage to Nurturing
        partner3.Claim_Status__c = 'Claimed';

        Partner__c partner4 = RI_TestUtility.createPartner();
        partner4.Name = 'Partner 4';
        partner4.CreatedDate = Date.today().addDays(-61);
        partner4.Claim_Status__c = 'Claimed';

        insert new List<Partner__c>{ partner1, partner2, partner3, partner4 };

        // Create Accounts associated with partners
        List<Account> accounts = new List<Account>();
        for (Integer i = 1; i <= 4; i++) {
            Account acc = RI_TestUtility.createAccountWithPartner('Test' + i, partner1.Id);
            acc.VRNA__Email__c = 'test' + i + '@test.com';
            acc.Phone = String.valueOf(Math.round(Math.random() * 9));
            accounts.add(acc);
        }

        for (Integer i = 5; i <= 6; i++) {
            Account acc = RI_TestUtility.createAccountWithPartner('Test' + i, partner2.Id);
            acc.VRNA__Email__c = 'test' + i + '@test.com';
            acc.Phone = String.valueOf(Math.round(Math.random() * 9));
            accounts.add(acc);
        }

        // Add a lead for Partner 3 that's between 30-60 days old to keep it in Nurturing
        Account partner3Account = RI_TestUtility.createAccountWithPartner('Test Partner 3', partner3.Id);
        partner3Account.VRNA__Email__c = 'test3@test.com';
        partner3Account.Phone = String.valueOf(Math.round(Math.random() * 9));
        partner3Account.CreatedDate = Date.today().addDays(-45); // Between 30-60 days
        accounts.add(partner3Account);

        insert accounts;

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
        System.assertEquals('Active', partner2.Stage__c, 'Partner 2 should be Active');
        System.assertEquals('Nurturing', partner3.Stage__c, 'Partner 3 should be Nurturing');
        System.assertEquals('Inactive', partner4.Stage__c, 'Partner 4 should be Inactive');
    }

    @IsTest
    private static void testEmptyBatch() {
        // Delete all partners to test empty batch scenario
        delete [SELECT Id FROM Partner__c];

        Test.startTest();
        RI_PartnerStageScheduler scheduler = new RI_PartnerStageScheduler();
        Database.executeBatch(scheduler);
        Test.stopTest();

        // Verify no errors occur with empty batch
        System.assertEquals(0, [SELECT COUNT() FROM Partner__c], 'No partners should exist');
    }

    @IsTest
    private static void testDroppedPartnerStage() {
        // Create a partner in Dropped stage
        Partner__c droppedPartner = RI_TestUtility.createPartner();
        droppedPartner.Name = 'Dropped Partner';
        droppedPartner.Stage__c = 'Dropped';
        droppedPartner.Reason__c = 'Consistently Low-Quality Referrals';
        droppedPartner.CreatedDate = Date.today().addDays(-61);
        droppedPartner.Claim_Status__c = 'Claimed';
        insert droppedPartner;

        // Create an account for the dropped partner
        Account account = RI_TestUtility.createAccountWithPartner('Test Dropped', droppedPartner.Id);
        account.VRNA__Email__c = 'test@dropped.com';
        account.Phone = '1234567890';
        insert account;

        Test.startTest();
        RI_PartnerStageScheduler scheduler = new RI_PartnerStageScheduler();
        Database.executeBatch(scheduler);
        Test.stopTest();

        // Verify the partner remains in Dropped stage
        droppedPartner = [SELECT Id, Stage__c FROM Partner__c WHERE Id = :droppedPartner.Id];
        System.assertEquals('Dropped', droppedPartner.Stage__c, 'Dropped partner should remain in Dropped stage');
    }
}
