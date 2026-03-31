/**
 * @description Test class for RI_UserSelector.
 *              Covers getUserById, getUserByEmailAddress, getUserByMobilePhone,
 *              getUserByUsername, getUsersByIds, and getUsersByAgencies
 *              with positive, negative, and mocked-data scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_UserSelector_TEST {
    private static User testUser = RI_TestUtility.createAdminUser();

    // ── getUserById ───────────────────────────────────────────────────────────

    @isTest
    static void testGetUserByIdPositive() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUserById(testUser.Id);
            Test.stopTest();

            System.assertEquals(1, result.size(), 'Expected 1 user by Id');
            System.assertEquals(testUser.Id, result[0].Id, 'User Id mismatch');
        }
    }

    @isTest
    static void testGetUserByIdNotFound() {
        System.runAs(testUser) {
            RI_UserSelector.mockedData = new List<User>();

            Test.startTest();
            List<User> result = RI_UserSelector.getUserById(RI_TestUtility.getFakeId(User.SObjectType));
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Expected 0 users for fake Id');
        }
    }

    // ── getUserByEmailAddress ─────────────────────────────────────────────────

    @isTest
    static void testGetUserByEmailAddressPositive() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUserByEmailAddress(testUser.Email);
            Test.stopTest();

            System.assertEquals(1, result.size(), 'Expected 1 user by email');
            System.assertEquals(testUser.Email, result[0].Email, 'Email mismatch');
        }
    }

    @isTest
    static void testGetUserByEmailAddressNotFound() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUserByEmailAddress('notfound@nonexistent.com');
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Expected 0 users for unknown email');
        }
    }

    // ── getUserByMobilePhone ──────────────────────────────────────────────────

    @isTest
    static void testGetUserByMobilePhonePositive() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUserByMobilePhone('3035555555');
            Test.stopTest();

            System.assertEquals(1, result.size(), 'Expected 1 user by mobile phone');
        }
    }

    @isTest
    static void testGetUserByMobilePhoneNotFound() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUserByMobilePhone('0000000000');
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Expected 0 users for unknown mobile phone');
        }
    }

    // ── getUserByUsername ─────────────────────────────────────────────────────

    @isTest
    static void testGetUserByUsernamePositive() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUserByUsername(testUser.Username);
            Test.stopTest();

            System.assertEquals(1, result.size(), 'Expected 1 user by username');
            System.assertEquals(testUser.Username, result[0].Username, 'Username mismatch');
        }
    }

    @isTest
    static void testGetUserByUsernameNotFound() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUserByUsername('unknownuser@notexist.com');
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Expected 0 users for unknown username');
        }
    }

    // ── getUsersByIds ─────────────────────────────────────────────────────────

    @isTest
    static void testGetUsersByIdsPositive() {
        System.runAs(testUser) {
            Test.startTest();
            List<User> result = RI_UserSelector.getUsersByIds(new List<Id>{ testUser.Id });
            Test.stopTest();

            System.assertEquals(1, result.size(), 'Expected 1 user by Ids list');
            System.assertEquals(testUser.Id, result[0].Id, 'User Id mismatch');
        }
    }

    // ── getUsersByAgencies ────────────────────────────────────────────────────

    @isTest
    static void testGetUsersByAgenciesWithMockedData() {
        User mockUser = new User(Email = 'agency@test.com', LastName = 'AgencyUser');
        RI_UserSelector.mockedData = new List<User>{ mockUser };

        Test.startTest();
        List<User> result = RI_UserSelector.getUsersByAgencies(
            new List<Id>{ RI_TestUtility.getFakeId(Account.SObjectType) }
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked user for agency');
        System.assertEquals('AgencyUser', result[0].LastName, 'Last name mismatch');
    }

    @isTest
    static void testSetFieldList() {
        List<String> customFields = new List<String>{ 'Id', 'Email' };

        Test.startTest();
        RI_UserSelector.setFieldList(customFields);
        Test.stopTest();

        System.assert(true, 'setFieldList should not throw');
    }
}
