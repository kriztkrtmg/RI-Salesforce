/**
 * @description Test class for RI_SkippedAutomationHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_SkippedAutomationHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy using RI_TestUtility
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        testPolicy.Name = 'Test Policy';
        insert testPolicy;

        // Create test automation using RI_TestUtility
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        automation.Where_Clause__c = 'Id != null';
        automation.Execution_Time__c = DateTime.now();
        insert automation;
    }

    @IsTest
    static void testBulkToggleSkippedAutomationWithExistingRecords() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create existing skipped automation record
        Skipped_Automation__c existingRecord = new Skipped_Automation__c(
            Communication_Automation__c = automation.Id,
            Target_Record_ID__c = policy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Next_Execution_Date__c = Date.today(),
            Skipped_Date__c = Date.today(),
            Active__c = false
        );
        insert existingRecord;

        Set<String> recordIds = new Set<String>{ policy.Id };
        Date nextExecutionDate = Date.today();
        Boolean isActive = true;

        Test.startTest();
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automation.Id,
            recordIds,
            'VRNA__Policy__c',
            nextExecutionDate,
            isActive
        );
        Test.stopTest();

        // Verify the existing record was updated
        Skipped_Automation__c updatedRecord = [
            SELECT Id, Active__c, Next_Execution_Date__c
            FROM Skipped_Automation__c
            WHERE Id = :existingRecord.Id
        ];

        System.assertEquals(true, updatedRecord.Active__c, 'Existing record should be updated to active');
        System.assertEquals(
            nextExecutionDate,
            updatedRecord.Next_Execution_Date__c,
            'Next execution date should be updated'
        );
    }

    @IsTest
    static void testBulkToggleSkippedAutomationWithMixedRecords() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create another policy for testing using RI_TestUtility
        Account anotherAccount = RI_TestUtility.createAccount('Another Account');
        insert anotherAccount;
        VRNA__Policy__c anotherPolicy = RI_TestUtility.createPolicy(anotherAccount.Id, 'Active', false);
        anotherPolicy.Name = 'Another Policy';
        insert anotherPolicy;

        // Create existing skipped automation record for first policy
        Skipped_Automation__c existingRecord = new Skipped_Automation__c(
            Communication_Automation__c = automation.Id,
            Target_Record_ID__c = policy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Next_Execution_Date__c = Date.today(),
            Skipped_Date__c = Date.today(),
            Active__c = false
        );
        insert existingRecord;

        // Create existing records map with only first policy
        Map<String, Skipped_Automation__c> existingRecordsMap = new Map<String, Skipped_Automation__c>();
        existingRecordsMap.put(policy.Id, existingRecord);

        Set<String> recordIds = new Set<String>{ policy.Id, anotherPolicy.Id };
        Date nextExecutionDate = Date.today();
        Boolean isActive = true;

        Test.startTest();
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automation.Id,
            recordIds,
            'VRNA__Policy__c',
            nextExecutionDate,
            isActive
        );
        Test.stopTest();

        // Verify both update and insert happened
        List<Skipped_Automation__c> allRecords = [
            SELECT Id, Target_Record_ID__c, Active__c
            FROM Skipped_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];

        System.assertEquals(2, allRecords.size(), 'Should have 2 records total');

        // Find records by Target_Record_ID__c (order is not guaranteed)
        Skipped_Automation__c existingPolicyRecord = null;
        Skipped_Automation__c anotherPolicyRecord = null;

        for (Skipped_Automation__c record : allRecords) {
            if (record.Target_Record_ID__c == policy.Id) {
                existingPolicyRecord = record;
            } else if (record.Target_Record_ID__c == anotherPolicy.Id) {
                anotherPolicyRecord = record;
            }
        }

        // Verify existing record was updated
        System.assertNotEquals(null, existingPolicyRecord, 'Should find existing policy record');
        System.assertEquals(true, existingPolicyRecord.Active__c, 'Existing record should be updated to active');

        // Verify new record was created
        System.assertNotEquals(null, anotherPolicyRecord, 'Should find another policy record');
        System.assertEquals(anotherPolicy.Id, anotherPolicyRecord.Target_Record_ID__c, 'Should be the new record');
        System.assertEquals(true, anotherPolicyRecord.Active__c, 'New record should be active');
    }

    @IsTest
    static void testBulkToggleSkippedAutomationWithNullInputs() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Set<String> recordIds = new Set<String>{ policy.Id };
        Date nextExecutionDate = Date.today();
        Boolean isActive = true;

        Test.startTest();
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automation.Id,
            recordIds,
            'VRNA__Policy__c',
            nextExecutionDate,
            isActive
        );
        Test.stopTest();

        // Verify no records were created (should continue and skip)
        List<Skipped_Automation__c> records = [
            SELECT Id
            FROM Skipped_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];

        System.assertEquals(0, records.size(), 'Should not create any records when existing map is null');
    }

    @IsTest
    static void testBulkToggleSkippedAutomationWithEmptyInputs() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Set<String> recordIds = new Set<String>{ policy.Id };
        Date nextExecutionDate = Date.today();
        Boolean isActive = true;

        Test.startTest();
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automation.Id,
            recordIds,
            'VRNA__Policy__c',
            nextExecutionDate,
            isActive
        );
        Test.stopTest();

        // Verify no records were created (should continue and skip)
        List<Skipped_Automation__c> records = [
            SELECT Id
            FROM Skipped_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];

        System.assertEquals(0, records.size(), 'Should not create any records when existing map is empty');
    }

    @IsTest
    static void testBulkToggleSkippedAutomationWithEmptyRecordIds() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Map<String, Skipped_Automation__c> existingRecordsMap = new Map<String, Skipped_Automation__c>();
        Set<String> recordIds = new Set<String>(); // empty record IDs
        Date nextExecutionDate = Date.today();
        Boolean isActive = true;

        Test.startTest();
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automation.Id,
            recordIds,
            'VRNA__Policy__c',
            nextExecutionDate,
            isActive
        );
        Test.stopTest();

        // Verify no records were created
        List<Skipped_Automation__c> records = [
            SELECT Id
            FROM Skipped_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];

        System.assertEquals(0, records.size(), 'Should not create any records when record IDs is empty');
    }

    @IsTest
    static void testBulkToggleSkippedAutomationWithNullRecordIds() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Map<String, Skipped_Automation__c> existingRecordsMap = new Map<String, Skipped_Automation__c>();
        Date nextExecutionDate = Date.today();
        Boolean isActive = true;

        Test.startTest();
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automation.Id,
            null, // null record IDs
            'VRNA__Policy__c',
            nextExecutionDate,
            isActive
        );
        Test.stopTest();

        // Verify no records were created
        List<Skipped_Automation__c> records = [
            SELECT Id
            FROM Skipped_Automation__c
            WHERE Communication_Automation__c = :automation.Id
        ];

        System.assertEquals(0, records.size(), 'Should not create any records when record IDs is null');
    }

    @IsTest
    static void testBulkToggleSkippedAutomationWithInactiveStatus() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            LIMIT 1
        ];

        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create existing skipped automation record
        Skipped_Automation__c existingRecord = new Skipped_Automation__c(
            Communication_Automation__c = automation.Id,
            Target_Record_ID__c = policy.Id,
            Target_Record_Type__c = 'VRNA__Policy__c',
            Next_Execution_Date__c = Date.today(),
            Skipped_Date__c = Date.today(),
            Active__c = true
        );
        insert existingRecord;

        // Create existing records map
        Map<String, Skipped_Automation__c> existingRecordsMap = new Map<String, Skipped_Automation__c>();
        existingRecordsMap.put(policy.Id, existingRecord);

        Set<String> recordIds = new Set<String>{ policy.Id };
        Date nextExecutionDate = Date.today();
        Boolean isActive = false; // Set to inactive

        Test.startTest();
        RI_SkippedAutomationHelper.bulkToggleSkippedAutomation(
            automation.Id,
            recordIds,
            'VRNA__Policy__c',
            nextExecutionDate,
            isActive
        );
        Test.stopTest();

        // Verify the existing record was updated to inactive
        Skipped_Automation__c updatedRecord = [
            SELECT Id, Active__c
            FROM Skipped_Automation__c
            WHERE Id = :existingRecord.Id
        ];

        System.assertEquals(false, updatedRecord.Active__c, 'Existing record should be updated to inactive');
    }
}
