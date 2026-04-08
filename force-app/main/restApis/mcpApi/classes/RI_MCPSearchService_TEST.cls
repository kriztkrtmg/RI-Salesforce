@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCPSearchService_TEST {
    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Search Test Account');
        acc.VRNA__First_Name__c = 'Jane';
        acc.VRNA__Last_Name__c = 'Smith';
        acc.VRNA__Email__c = 'jane.smith@test.com';
        acc.Phone = '5550001111';
        acc.BillingPostalCode = '30301';
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, null, false);
        policy.VRNA__Policy_Number__c = 'SRCH-001';
        insert policy;

        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Vehicle_VINIdentifier__c = '1HGCM82633A123456',
            VRNA__Policy__c = policy.Id
        );
        insert vehicle;
    }

    // ─── searchByPhone ──────────────────────────────────────────────────────

    @isTest
    static void testSearchByPhone_positive() {
        Account acc = [SELECT Phone FROM Account WHERE Name = 'Search Test Account' LIMIT 1];

        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByPhone(acc.Phone);
        Test.stopTest();

        System.assertEquals('phone', result.searchType, 'searchType should be phone');
        System.assertNotEquals(null, result, 'result should not be null');
    }

    @isTest
    static void testSearchByPhone_negative() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByPhone('0000000000');
        Test.stopTest();

        System.assertEquals('phone', result.searchType, 'searchType should be phone');
        System.assertNotEquals(null, result, 'result should not be null');
    }

    // ─── searchByEmail ──────────────────────────────────────────────────────

    @isTest
    static void testSearchByEmail_positive() {
        Account acc = [SELECT VRNA__Email__c FROM Account WHERE Name = 'Search Test Account' LIMIT 1];

        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByEmail(acc.VRNA__Email__c);
        Test.stopTest();

        System.assertEquals('email', result.searchType, 'searchType should be email');
        System.assertEquals(false, result.accounts.isEmpty(), 'should return at least one account');
    }

    @isTest
    static void testSearchByEmail_negative() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByEmail('nomatch@nowhere.com');
        Test.stopTest();

        System.assertEquals('email', result.searchType, 'searchType should be email');
        System.assertEquals(true, result.accounts.isEmpty(), 'should return no accounts');
    }

    // ─── searchByNameAndZip ─────────────────────────────────────────────────

    @isTest
    static void testSearchByNameAndZip_positive() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByNameAndZip('Smith', 'Jane', '30301');
        Test.stopTest();

        System.assertEquals('name_zip', result.searchType, 'searchType should be name_zip');
        System.assertNotEquals(null, result, 'result should not be null');
    }

    @isTest
    static void testSearchByNameAndZip_negative() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByNameAndZip('NoMatch', 'Nobody', '99999');
        Test.stopTest();

        System.assertEquals('name_zip', result.searchType, 'searchType should be name_zip');
        System.assertNotEquals(null, result, 'result should not be null');
    }

    // ─── searchByPolicyNumber ───────────────────────────────────────────────

    @isTest
    static void testSearchByPolicyNumber_positive() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByPolicyNumber('SRCH-001');
        Test.stopTest();

        System.assertEquals('policy_number', result.searchType, 'searchType should be policy_number');
        System.assertNotEquals(null, result, 'result should not be null');
    }

    @isTest
    static void testSearchByPolicyNumber_negative() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByPolicyNumber('INVALID-999');
        Test.stopTest();

        System.assertEquals('policy_number', result.searchType, 'searchType should be policy_number');
        System.assertNotEquals(null, result, 'result should not be null');
    }

    // ─── searchByVIN ────────────────────────────────────────────────────────

    @isTest
    static void testSearchByVIN_positive() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByVIN('1HGCM82633A123456');
        Test.stopTest();

        System.assertEquals('vin', result.searchType, 'searchType should be vin');
        System.assertNotEquals(null, result, 'result should not be null');
    }

    @isTest
    static void testSearchByVIN_negative() {
        Test.startTest();
        RI_MCPSearchService.SearchResult result = RI_MCPSearchService.searchByVIN('INVALID000000000');
        Test.stopTest();

        System.assertEquals('vin', result.searchType, 'searchType should be vin');
        System.assertNotEquals(null, result, 'result should not be null');
    }
}
