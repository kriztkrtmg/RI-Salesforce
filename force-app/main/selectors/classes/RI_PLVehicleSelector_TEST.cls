/**
 * @description Test class for RI_PLVehicleSelector.
 *              Covers getVehiclesForPolicy with positive, negative, extra-fields, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_PLVehicleSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('PLVehicle Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        policy.VRNA__Policy_Type__c = 'Personal Auto';
        insert policy;

        List<VRNA__PL_Vehicle__c> vehicles = new List<VRNA__PL_Vehicle__c>();
        for (Integer i = 0; i < 3; i++) {
            VRNA__PL_Vehicle__c v = RI_TestUtility.createPLVehicleSchedule(policy.Id, null);
            vehicles.add(v);
        }
        insert vehicles;
    }

    @isTest
    static void testGetVehiclesForPolicyPositive() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        List<VRNA__PL_Vehicle__c> result = RI_PLVehicleSelector.getVehiclesForPolicy(null, policy.Id);
        Test.stopTest();

        System.assertEquals(3, result.size(), 'Expected 3 PL vehicles for policy');
    }

    @isTest
    static void testGetVehiclesForPolicyWithExtraFields() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        List<String> extraFields = new List<String>{ 'VRNA__Vehicle_ModelYear__c' };

        Test.startTest();
        List<VRNA__PL_Vehicle__c> result = RI_PLVehicleSelector.getVehiclesForPolicy(extraFields, policy.Id);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Expected PL vehicles with extra fields');
        System.assertEquals('2000', result[0].VRNA__Vehicle_ModelYear__c, 'Model year should be 2000');
    }

    @isTest
    static void testGetVehiclesForPolicyNoResults() {
        Account emptyAccount = RI_TestUtility.createAccount('Empty PL Policy Account');
        insert emptyAccount;
        VRNA__Policy__c emptyPolicy = RI_TestUtility.createPolicy(emptyAccount.Id, null, false);
        insert emptyPolicy;

        Test.startTest();
        List<VRNA__PL_Vehicle__c> result = RI_PLVehicleSelector.getVehiclesForPolicy(null, emptyPolicy.Id);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 PL vehicles for policy with no vehicles');
    }

    @isTest
    static void testGetVehiclesForPolicyWithMockedData() {
        VRNA__PL_Vehicle__c mockVehicle = new VRNA__PL_Vehicle__c(VRNA__Vehicle_VINIdentifier__c = 'MOCKEDVIN1234567');
        RI_PLVehicleSelector.mockedData = new List<VRNA__PL_Vehicle__c>{ mockVehicle };

        Test.startTest();
        List<VRNA__PL_Vehicle__c> result = RI_PLVehicleSelector.getVehiclesForPolicy(
            null,
            RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked vehicle');
        System.assertEquals('MOCKEDVIN1234567', result[0].VRNA__Vehicle_VINIdentifier__c, 'VIN mismatch');
    }

    @isTest
    static void testGetVehiclesForPolicyBulk() {
        Account account = RI_TestUtility.createAccount('Bulk PLVehicle Account');
        insert account;
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        List<VRNA__PL_Vehicle__c> vehicles = new List<VRNA__PL_Vehicle__c>();
        for (Integer i = 0; i < 200; i++) {
            vehicles.add(RI_TestUtility.createPLVehicleSchedule(policy.Id, null));
        }
        insert vehicles;

        Test.startTest();
        List<VRNA__PL_Vehicle__c> result = RI_PLVehicleSelector.getVehiclesForPolicy(null, policy.Id);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 PL vehicles for bulk policy');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
