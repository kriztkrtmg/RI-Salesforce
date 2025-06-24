@isTest
public class RI_PLScheduleHandler_TEST {
    // Test setup method to insert shared data for all test methods
    @TestSetup
    static void setupData() {
        // Create a test Account
        Account acc = RI_TestUtility.createAccount('Test Account');
        insert acc;

        // Create four test Policy records associated with the Account
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            RI_TestUtility.createPolicy(acc.Id, null, false), // 0: For testing qualified insert
            RI_TestUtility.createPolicy(acc.Id, null, false), // 1: For testing non-qualified insert
            RI_TestUtility.createPolicy(acc.Id, null, false), // 2: For testing update scenarios
            RI_TestUtility.createPolicy(acc.Id, null, false) // 3: For testing delete scenarios
        };

        // Assign unique policy numbers for easier querying
        for (Integer i = 0; i < policies.size(); i++) {
            policies[i].VRNA__Policy_Number__c = 'Policy_' + i;
        }
        insert policies;

        // Create three initial PL Schedules (Mortgagees)
        List<VRNA__PL_Schedule__c> schedules = new List<VRNA__PL_Schedule__c>{
            RI_TestUtility.createPLMortgagee(policies[0].Id, true, 1, 'QualName'), // Qualified mortgagee
            RI_TestUtility.createPLMortgagee(policies[1].Id, false, 2, 'NonQualName'), // Non-qualified mortgagee
            RI_TestUtility.createPLMortgagee(policies[2].Id, true, 1, 'UpdateMe') // To be updated during test
        };
        insert schedules;
    }

    // Helper method to query and return a policy by its number
    private static VRNA__Policy__c getPolicy(String policyNumber) {
        return [
            SELECT
                Mortgagee_Full_Name__c,
                Mortgagee_Street_Address__c,
                Mortgagee_City__c,
                Mortgagee_State__c,
                Mortgagee_Zip__c
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = :policyNumber
            LIMIT 1
        ];
    }

    // Test that a qualified mortgagee on insert correctly populates the policy fields
    @isTest
    static void testInsertQualified() {
        VRNA__Policy__c policy = getPolicy('Policy_0');
        System.assertEquals(
            'QualName',
            policy.Mortgagee_Full_Name__c,
            'Full name should be set for qualified mortgagee'
        );
        System.assertEquals(
            '123 Main St',
            policy.Mortgagee_Street_Address__c,
            'Street address should be set for qualified mortgagee'
        );
        System.assertEquals('Austin', policy.Mortgagee_City__c, 'City should be set for qualified mortgagee');
        System.assertEquals('TX', policy.Mortgagee_State__c, 'State should be set for qualified mortgagee');
        System.assertEquals('73301', policy.Mortgagee_Zip__c, 'Zip should be set for qualified mortgagee');
    }

    // Test that a non-qualified mortgagee does not populate policy fields
    @isTest
    static void testInsertNonQualified() {
        VRNA__Policy__c policy = getPolicy('Policy_1');
        System.assertEquals(
            null,
            policy.Mortgagee_Full_Name__c,
            'Non-qualified mortgagee should not populate policy fields'
        );
    }

    // Test that deleting a qualified mortgagee clears the corresponding policy fields
    @isTest
    static void testDeleteQualified() {
        VRNA__Policy__c policy = getPolicy('Policy_3');

        // Create and insert a qualified mortgagee to delete
        VRNA__PL_Schedule__c toDelete = RI_TestUtility.createPLMortgagee(policy.Id, true, 1, 'DeleteMe');
        insert toDelete;

        Test.startTest();
        delete toDelete;
        Test.stopTest();

        policy = getPolicy('Policy_3');
        System.assertEquals(
            null,
            policy.Mortgagee_Full_Name__c,
            'Policy fields should be cleared after deleting qualified mortgagee'
        );
    }

    // Test that changing a schedule from qualified (rank 1) to non-qualified (rank != 1) clears policy fields
    @isTest
    static void testUpdateToNonRank1() {
        // Get existing schedule meant to be updated
        VRNA__PL_Schedule__c schedule = [
            SELECT Id, VRNA__Rank__c, VRNA__Policy__c
            FROM VRNA__PL_Schedule__c
            WHERE VRNA__Full_Name__c = 'UpdateMe'
            LIMIT 1
        ];

        // Change rank to non-qualifying value
        schedule.VRNA__Rank__c = 3;

        Test.startTest();
        update schedule;
        Test.stopTest();

        // Requery policy to verify fields were cleared
        VRNA__Policy__c policy = [
            SELECT Mortgagee_Full_Name__c
            FROM VRNA__Policy__c
            WHERE Id = :schedule.VRNA__Policy__c
            LIMIT 1
        ];
        System.assertEquals(
            null,
            policy.Mortgagee_Full_Name__c,
            'Policy fields should be cleared for non-rank 1 mortgagee'
        );
    }

    // Test that a non-qualified schedule converted to qualified updates the policy fields correctly
    @isTest
    static void testConvertNonQualifiedToQualified() {
        // Retrieve existing non-qualified schedule
        VRNA__PL_Schedule__c schedule = [
            SELECT Id, VRNA__Mortgagee__c, VRNA__Rank__c, VRNA__Policy__c
            FROM VRNA__PL_Schedule__c
            WHERE VRNA__Full_Name__c = 'NonQualName'
            LIMIT 1
        ];

        // Change it to qualified
        schedule.VRNA__Mortgagee__c = true;
        schedule.VRNA__Rank__c = 1;

        Test.startTest();
        update schedule;
        Test.stopTest();

        // Check that policy fields were updated correctly
        VRNA__Policy__c policy = [
            SELECT
                Mortgagee_Full_Name__c,
                Mortgagee_Street_Address__c,
                Mortgagee_City__c,
                Mortgagee_State__c,
                Mortgagee_Zip__c
            FROM VRNA__Policy__c
            WHERE Id = :schedule.VRNA__Policy__c
            LIMIT 1
        ];

        System.assertEquals(
            'NonQualName',
            policy.Mortgagee_Full_Name__c,
            'Fields should update when converted to qualified'
        );
        System.assertEquals(
            '123 Main St',
            policy.Mortgagee_Street_Address__c,
            'Street address should be set for qualified mortgagee'
        );
        System.assertEquals('Austin', policy.Mortgagee_City__c, 'City should be set for qualified mortgagee');
        System.assertEquals('TX', policy.Mortgagee_State__c, 'State should be set for qualified mortgagee');
        System.assertEquals('73301', policy.Mortgagee_Zip__c, 'Zip should be set for qualified mortgagee');
    }

    // Test that a qualified mortgagee being changed to non-qualified causes policy fields to be cleared
    @isTest
    static void testConvertQualifiedToNonQualified() {
        // Retrieve existing qualified schedule
        VRNA__PL_Schedule__c schedule = [
            SELECT Id, VRNA__Mortgagee__c, VRNA__Policy__c
            FROM VRNA__PL_Schedule__c
            WHERE VRNA__Full_Name__c = 'QualName'
            LIMIT 1
        ];

        // Change it to non-qualified
        schedule.VRNA__Mortgagee__c = false;

        Test.startTest();
        update schedule;
        Test.stopTest();

        // Verify policy fields are cleared
        VRNA__Policy__c policy = [
            SELECT Mortgagee_Full_Name__c
            FROM VRNA__Policy__c
            WHERE Id = :schedule.VRNA__Policy__c
            LIMIT 1
        ];

        System.assertEquals(
            null,
            policy.Mortgagee_Full_Name__c,
            'Policy fields should be cleared after un-qualifying mortgagee'
        );
    }
}
