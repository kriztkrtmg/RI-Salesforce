@SuppressWarnings( 'PMD.VariableNamingConventions' )
@IsTest
private class RI_InboundLeadFormHelper_TEST {
    static final List<Inbound_Lead_Form__c> testInboundLeadForms = new List<Inbound_Lead_Form__c>();

    @IsTest
    private static void testGetInboundLeadFormsByUserIds() {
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

        System.runAs(adminUser) {
            Inbound_Lead_Form__c inboundLeadForm1 = RI_TestUtility.createInboundLeadForm(adminUser);
            testInboundLeadForms.add(inboundLeadForm1);
            Inbound_Lead_Form__c inboundLeadForm2 = RI_TestUtility.createInboundLeadForm(adminUser);
            testInboundLeadForms.add(inboundLeadForm2);
            insert testInboundLeadForms;
        }

        Map<Id, List<Inbound_Lead_Form__c>> resultInboundLeadForms;
        List<Id> userIds = new List<Id>{adminUser.Id};

        Test.startTest();
        resultInboundLeadForms = RI_InboundLeadFormHelper.getInboundLeadFormsByUserIds(userIds);
        Test.stopTest();

        System.assertEquals(1, resultInboundLeadForms.size(), 'One User with Inbound Lead Forms was expected but not found');
        System.assertEquals(2, resultInboundLeadForms.get(adminUser.Id).size(), 'Two Inbound Lead Forms were expected, but not found.');
    }

    @IsTest
    private static void testGetInboundLeadFormByIdSuccess() {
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

        System.runAs(adminUser) {
            Inbound_Lead_Form__c inboundLeadForm1 = RI_TestUtility.createInboundLeadForm(adminUser);
            inboundLeadForm1.Id = null;
            testInboundLeadForms.add(inboundLeadForm1);
            insert testInboundLeadForms;
        }

        Inbound_Lead_Form__c queriedInboundLeadForm = null;

        Test.startTest();
        queriedInboundLeadForm = RI_InboundLeadFormHelper.getInboundLeadFormById(testInboundLeadForms[0].Id);
        Test.stopTest();

        System.assertNotEquals(null, queriedInboundLeadForm, 'Inbound Lead Form was not found.');
    }

    @IsTest
    private static void testGetInboundLeadFormByIdFailure() {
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

        // Creating but not inserting, so the exception is thrown.
        Inbound_Lead_Form__c inboundLeadForm1 = RI_TestUtility.createInboundLeadForm(adminUser);

        Inbound_Lead_Form__c queriedInboundLeadForm = null;
        Test.startTest();
        queriedInboundLeadForm = RI_InboundLeadFormHelper.getInboundLeadFormById(inboundLeadForm1.Id);
        Test.stopTest();

        System.assertEquals(null, queriedInboundLeadForm, 'Inbound Lead Form was found.');
    }
}