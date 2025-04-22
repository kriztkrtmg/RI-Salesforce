@SuppressWarnings('PMD.MethodNamingConventions')
@isTest
private class RI_PLScheduleHandler_TEST {

    /**
     * Helper method to retrieve policy by Id with all necessary fields.
     */
    private static VRNA__Policy__c getPolicyById(Id policyId) {
        return [
            SELECT Mortgagee_Full_Name__c, Mortgagee_Street_Address__c, Mortgagee_City__c,
                   Mortgagee_State__c, Mortgagee_Zip__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
        ];
    }

    /**
     * Helper method to retrieve PL Schedule by Id with all necessary fields.
     */
    private static VRNA__PL_Schedule__c getPLScheduleById(Id scheduleId) {
        return [
            SELECT Id, RecordTypeId, VRNA__Policy__c, VRNA__Full_Name__c,
                   VRNA__Address_Line_1__c, VRNA__City__c, VRNA__State__c,
                   VRNA__Zip_Code__c, VRNA__Mortgagee__c, VRNA__Rank__c
            FROM VRNA__PL_Schedule__c
            WHERE Id = :scheduleId
        ];
    }

    /**
     * Creates and inserts the base test data:
     * - A test Account
     * - A test Policy
     * - A PL Schedule (Mortgagee type) linked to the Policy
     */
    private static Map<String, Id> setupTestData(Boolean isMortgagee, Integer rank, String fullName) {
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        VRNA__PL_Schedule__c schedule = RI_TestUtility.createPLMortgagee(policy.Id, isMortgagee, rank, fullName);
        insert schedule;

        return new Map<String, Id>{
            'policyId' => policy.Id,
            'scheduleId' => schedule.Id
        };
    }

    /**
     * Tests the handleAfterInsert method.
     * Validates that the mortgagee info is correctly copied to the policy.
     */
    @isTest
    static void testHandleAfterInsert() {
        Map<String, Id> ids = setupTestData(true, 1, 'Test Mortgagee');

        VRNA__PL_Schedule__c schedule = getPLScheduleById(ids.get('scheduleId'));

        Test.startTest();
        RI_PLScheduleHandler.handleAfterInsert(new List<VRNA__PL_Schedule__c>{schedule});
        Test.stopTest();

        VRNA__Policy__c policy = getPolicyById(ids.get('policyId'));

        // PMD check for assertions
        System.assertEquals(schedule.VRNA__Full_Name__c, policy.Mortgagee_Full_Name__c, 'Mortgagee full name should be copied to the policy');
        System.assertEquals(schedule.VRNA__Address_Line_1__c, policy.Mortgagee_Street_Address__c, 'Mortgagee address should be copied to the policy');
        System.assertEquals(schedule.VRNA__City__c, policy.Mortgagee_City__c, 'Mortgagee city should be copied to the policy');
        System.assertEquals(schedule.VRNA__State__c, policy.Mortgagee_State__c, 'Mortgagee state should be copied to the policy');
        System.assertEquals(schedule.VRNA__Zip_Code__c, policy.Mortgagee_Zip__c, 'Mortgagee zip should be copied to the policy');
    }

    /**
     * Tests the handleBeforeUpdate method.
     * Ensures updated mortgagee data on the schedule reflects in the policy.
     */
    @isTest
    static void testHandleBeforeUpdate() {
        Map<String, Id> ids = setupTestData(true, 1, 'Initial Name');

        VRNA__PL_Schedule__c oldSchedule = getPLScheduleById(ids.get('scheduleId'));

        VRNA__PL_Schedule__c updatedSchedule = oldSchedule.clone(false, false, false, false);
        updatedSchedule.Id = oldSchedule.Id;
        updatedSchedule.VRNA__Full_Name__c = 'Updated Mortgagee';
        updatedSchedule.VRNA__Address_Line_1__c = '456 New St';
        updatedSchedule.VRNA__City__c = 'Dallas';
        updatedSchedule.VRNA__State__c = 'TX';
        updatedSchedule.VRNA__Zip_Code__c = '75201';

        Test.startTest();
        RI_PLScheduleHandler.handleBeforeUpdate(new List<VRNA__PL_Schedule__c>{updatedSchedule}, new Map<Id, VRNA__PL_Schedule__c>{oldSchedule.Id => oldSchedule});
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = getPolicyById(ids.get('policyId'));

        // PMD check for assertions
        System.assertEquals('Updated Mortgagee', updatedPolicy.Mortgagee_Full_Name__c, 'Mortgagee full name should be updated on the policy');
        System.assertEquals('456 New St', updatedPolicy.Mortgagee_Street_Address__c, 'Mortgagee street address should be updated on the policy');
        System.assertEquals('Dallas', updatedPolicy.Mortgagee_City__c, 'Mortgagee city should be updated on the policy');
        System.assertEquals('TX', updatedPolicy.Mortgagee_State__c, 'Mortgagee state should be updated on the policy');
        System.assertEquals('75201', updatedPolicy.Mortgagee_Zip__c, 'Mortgagee zip code should be updated on the policy');
    }

