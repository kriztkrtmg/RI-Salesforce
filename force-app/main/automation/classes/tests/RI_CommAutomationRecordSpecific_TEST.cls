/**
 * @description Comprehensive test class for RI_CommAutomationRecordSpecificHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationRecordSpecific_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        insert testPolicy;

        // Create test automation using RI_TestUtility
        Communication_Automation__c testAutomation = RI_TestUtility.createCommunicationAutomation(
            'Test Automation',
            'VRNA__Policy__c'
        );
        testAutomation.Where_Clause__c = 'VRNA__Status__c = \'New\'';
        testAutomation.Is_Reschedule__c = false;
        insert testAutomation;

        // Create email automation using RI_TestUtility
        Email_Automation__c emailAuto = RI_TestUtility.createEmailAutomation(testAutomation.Id, null);
        emailAuto.Contact_Field__c = 'Email';
        insert emailAuto;

        // Note: SMS and Task automation records require additional setup
        // For now, we'll test with just email automation
    }

    @IsTest
    static void testCreateRecordSpecificAutomationImmediate() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            null,
            true,
            'Test immediate execution'
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify the new automation was created
        Communication_Automation__c newAutomation = [
            SELECT Id, Name, Is_Reschedule__c, Reschedule_Reason__c, Is_Active__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertEquals(true, newAutomation.Is_Reschedule__c, 'Should be marked as rescheduled');
        System.assertEquals(
            'Test immediate execution',
            newAutomation.Reschedule_Reason__c,
            'Should have reschedule reason'
        );
        // Immediate record-specific executions are deactivated after the batch completes
        System.assertEquals(false, newAutomation.Is_Active__c, 'Should be deactivated after immediate execution');
    }

    @IsTest
    static void testCreateRecordSpecificAutomationScheduled() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        DateTime futureDateTime = DateTime.now().addDays(2);
        String executionDateTime = futureDateTime.format('yyyy-MM-dd HH:mm:ss');

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            executionDateTime,
            false,
            'Test scheduled execution'
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify the new automation was created
        Communication_Automation__c newAutomation = [
            SELECT
                Id,
                Name,
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Is_Active__c,
                Schedule_Frequency__c,
                Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertEquals(true, newAutomation.Is_Reschedule__c, 'Should be marked as rescheduled');
        System.assertEquals(
            'Test scheduled execution',
            newAutomation.Reschedule_Reason__c,
            'Should have reschedule reason'
        );
        System.assertEquals(true, newAutomation.Is_Active__c, 'Should be active for scheduled execution');
        System.assertEquals('Once', newAutomation.Schedule_Frequency__c, 'Should be set to once');
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithInvalidAutomationId() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        try {
            RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
                'invalid-id',
                policy.Id,
                null,
                true,
                'Test invalid automation ID'
            );
            System.assert(false, 'Should throw exception for invalid automation ID');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should throw an exception with a message');
        }

        Test.stopTest();
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithInvalidRecordId() {
        Communication_Automation__c automation = [
            SELECT Id, Job_Id__c, Type__c, OwnerId, Owner.Name, Owner.Profile.Name
            FROM Communication_Automation__c
            LIMIT 1
        ];

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            'invalid-id',
            null,
            true,
            'Test invalid record ID'
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID even with invalid record ID');

        // Verify the new automation was created with the invalid record ID in where clause
        Communication_Automation__c newAutomation = [
            SELECT Id, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertEquals(
            'Id = \'invalid-id\'',
            newAutomation.Where_Clause__c,
            'Should create where clause with invalid record ID'
        );
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithInvalidDateTime() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        try {
            RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
                automation.Id,
                policy.Id,
                'invalid-datetime',
                false,
                'Test invalid datetime'
            );
            System.assert(false, 'Should throw exception for invalid datetime');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Should throw an exception with a message');
        }

        Test.stopTest();
    }

    @IsTest
    static void testCreateRecordSpecificAutomationAlreadyRescheduled() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Update automation to be already rescheduled
        automation.Is_Reschedule__c = true;
        update automation;

        Test.startTest();

        try {
            RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
                automation.Id,
                policy.Id,
                null,
                true,
                'Test already rescheduled'
            );
            System.assert(true, 'Should reschedule automation');
        } catch (AuraHandledException e) {
            System.assert(false, 'Should not throw an exception');
        }

        Test.stopTest();
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithISOFormatDateTime() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String isoDateTime = '2025-01-15T10:30:00.000Z';

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            isoDateTime,
            false,
            'Test ISO datetime format'
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify the new automation was created
        Communication_Automation__c newAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertNotEquals(null, newAutomation.Execution_Time__c, 'Should parse ISO datetime format');
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithRelatedRecords() {
        Communication_Automation__c automation = [
            SELECT
                Id,
                Job_Id__c,
                (SELECT Id FROM Email_Automations__r),
                (SELECT Id FROM SMS_Automations__r),
                (SELECT Id FROM Task_Automations__r)
            FROM Communication_Automation__c
            LIMIT 1
        ];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            null,
            true,
            'Test with related records'
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify related records were cloned
        List<Email_Automation__c> emailAutomations = [
            SELECT Id
            FROM Email_Automation__c
            WHERE Communication_Automation__c = :newAutomationId
        ];
        List<SMS_Automation__c> smsAutomations = [
            SELECT Id
            FROM SMS_Automation__c
            WHERE Communication_Automation__c = :newAutomationId
        ];
        List<Task_Automation__c> taskAutomations = [
            SELECT Id
            FROM Task_Automation__c
            WHERE Communication_Automation__c = :newAutomationId
        ];

        System.assertEquals(
            automation.Email_Automations__r.size(),
            emailAutomations.size(),
            'Should clone email automations'
        );
        System.assertEquals(
            automation.SMS_Automations__r.size(),
            smsAutomations.size(),
            'Should clone SMS automations'
        );
        System.assertEquals(
            automation.Task_Automations__r.size(),
            taskAutomations.size(),
            'Should clone task automations'
        );
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithNullRescheduleReason() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            null,
            true,
            null
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify the new automation was created
        Communication_Automation__c newAutomation = [
            SELECT Id, Reschedule_Reason__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertEquals(null, newAutomation.Reschedule_Reason__c, 'Should handle null reschedule reason');
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithEmptyRescheduleReason() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            null,
            true,
            ''
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify the new automation was created
        Communication_Automation__c newAutomation = [
            SELECT Id, Reschedule_Reason__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertEquals(null, newAutomation.Reschedule_Reason__c, 'Should handle empty reschedule reason');
    }

    @IsTest
    static void testHandleSkippedAutomation() {
        Communication_Automation__c automation = [SELECT Id, Target_Object__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();

        RI_CommAutomationRecordSpecificHelper.handleSkippedAutomation(automation, policy.Id);

        Test.stopTest();

        // Verify skipped automation was created
        List<Skipped_Automation__c> skippedAutomations = [
            SELECT Id
            FROM Skipped_Automation__c
            WHERE Communication_Automation__c = :automation.Id AND Target_Record_ID__c = :policy.Id
        ];
        System.assertEquals(1, skippedAutomations.size(), 'Should create skipped automation record');
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithPastDateTime() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        DateTime pastDateTime = DateTime.now().addDays(-1);
        String executionDateTime = pastDateTime.format('yyyy-MM-dd HH:mm:ss');

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            executionDateTime,
            false,
            'Test past datetime'
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify the new automation was created
        Communication_Automation__c newAutomation = [
            SELECT Id, Execution_Time__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertEquals(pastDateTime, newAutomation.Execution_Time__c, 'Should accept past datetime');
    }

    @IsTest
    static void testCreateRecordSpecificAutomationWithComplexWhereClause() {
        Communication_Automation__c automation = [SELECT Id, Job_Id__c FROM Communication_Automation__c LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Update automation to have complex where clause
        automation.Where_Clause__c = 'VRNA__Status__c = \'New\' AND CreatedDate = TODAY';
        update automation;

        Test.startTest();

        String newAutomationId = RI_CommAutomationRecordSpecificHelper.createRecordSpecificAutomation(
            automation.Id,
            policy.Id,
            null,
            true,
            'Test complex where clause'
        );

        Test.stopTest();

        System.assertNotEquals(null, newAutomationId, 'Should return new automation ID');

        // Verify the new automation was created with record-specific where clause
        Communication_Automation__c newAutomation = [
            SELECT Id, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Id = :newAutomationId
        ];
        System.assertEquals(
            'Id = \'' + policy.Id + '\'',
            newAutomation.Where_Clause__c,
            'Should create record-specific where clause'
        );
    }
}
