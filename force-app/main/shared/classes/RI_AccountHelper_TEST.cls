@SuppressWarnings('PMD.VariableNamingConventions')
@IsTest
private class RI_AccountHelper_TEST {
    static final List<Inbound_Lead_Form__c> testInboundLeadForms = new List<Inbound_Lead_Form__c>();
    @IsTest
    private static void testGetAccountByInboundLeadFormIdSuccess() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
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

        System.runAs(adminUser) {
            Inbound_Lead_Form__c inboundLeadForm1 = createInboundLeadForm(adminUser);
            testInboundLeadForms.add(inboundLeadForm1);
            insert testInboundLeadForms;

            Account account = createAccount(adminUser);
            insert account;

            account.Inbound_Lead_Form__c = inboundLeadForm1.Id;
            update account;
        }

        Boolean exceptionThrown;
        Account queriedAccount;
        Test.startTest();
        try {
            queriedAccount = RI_AccountHelper.getAccountByInboundLeadFormId(testInboundLeadForms[0].Id);
            exceptionThrown = false;
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(false, exceptionThrown, 'Exception thrown, no account was found.');
        System.assertNotEquals(null, queriedAccount, 'Account was not found');
    }

    @IsTest
    private static void testGetAccountByInboundLeadFormIdFailure() {
        Boolean exceptionThrown;
        Account queriedAccount;
        Test.startTest();
        try {
            queriedAccount = RI_AccountHelper.getAccountByInboundLeadFormId('34278947329afsare');
            exceptionThrown = false;
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Exception not thrown, account was found.');
        System.assertEquals(null, queriedAccount, 'Account was found.');
    }

    @IsTest
    private static void testGetAccountByLeadIdSuccess() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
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

        Account account = null;
        System.runAs(adminUser) {
            account = createAccount(adminUser);
            insert account;
        }

        Boolean exceptionThrown;
        Account queriedAccount;
        Test.startTest();
        try {
            queriedAccount = RI_AccountHelper.getAccountByAccountId(account.Id);
            exceptionThrown = false;
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(false, exceptionThrown, 'Exception thrown, no account was found.');
        System.assertNotEquals(null, queriedAccount, 'Account was not found');
    }

    @IsTest
    private static void testGetAccountByLeadIdFailure() {
        Boolean exceptionThrown;
        Account queriedAccount;
        Test.startTest();
        try {
            queriedAccount = RI_AccountHelper.getAccountByAccountId('34278947329afsare');
            exceptionThrown = false;
        } catch (Exception e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown, 'Exception not thrown, account was found.');
        System.assertEquals(null, queriedAccount, 'Account was found.');
    }

    @IsTest
    private static void testGetAccountByPolicyId() {
        // Create a test Account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;
        // Create test policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert policy;
        Test.startTest();
        Account queriedAccount = RI_AccountHelper.getAccountByPolicyId(policy.Id);
        Test.stopTest();
        System.assertNotEquals(null, queriedAccount, 'Account should be found.');
    }

    private static Inbound_Lead_Form__c createInboundLeadForm(User user) {
        Inbound_Lead_Form__c inboundLeadForm = new Inbound_Lead_Form__c();
        inboundLeadForm.OwnerId = user.Id;
        inboundLeadForm.Active__c = true;
        inboundLeadForm.Name = 'Inbound Lead Form ' + String.valueOf(Math.random());
        inboundLeadForm.Source__c = 'Personal';
        inboundLeadForm.Template__c = 'Home;Auto';
        inboundLeadForm.UUID__c = 'External' + String.valueOf(Math.random());
        inboundLeadForm.QR_Code__c = 'http://qrcode.com/' + String.valueOf(Math.random());
        inboundLeadForm.Link__c = 'http://link.com/' + String.valueOf(Math.random());
        inboundLeadForm.Type__c = 'PERSONAL';

        return inboundLeadForm;
    }

    private static Account createAccount(User user) {
        Account account = new Account();
        account.Name = 'Company ' + String.valueOf(Math.random());
        account.Phone = '3243289472';
        account.OwnerId = user.Id;
        account.VRNA__Email__c = 'test678@test.com';
        account.VRNA__First_Name__c = 'Test';
        account.VRNA__Last_Name__c = 'test';
        return account;
    }
}
