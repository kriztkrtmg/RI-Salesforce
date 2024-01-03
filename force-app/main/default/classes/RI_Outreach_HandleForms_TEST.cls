@IsTest
private class RI_Outreach_HandleForms_TEST {
    
    @IsTest
    private static void testAfterInsert() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(
            DeveloperName = 'Role',
            Name = 'Role'
        );
        insert role;

        User adminUser = new User(
            Username = 'admin@renegadeinsurance.com',
            Email = 'admin@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;
        
        Test.startTest();
        
        System.runAs(adminUser) {
            Account account = RI_TestUtility.createAccount('Test');
            account.OwnerId = adminUser.Id;
            insert account;
            
            Contact contact = RI_TestUtility.createContact();
            contact.OwnerId = adminUser.Id;
            contact.AccountId = account.Id;
            insert contact;
            
            Outreach__C outreach = RI_TestUtility.createOutreach();
            outreach.OwnerId = adminUser.Id;
        	outreach.Id = null;
            outreach.Account__c = account.Id;
            outreach.Contact__c = contact.Id;
            insert outreach;
        }

        List<Outreach__c> checkOutreach = [SELECT Id, Status__c FROM Outreach__c];

        System.assertEquals(1, checkOutreach.size(), 'Outreach Forms size does not match.');
        System.assert(String.isNotBlank(checkOutreach[0].Status__c), 'SENT');
        
        Test.stopTest();
    }
}