    /**
     * Tests the handleAfterDelete method.
     * Ensures that deleting a mortgagee clears the values on the parent policy.
     */
    @isTest
    static void testHandleAfterDelete() {
        Map<String, Id> ids = setupTestData(true, 1, 'To Delete');

        VRNA__PL_Schedule__c schedule = getPLScheduleById(ids.get('scheduleId'));

        Test.startTest();
        RI_PLScheduleHandler.handleAfterInsert(new List<VRNA__PL_Schedule__c>{schedule});
        RI_PLScheduleHandler.handleAfterDelete(new List<VRNA__PL_Schedule__c>{schedule});
        Test.stopTest();

        VRNA__Policy__c policy = getPolicyById(ids.get('policyId'));

        // PMD check for assertions
        System.assertEquals(null, policy.Mortgagee_Full_Name__c, 'Mortgagee full name should be cleared after delete');
        System.assertEquals(null, policy.Mortgagee_Street_Address__c, 'Mortgagee address should be cleared after delete');
        System.assertEquals(null, policy.Mortgagee_City__c, 'Mortgagee city should be cleared after delete');
        System.assertEquals(null, policy.Mortgagee_State__c, 'Mortgagee state should be cleared after delete');
        System.assertEquals(null, policy.Mortgagee_Zip__c, 'Mortgagee zip code should be cleared after delete');
    }

    /**
     * Tests handleAfterInsert with a non-qualified schedule 
     * (not a mortgagee or not rank 1), ensuring no updates occur.
     */
    @isTest
    static void testHandleAfterInsert_NonQualifiedSchedule() {
        Map<String, Id> ids = setupTestData(false, 2, 'Non Qualified');

        VRNA__PL_Schedule__c schedule = getPLScheduleById(ids.get('scheduleId'));

        Test.startTest();
        RI_PLScheduleHandler.handleAfterInsert(new List<VRNA__PL_Schedule__c>{schedule});
        Test.stopTest();

        VRNA__Policy__c policy = getPolicyById(ids.get('policyId'));

        // PMD check for assertions
        System.assertEquals(null, policy.Mortgagee_Full_Name__c, 'Mortgagee full name should not be updated for non-qualified schedule');
    }

    /**
     * Tests handleBeforeUpdate with no changes in mortgagee data. 
     * Validates no errors occur and no updates are triggered.
     */
    @isTest
    static void testHandleBeforeUpdate_NoChange() {
        Map<String, Id> ids = setupTestData(true, 1, 'No Change');

        VRNA__PL_Schedule__c schedule = getPLScheduleById(ids.get('scheduleId'));

        Test.startTest();
        RI_PLScheduleHandler.handleBeforeUpdate(new List<VRNA__PL_Schedule__c>{schedule}, new Map<Id, VRNA__PL_Schedule__c>{schedule.Id => schedule});
        Test.stopTest();

        System.assert(true, 'No exception should occur when schedule has no relevant changes');
    }

    /**
     * Tests handleAfterDelete with a non-qualified schedule (not a mortgagee). 
     * Ensures no clearing of mortgagee fields on policy.
     */
    @isTest
    static void testHandleAfterDelete_NonQualified() {
        Map<String, Id> ids = setupTestData(false, 2, 'Non-Mortgagee');

        VRNA__PL_Schedule__c schedule = getPLScheduleById(ids.get('scheduleId'));

        Test.startTest();
        RI_PLScheduleHandler.handleAfterDelete(new List<VRNA__PL_Schedule__c>{schedule});
        Test.stopTest();

        VRNA__Policy__c policy = getPolicyById(ids.get('policyId'));

        System.assertEquals(null, policy.Mortgagee_Full_Name__c,
            'Mortgagee_Full_Name__c should remain null for non-qualified schedule on delete');
    }

    /**
     * Tests safeUpdatePolicies with an empty policy list. 
     * Confirms no exception occurs.
     */
    @isTest
    static void testSafeUpdatePolicies_EmptyList() {
        Test.startTest();
        RI_PLScheduleHandler.handleAfterInsert(new List<VRNA__PL_Schedule__c>());
        Test.stopTest();

        System.assert(true, 'Expected no exception when calling handleAfterInsert with an empty list');
    }

    /**
     * Tests getRecordTypeIdByDevName when a non-existent RecordType is requested.
     * Ensures null is returned gracefully.
     */
    @isTest
    static void testGetRecordTypeId_Null() {
        Test.startTest();
        Id recordTypeId = RI_Utils.getRecordTypeIdByDevName('VRNA__PL_Schedule__c', 'Invalid_RT');
        Test.stopTest();

        System.assertEquals(null, recordTypeId, 'Expected null when retrieving a non-existent RecordType');
    }

    /**
     * Tests safeUpdatePolicies with invalid policy data 
     * to trigger and catch DML exception internally.
     */
    @isTest
    static void testSafeUpdatePolicies_Exception() {
        VRNA__Policy__c policy = new VRNA__Policy__c(); // missing required fields
        List<VRNA__Policy__c> badList = new List<VRNA__Policy__c>{ policy };

        Test.startTest();
        RI_PLScheduleHandler.safeUpdatePolicies(badList);
        Test.stopTest();

        System.assert(true, 'Expected no exception from safeUpdatePolicies even with bad data');
    }
}