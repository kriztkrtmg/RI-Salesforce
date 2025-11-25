/**
 * @description Test class for RI_CommAutomationLogController.
 */
@IsTest
private class RI_CommAutomationLogController_TEST {
    @TestSetup
    static void setupTestData() {
        // Base account used as related record on logs
        Account testAccount = RI_TestUtility.createAccount('History Test Account');
        insert testAccount;

        // Three automations: one with multiple job runs, one with logs but no job id, one with no logs
        Communication_Automation__c autoWithJobs = RI_TestUtility.createCommunicationAutomation(
            'Auto With Jobs',
            'Account'
        );
        Communication_Automation__c autoWithNoJobIds = RI_TestUtility.createCommunicationAutomation(
            'Auto With No JobIds',
            'Account'
        );
        Communication_Automation__c autoWithNoLogs = RI_TestUtility.createCommunicationAutomation(
            'Auto With No Logs',
            'Account'
        );

        insert new List<Communication_Automation__c>{ autoWithJobs, autoWithNoJobIds, autoWithNoLogs };

        // Refresh to ensure we have real Ids
        autoWithJobs = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Auto With Jobs'
            LIMIT 1
        ];
        autoWithNoJobIds = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Auto With No JobIds'
            LIMIT 1
        ];
        autoWithNoLogs = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Auto With No Logs'
            LIMIT 1
        ];

        // Logs for autoWithJobs:
        // - 3 logs with Job_Id__c = 'JOB1'
        // - 2 logs with Job_Id__c = 'JOB2'
        // - 1 log with no Job_Id__c
        List<RI_Log__c> logsToInsert = new List<RI_Log__c>();

        for (Integer i = 0; i < 3; i++) {
            logsToInsert.add(
                new RI_Log__c(
                    Communication_Automation__c = autoWithJobs.Id,
                    Job_Id__c = 'JOB1',
                    Action__c = 'Email Sent',
                    Status__c = 'Success',
                    Description__c = 'JOB1 email success ' + i,
                    Account__c = testAccount.Id,
                    Record_ID__c = testAccount.Id,
                    SObject_Type__c = 'Account'
                )
            );
        }

        for (Integer i = 0; i < 2; i++) {
            logsToInsert.add(
                new RI_Log__c(
                    Communication_Automation__c = autoWithJobs.Id,
                    Job_Id__c = 'JOB2',
                    Action__c = 'Task Created',
                    Status__c = 'Failed',
                    Description__c = 'JOB2 task failed ' + i,
                    Account__c = testAccount.Id,
                    Record_ID__c = testAccount.Id,
                    SObject_Type__c = 'Account'
                )
            );
        }

        logsToInsert.add(
            new RI_Log__c(
                Communication_Automation__c = autoWithJobs.Id,
                // No Job_Id__c
                Action__c = 'SMS Sent',
                Status__c = 'Success',
                Description__c = 'Legacy log without job id',
                Account__c = testAccount.Id,
                Record_ID__c = testAccount.Id,
                SObject_Type__c = 'Account'
            )
        );

        // Logs for autoWithNoJobIds: 2 logs, both without Job_Id__c
        for (Integer i = 0; i < 2; i++) {
            logsToInsert.add(
                new RI_Log__c(
                    Communication_Automation__c = autoWithNoJobIds.Id,
                    Action__c = 'Email Sent',
                    Status__c = 'Success',
                    Description__c = 'No-job-id log ' + i,
                    Account__c = testAccount.Id,
                    Record_ID__c = testAccount.Id,
                    SObject_Type__c = 'Account'
                )
            );
        }

        insert logsToInsert;
    }

    @IsTest
    static void testGetAutomationLogsReturnsWrappedLogs() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Auto With Jobs'
            LIMIT 1
        ];

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.AutomationLogEntry> result = RI_CommAutomationLogController.getAutomationLogs(
            automation.Id,
            200
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(6, result.size(), 'Should return all logs for the automation');

        // Verify that wrapper fields are populated as expected
        RI_CommAutomationWrapperHelper.AutomationLogEntry first = result[0];
        System.assertNotEquals(null, first.id, 'Wrapper should include the log Id');
        System.assertEquals('Account', first.relatedRecordType, 'Related record type should be Account');
        System.assertEquals(true, String.isNotBlank(first.relatedRecordUrl), 'Related record URL should be populated');
    }

    @IsTest
    static void testGetAutomationLogsWithBlankIdReturnsEmpty() {
        Test.startTest();
        List<RI_CommAutomationWrapperHelper.AutomationLogEntry> result = RI_CommAutomationLogController.getAutomationLogs(
            '',
            50
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Blank automation id should return an empty list');
    }

    @IsTest
    static void testGetAutomationRunCountsCalculatesEffectiveRuns() {
        List<Communication_Automation__c> automations = [
            SELECT Id, Name
            FROM Communication_Automation__c
            WHERE Name IN ('Auto With Jobs', 'Auto With No JobIds', 'Auto With No Logs')
        ];

        Id autoWithJobsId;
        Id autoWithNoJobIdsId;
        Id autoWithNoLogsId;

        for (Communication_Automation__c autoRec : automations) {
            if (autoRec.Name == 'Auto With Jobs') {
                autoWithJobsId = autoRec.Id;
            } else if (autoRec.Name == 'Auto With No JobIds') {
                autoWithNoJobIdsId = autoRec.Id;
            } else if (autoRec.Name == 'Auto With No Logs') {
                autoWithNoLogsId = autoRec.Id;
            }
        }

        Test.startTest();
        Map<Id, Integer> runCounts = RI_CommAutomationLogController.getAutomationRunCounts(
            new List<Id>{ autoWithJobsId, autoWithNoJobIdsId, autoWithNoLogsId }
        );
        Test.stopTest();

        System.assertEquals(3, runCounts.size(), 'All requested automations should be present in the result');
        System.assertEquals(2, runCounts.get(autoWithJobsId), 'Auto With Jobs should have two distinct job runs');
        System.assertEquals(
            1,
            runCounts.get(autoWithNoJobIdsId),
            'Auto With No JobIds should count legacy logs as one effective run'
        );
        System.assertEquals(0, runCounts.get(autoWithNoLogsId), 'Auto With No Logs should have zero runs');
    }

    @IsTest
    static void testGetAutomationRunCountsWithNullOrEmptyInput() {
        Test.startTest();
        Map<Id, Integer> nullResult = RI_CommAutomationLogController.getAutomationRunCounts(null);
        Map<Id, Integer> emptyResult = RI_CommAutomationLogController.getAutomationRunCounts(new List<Id>());
        Test.stopTest();

        System.assertEquals(0, nullResult.size(), 'Null input should return an empty map');
        System.assertEquals(0, emptyResult.size(), 'Empty input list should return an empty map');
    }
}
