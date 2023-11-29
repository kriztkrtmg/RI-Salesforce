@isTest
private class RI_PartnerStageScheduler_TEST{
    @IsTest
    private static void testPartnerStageScheduler(){
        // Create test data: Partners and related Leads
        Partner__c partner1 = new Partner__c(Name = 'Partner 1');
        Partner__c partner2 = new Partner__c(Name = 'Partner 2');
        Partner__c partner3 = new Partner__c(Name = 'Partner 3');

        insert new List<Partner__c>{ partner1, partner2, partner3 };

        Account account1 = new Account(Partner__c = partner1.Id, VRNA__Last_Name__c = 'Test1');
        Account account2 = new Account(Partner__c = partner1.Id, VRNA__Last_Name__c = 'Test2');
        Account account3 = new Account(Partner__c = partner1.Id, VRNA__Last_Name__c = 'Test3');
        Account account4 = new Account(Partner__c = partner1.Id, VRNA__Last_Name__c = 'Test4');
        Account account5 = new Account(Partner__c = partner2.Id, VRNA__Last_Name__c = 'Test5');
        Account account6 = new Account(Partner__c = partner2.Id, VRNA__Last_Name__c = 'Test6');

        insert new List<Account>{ account1, account2, account3, account4, account5, account6 };

        // Start batch job
        Test.startTest();
        RI_PartnerStageScheduler scheduler = new RI_PartnerStageScheduler();
        Database.executeBatch(scheduler);
        Test.stopTest();

        // Verify results
        partner1 = [SELECT Id, Stage__c
                    FROM Partner__c
                    WHERE Id = :partner1.Id];
        partner2 = [SELECT Id, Stage__c
                    FROM Partner__c
                    WHERE Id = :partner2.Id];
        partner3 = [SELECT Id, Stage__c
                    FROM Partner__c
                    WHERE Id = :partner3.Id];

        System.assertEquals('Active', partner1.Stage__c, 'Partner 1 should be Active');
        System.assertEquals('In-play', partner2.Stage__c, 'Partner 2 should be In-play');
        System.assertEquals('Engaging', partner3.Stage__c, 'Partner 3 should be Engaging');
    }

}