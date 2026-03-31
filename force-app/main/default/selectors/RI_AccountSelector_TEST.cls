/**
 * @description Test class for RI_AccountSelector.
 *              Covers getAccountsByInboundLeadFormIds, getAccountsByAccountIds,
 *              getAccountByEmailAddress, and getAccountByPolicyId with
 *              positive, negative, null/empty, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_AccountSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Account Selector Test');
        account.VRNA__Email__c = 'selector.test@yopmail.com';
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
    }

    // ── getAccountsByAccountIds ────────────────────────────────────────────────

    @isTest
    static void testGetAccountsByAccountIdsPositive() {
        Account account = [SELECT Id FROM Account WHERE Name = 'Account Selector Test' LIMIT 1];

        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ account.Id });
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 account');
        System.assertEquals(account.Id, result[0].Id, 'Account Id mismatch');
    }

    @isTest
    static void testGetAccountsByAccountIdsNotFound() {
        Id fakeId = RI_TestUtility.getFakeId(Account.SObjectType);
        RI_AccountSelector.mockedData = new List<Account>();

        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ fakeId });
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 accounts for fake Id');
    }

    @isTest
    static void testGetAccountsByAccountIdsBulk() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 200; i++) {
            accounts.add(RI_TestUtility.createAccount('Bulk Account ' + i));
        }
        insert accounts;

        List<Id> accountIds = new List<Id>();
        for (Account a : accounts) {
            accountIds.add(a.Id);
        }

        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountsByAccountIds(accountIds);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 accounts for bulk query');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }

    // ── getAccountsByInboundLeadFormIds ────────────────────────────────────────

    @isTest
    static void testGetAccountsByInboundLeadFormIdsWithMock() {
        Account mockAccount = RI_TestUtility.createAccount('Mocked ILF Account');
        RI_AccountSelector.mockedData = new List<Account>{ mockAccount };

        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountsByInboundLeadFormIds(
            new List<Id>{ RI_TestUtility.getFakeId(Account.SObjectType) }
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked account');
        System.assertEquals('Mocked ILF Account', result[0].Name, 'Account name mismatch');
    }

    // ── getAccountByEmailAddress ───────────────────────────────────────────────

    @isTest
    static void testGetAccountByEmailAddressPositive() {
        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountByEmailAddress(
            new List<String>{ 'selector.test@yopmail.com' }
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 account for email');
        System.assertEquals('selector.test@yopmail.com', result[0].VRNA__Email__c, 'Email mismatch');
    }

    @isTest
    static void testGetAccountByEmailAddressNotFound() {
        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountByEmailAddress(new List<String>{ 'notfound@notexist.com' });
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 accounts for unknown email');
    }

    @isTest
    static void testGetAccountByEmailAddressNullInput() {
        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountByEmailAddress(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Expected empty list for null input');
    }

    @isTest
    static void testGetAccountByEmailAddressEmptyList() {
        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountByEmailAddress(new List<String>());
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected empty list for empty email list');
    }

    // ── getAccountByPolicyId ───────────────────────────────────────────────────

    @isTest
    static void testGetAccountByPolicyIdPositive() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountByPolicyId(policy.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Expected 1 account for policy');
        System.assertEquals(policy.VRNA__Account__c, result[0].Id, 'Account Id should match policy account');
    }

    @isTest
    static void testGetAccountByPolicyIdInvalidId() {
        // Pass an Account Id where a Policy Id is expected — no matching policy exists
        Id accountId = [SELECT Id FROM Account WHERE Name = 'Account Selector Test' LIMIT 1].Id;

        Test.startTest();
        List<Account> result = RI_AccountSelector.getAccountByPolicyId(accountId);
        Test.stopTest();

        // The inner SOQL will throw QueryException when no policy found — result is null
        System.assertEquals(null, result, 'Expected null result for invalid policy Id');
    }
}
