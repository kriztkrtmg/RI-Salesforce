@IsTest
private class RI_UserHelperTest {
    @IsTest
    private static void testGetUserByIdSuccess() {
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
            UserRoleId = role.Id
        );
        insert adminUser;
        User queriedUser = null;

        Test.startTest();
        queriedUser = RI_UserHelper.getUserById(adminUser.Id);
        Test.stopTest();

        System.assertNotEquals(null, queriedUser, 'Queried user not found for UserId.');
        System.assertEquals('admin@renegadeinsurance.com', queriedUser.Email, 'Email does not match.');
        System.assertEquals('admin@renegadeinsurance.com', queriedUser.Username, 'Username does not match.');
    }

    @IsTest
    private static void testGetUserByIdFailure() {
        User queriedUser = null;
        Boolean exceptionThrown;
        Test.startTest();
        exceptionThrown = false;
        Test.stopTest();

        System.assertEquals(null, queriedUser, 'Queried user was found.');
    }

    @IsTest
    private static void testGetUserByUsernameSuccess() {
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
            UserRoleId = role.Id
        );
        insert adminUser;
        User queriedUser = null;

        Test.startTest();
        queriedUser = RI_UserHelper.getUserByUsername('admin@renegadeinsurance.com');
        Test.stopTest();

        System.assertNotEquals(null, queriedUser, 'Queried user not found for Username.');
        System.assertEquals('admin@renegadeinsurance.com', queriedUser.Email, 'Email does not match.');
        System.assertEquals('admin@renegadeinsurance.com', queriedUser.Username, 'Username does not match.');
    }

    @IsTest
    private static void testGetUserByUsernameFailure() {
        User queriedUser = null;
        Boolean exceptionThrown;

        Test.startTest();
        try {
            queriedUser = RI_UserHelper.getUserByUsername('test@renegadeinsurance.com');
            exceptionThrown = false;
        } catch (Exception ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(false, exceptionThrown, 'Exception was thrown.');
        System.assertEquals(null, queriedUser, 'Queried user was found.');
    }

    @IsTest
    private static void testGetUserByEmailAddressSuccess() {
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
            UserRoleId = role.Id
        );
        insert adminUser;
        User queriedUser = null;

        Test.startTest();
        queriedUser = RI_UserHelper.getUserByEmailAddress('admin@renegadeinsurance.com');
        Test.stopTest();

        System.assertNotEquals(null, queriedUser, 'Queried user not found for Username.');
        System.assertEquals('admin@renegadeinsurance.com', queriedUser.Email, 'Email does not match.');
        System.assertEquals('admin@renegadeinsurance.com', queriedUser.Username, 'Username does not match.');
    }

    @IsTest
    private static void testGetUserByEmailAddressFailure() {
        User queriedUser = null;
        Boolean exceptionThrown;

        Test.startTest();
        try {
            queriedUser = RI_UserHelper.getUserByEmailAddress('test@renegadeinsurance.com');
            exceptionThrown = false;
        } catch (Exception ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(false, exceptionThrown, 'User was found for the username.');
        System.assertEquals(null, queriedUser, 'Queried user was found.');
    }

    @IsTest
    private static void testGetUserByMobilePhoneSuccess() {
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
        User queriedUser = null;

        Test.startTest();
        queriedUser = RI_UserHelper.getUserByMobilePhone('3035555555');
        Test.stopTest();

        System.assertNotEquals(null, queriedUser, 'Queried user not found for MobilePhone.');
        System.assertEquals('admin@renegadeinsurance.com', queriedUser.Email, 'Email does not match.');
        System.assertEquals('3035555555', queriedUser.MobilePhone, 'MobilePhone does not match.');
    }

    @IsTest
    private static void testGetUserByMobilePhoneFailure() {
        User queriedUser = null;
        Boolean exceptionThrown;

        Test.startTest();
        try {
            queriedUser = RI_UserHelper.getUserByMobilePhone('1235555555');
            exceptionThrown = false;
        } catch (Exception ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(false, exceptionThrown, 'Exception was thrown.');
        System.assertEquals(null, queriedUser, 'Queried user was found.');
    }
}