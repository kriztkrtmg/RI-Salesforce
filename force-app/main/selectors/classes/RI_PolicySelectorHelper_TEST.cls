/**
 * @description Test class for RI_PolicySelectorHelper.
 *              Covers getPoliciesById, getSchedulesForPolicy, getSchedulesByIds,
 *              getCoveragesForPolicy, getVehiclesForPolicy, getEndorsementsForPolicies
 *              with positive, negative, empty-input, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_PolicySelectorHelper_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('PolicySelectorHelper Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        VRNA__PL_Schedule__c schedule = new VRNA__PL_Schedule__c(VRNA__Policy__c = policy.Id);
        insert schedule;

        VRNA__Policy_PL_Schedule_Item_Junction__c junction = new VRNA__Policy_PL_Schedule_Item_Junction__c(
            VRNA__Policy__c = policy.Id,
            VRNA__PL_Schedule__c = schedule.Id
        );
        insert junction;

        VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Bodily_Injury_Liability_Each_Person__c = 25000
        );
        insert coverage;

        VRNA__PL_Vehicle__c vehicle = new VRNA__PL_Vehicle__c(
            VRNA__Policy__c = policy.Id,
            VRNA__Vehicle_VINIdentifier__c = 'HELPER1234567890'
        );
        insert vehicle;

        VRNA__PL_Vehicle_Junction__c vehicleJunction = new VRNA__PL_Vehicle_Junction__c(
            VRNA__Policy__c = policy.Id,
            VRNA__PL_Vehicle__c = vehicle.Id
        );
        insert vehicleJunction;
    }

    // ── getPoliciesById ───────────────────────────────────────────────────────

    @isTest
    static void testGetPoliciesByIdPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Set<String> fields = new Set<String>{ 'Id', 'Name', 'VRNA__Account__c' };

        Test.startTest();
        List<VRNA__Policy__c> result = RI_PolicySelectorHelper.getPoliciesById((String) policy.Id, fields);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 policy by Id');
        System.assertEquals(policy.Id, result[0].Id, 'Policy Id mismatch');
    }

    @isTest
    static void testGetPoliciesByIdNotFound() {
        RI_PolicySelectorHelper.mockedData = new List<VRNA__Policy__c>();
        Set<String> fields = new Set<String>{ 'Id', 'Name' };

        Test.startTest();
        List<VRNA__Policy__c> result = RI_PolicySelectorHelper.getPoliciesById(
            (String) RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType),
            fields
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 policies for fake Id');
    }

    // ── getSchedulesForPolicy ─────────────────────────────────────────────────

    @isTest
    static void testGetSchedulesForPolicyPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Set<String> fields = new Set<String>{ 'Id', 'Name' };

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PolicySelectorHelper.getSchedulesForPolicy(
            new Set<Id>{ policy.Id },
            fields
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 schedule for policy');
    }

    @isTest
    static void testGetSchedulesForPolicyEmptyPolicies() {
        Set<String> fields = new Set<String>{ 'Id', 'Name' };

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PolicySelectorHelper.getSchedulesForPolicy(new Set<Id>(), fields);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 schedules for empty policy set');
    }

    // ── getSchedulesByIds ─────────────────────────────────────────────────────

    @isTest
    static void testGetSchedulesByIdsPositive() {
        VRNA__PL_Schedule__c schedule = [SELECT Id FROM VRNA__PL_Schedule__c LIMIT 1];
        Set<String> fields = new Set<String>{ 'Id', 'Name' };

        Test.startTest();
        List<VRNA__PL_Schedule__c> result = RI_PolicySelectorHelper.getSchedulesByIds(
            new Set<Id>{ schedule.Id },
            fields
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 schedule by Id');
        System.assertEquals(schedule.Id, result[0].Id, 'Schedule Id mismatch');
    }

    @isTest
    static void testGetSchedulesByIdsEmptyInputs() {
        Test.startTest();
        List<VRNA__PL_Schedule__c> emptyIdResult = RI_PolicySelectorHelper.getSchedulesByIds(
            new Set<Id>(),
            new Set<String>{ 'Id' }
        );
        List<VRNA__PL_Schedule__c> emptyFieldResult = RI_PolicySelectorHelper.getSchedulesByIds(
            new Set<Id>{ RI_TestUtility.getFakeId(VRNA__PL_Schedule__c.SObjectType) },
            new Set<String>()
        );
        Test.stopTest();

        System.assertEquals(0, emptyIdResult.size(), 'Expected 0 results for empty Id set');
        System.assertEquals(0, emptyFieldResult.size(), 'Expected 0 results for empty field set');
    }

    // ── getCoveragesForPolicy ─────────────────────────────────────────────────

    @isTest
    static void testGetCoveragesForPolicyPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Set<String> fields = new Set<String>{ 'Id', 'VRNA__Policy__c', 'VRNA__Bodily_Injury_Liability_Each_Person__c' };

        Test.startTest();
        List<VRNA__PL_Coverage_Options__c> result = RI_PolicySelectorHelper.getCoveragesForPolicy(
            new Set<Id>{ policy.Id },
            fields
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 coverage for policy');
        System.assertEquals(25000, result[0].VRNA__Bodily_Injury_Liability_Each_Person__c, 'Coverage amount mismatch');
    }

    // ── getVehiclesForPolicy ──────────────────────────────────────────────────

    @isTest
    static void testGetVehiclesForPolicyPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        Set<String> fields = new Set<String>{ 'Id', 'VRNA__Vehicle_VINIdentifier__c' };

        Test.startTest();
        List<VRNA__PL_Vehicle__c> result = RI_PolicySelectorHelper.getVehiclesForPolicy(
            new Set<Id>{ policy.Id },
            fields
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 vehicle for policy');
        System.assertEquals('HELPER1234567890', result[0].VRNA__Vehicle_VINIdentifier__c, 'VIN mismatch');
    }

    @isTest
    static void testGetVehiclesForPolicyEmptyPolicies() {
        Set<String> fields = new Set<String>{ 'Id' };

        Test.startTest();
        List<VRNA__PL_Vehicle__c> result = RI_PolicySelectorHelper.getVehiclesForPolicy(new Set<Id>(), fields);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 vehicles for empty policy set');
    }

    // ── getEndorsementsForPolicies ────────────────────────────────────────────

    @isTest
    static void testGetEndorsementsForPoliciesNullInput() {
        Test.startTest();
        List<VRNA__Change_Request_Endorsement__c> result = RI_PolicySelectorHelper.getEndorsementsForPolicies(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 endorsements for null input');
    }

    @isTest
    static void testGetEndorsementsForPoliciesEmptyInput() {
        Test.startTest();
        List<VRNA__Change_Request_Endorsement__c> result = RI_PolicySelectorHelper.getEndorsementsForPolicies(
            new List<VRNA__Policy__c>()
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 endorsements for empty list');
    }

    @isTest
    static void testGetEndorsementsForPoliciesBulk() {
        Account account = RI_TestUtility.createAccount('Bulk Endorsement Account');
        insert account;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        for (Integer i = 0; i < 200; i++) {
            policies.add(RI_TestUtility.createPolicy(account.Id, null, false));
        }
        insert policies;

        Test.startTest();
        List<VRNA__Change_Request_Endorsement__c> result = RI_PolicySelectorHelper.getEndorsementsForPolicies(policies);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
        System.assert(Limits.getDmlStatements() < 150, 'Governor limit: DML statements should stay below 150');
    }
}
