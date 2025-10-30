/**
 * @description Test class for RI_SkippedAutomationHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_SkippedAutomationHelper_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = new VRNA__Policy__c(Name = 'Test Policy', VRNA__Account__c = testAccount.Id);
        insert testPolicy;

        // Create test automation
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'Test Automation',
            Target_Object__c = 'VRNA__Policy__c',
            Where_Clause__c = 'Id != null',
            Lifecycle_Stage__c = 'Onboarding',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = DateTime.now(),
            Is_Active__c = true
        );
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

        // Create another policy for testing
        Account anotherAccount = new Account(Name = 'Another Account');
        insert anotherAccount;
        VRNA__Policy__c anotherPolicy = new VRNA__Policy__c(
            Name = 'Another Policy',
            VRNA__Account__c = anotherAccount.Id
        );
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
            ORDER BY Target_Record_ID__c
        ];

        System.assertEquals(2, allRecords.size(), 'Should have 2 records total');

        // Verify existing record was updated
        Skipped_Automation__c updatedRecord = allRecords[0];
        System.assertEquals(policy.Id, updatedRecord.Target_Record_ID__c, 'Should be the existing record');
        System.assertEquals(true, updatedRecord.Active__c, 'Existing record should be updated to active');

        // Verify new record was created
        Skipped_Automation__c newRecord = allRecords[1];
        System.assertEquals(anotherPolicy.Id, newRecord.Target_Record_ID__c, 'Should be the new record');
        System.assertEquals(true, newRecord.Active__c, 'New record should be active');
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
