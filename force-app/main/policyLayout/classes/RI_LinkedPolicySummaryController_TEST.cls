/**
 * @description       : Test class for RI_LinkedPolicySummaryController
 * @author            : Arijeet
 * @last modified on  : 06-21-2025
 **/
@isTest
private class RI_LinkedPolicySummaryController_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Account for Policy Summary';

    @testSetup
    static void setup() {
        List<User> testUsers = new List<User>();

        // Create test user with RNG Producer profile
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;
        User user = RI_TestUtility.createUser('Test', 'UserA', profileId);
        user.Username = 'test.user.a@yopmail.com';
        user.Email = 'test.user.a@yopmail.com';
        user.Id = null;
        testUsers.add(user);

        // Create test user without permissions
        User userNoPerms = RI_TestUtility.createUser('Test', 'UserB', profileId);
        userNoPerms.Username = 'test.user.b@yopmail.com';
        userNoPerms.Email = 'test.user.b@yopmail.com';
        userNoPerms.Id = null;
        testUsers.add(userNoPerms);

        // Insert both users in a single DML operation
        insert testUsers;

        System.runAs(user) {
            // Create test Account
            Account acc = RI_TestUtility.createAccount('Test Account for Policy Summary');
            insert acc;

            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Personal Auto', 'MonoLine', false));
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Dwelling Fire', 'MonoLine', false));
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Homeowners', 'MonoLine', false));
            policies.add(RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Flood', 'MonoLine', false));

            insert policies;
        }
    }

    private static Account getTestAccount() {
        return [SELECT Id FROM Account WHERE Name = :TEST_ACCOUNT_NAME LIMIT 1];
    }

    private static User getTestUser() {
        return [SELECT Id FROM User WHERE Username = 'test.user.a@yopmail.com' LIMIT 1];
    }

    private static User getTestUserNoPerms() {
        return [SELECT Id FROM User WHERE Username = 'test.user.b@yopmail.com' LIMIT 1];
    }

    @isTest
    static void testGetPoliciesOnAccountReturnsPolicies() {
        Account acc = getTestAccount();
        System.runAs(getTestUser()) {
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                acc.Id
            );
            Test.stopTest();

            System.assertEquals(4, result.size(), 'Should return all policies for the account');
            Set<String> types = new Set<String>();
            for (RI_LinkedPolicySummaryController.PolicyDisplay pd : result) {
                types.add(pd.policyType);
                System.assertNotEquals(null, pd.id, 'Policy id should not be null');
                System.assertNotEquals(null, pd.name, 'Policy name should not be null');
                System.assertNotEquals(null, pd.status, 'Policy status should not be null');
                System.assertNotEquals(null, pd.effectiveDate, 'Effective date should not be null');
                System.assertNotEquals(null, pd.expirationDate, 'Expiration date should not be null');
                System.assert(pd.link != null && pd.link.contains((String) pd.id), 'Link should contain policy id');
                System.assertNotEquals(null, pd.quoteCount, 'quoteCount should not be null');
                System.assertNotEquals(null, pd.documentRequestCount, 'documentRequestCount should not be null');
                System.assertNotEquals(null, pd.claimCount, 'claimCount should not be null');
                System.assertNotEquals(null, pd.changeRequestCount, 'changeRequestCount should not be null');
                System.assertNotEquals(null, pd.openTasksCount, 'openTasksCount should not be null');
            }
            System.assertEquals(4, result.size(), 'Should return all policies for the account');
            System.assert(types.contains('Personal Auto'), 'Should include MonoLine - Personal Auto');
            System.assert(types.contains('Dwelling Fire'), 'Should include MonoLine - Dwelling Fire');
            System.assert(types.contains('Homeowners'), 'Should include MonoLine - Homeowners');
            System.assert(types.contains('Flood'), 'Should include MonoLine - Flood');
        }
    }

    @isTest
    static void testGetPoliciesOnAccountNullAccountId() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                null
            );
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for null accountId');
        }
    }

    @isTest
    static void testGetPoliciesOnNoAccessToAccount() {
        User userNoPerms = getTestUserNoPerms();
        Account acc = getTestAccount();
        System.runAs(userNoPerms) {
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                acc.Id
            );
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for user with no access or no data');
        }
    }

    @isTest
    static void testGetPoliciesOnAccountInvalidAccountIdReturnsEmpty() {
        // Simulate invalid accountId (e.g., deleted or fake account)
        User testUser = getTestUser();
        System.runAs(testUser) {
            String fakeId = RI_TestUtility.getFakeId(Account.SObjectType);
            Test.startTest();
            List<RI_LinkedPolicySummaryController.PolicyDisplay> result = RI_LinkedPolicySummaryController.getPoliciesOnAccount(
                fakeId
            );
            Test.stopTest();
            System.assertEquals(0, result.size(), 'Should return empty list for invalid accountId');
        }
    }
}
