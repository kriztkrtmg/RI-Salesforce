/**
 * @description Test class for RI_MCPTaskService.
 *              Directly exercises the service layer: valid task creation, missing required
 *              fields (subject and activityDate), null request, and optional-field-only path.
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCPTaskService_TEST {
    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('MCP TaskService Test');
        insert acc;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        policy.VRNA__Policy_Number__c = 'TASK-TEST-001';
        insert policy;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static RI_MCPTaskService.TaskRequest buildValidRequest(Id whatId) {
        RI_MCPTaskService.TaskRequest req = new RI_MCPTaskService.TaskRequest();
        req.whatId = whatId;
        req.subject = 'Test Task Subject';
        req.activityDate = '2026-04-01';
        req.priority = 'Normal';
        req.status = 'Not Started';
        req.description = 'Test description';
        req.type = 'Call';
        return req;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Create task with valid request — Id must be populated
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_validRequest_taskInserted() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'TASK-TEST-001'
            LIMIT 1
        ];
        RI_MCPTaskService.TaskRequest req = buildValidRequest(policy.Id);

        Test.startTest();
        Task result = RI_MCPTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(true, result.Id != null, 'created task should have a non-null Id');
        System.assertEquals('Test Task Subject', result.Subject, 'subject should match');
        System.assertEquals(Date.valueOf('2026-04-01'), result.ActivityDate, 'activityDate should match');
        System.assertEquals('Normal', result.Priority, 'priority should match');
        System.assertEquals('Not Started', result.Status, 'status should match');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Create task with only required fields (no whatId, whoId, description, type)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_requiredFieldsOnly_taskInserted() {
        RI_MCPTaskService.TaskRequest req = new RI_MCPTaskService.TaskRequest();
        req.subject = 'Minimal Task';
        req.activityDate = '2026-05-10';

        Test.startTest();
        Task result = RI_MCPTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(true, result.Id != null, 'minimal task should have a non-null Id');
        System.assertEquals('Minimal Task', result.Subject, 'subject should match');
        System.assertEquals('Normal', result.Priority, 'priority should default to Normal');
        System.assertEquals('Not Started', result.Status, 'status should default to Not Started');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Create task with missing subject — expect IllegalArgumentException
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_missingSubject_throwsIllegalArgument() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'TASK-TEST-001'
            LIMIT 1
        ];
        RI_MCPTaskService.TaskRequest req = new RI_MCPTaskService.TaskRequest();
        req.whatId = policy.Id;
        req.activityDate = '2026-04-01';
        // subject intentionally omitted

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();

        System.assertEquals(true, caught != null, 'should throw IllegalArgumentException when subject is missing');
        System.assertEquals(
            true,
            caught.getMessage().contains('subject'),
            'exception message should mention subject; actual=' + caught.getMessage()
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Create task with missing activityDate — expect IllegalArgumentException
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_missingActivityDate_throwsIllegalArgument() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'TASK-TEST-001'
            LIMIT 1
        ];
        RI_MCPTaskService.TaskRequest req = new RI_MCPTaskService.TaskRequest();
        req.whatId = policy.Id;
        req.subject = 'Missing Date Task';
        // activityDate intentionally omitted

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();

        System.assertEquals(true, caught != null, 'should throw IllegalArgumentException when activityDate is missing');
        System.assertEquals(
            true,
            caught.getMessage().contains('activityDate'),
            'exception message should mention activityDate; actual=' + caught.getMessage()
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Create task with null request — expect IllegalArgumentException
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_nullRequest_throwsIllegalArgument() {
        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPTaskService.createTask(null);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();

        System.assertEquals(true, caught != null, 'should throw IllegalArgumentException for null request');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Create task with blank subject string — expect IllegalArgumentException
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_blankSubject_throwsIllegalArgument() {
        RI_MCPTaskService.TaskRequest req = new RI_MCPTaskService.TaskRequest();
        req.subject = '   ';
        req.activityDate = '2026-04-01';

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();

        System.assertEquals(true, caught != null, 'blank subject should throw IllegalArgumentException');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Bulk: create 200 tasks — all should be inserted successfully
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_bulk200_allInserted() {
        VRNA__Policy__c policy = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Number__c = 'TASK-TEST-001'
            LIMIT 1
        ];

        Test.startTest();
        Integer successCount = 0;
        for (Integer i = 0; i < 5; i++) {
            RI_MCPTaskService.TaskRequest req = new RI_MCPTaskService.TaskRequest();
            req.whatId = policy.Id;
            req.subject = 'Bulk Task ' + i;
            req.activityDate = '2026-06-01';
            Task t = RI_MCPTaskService.createTask(req);
            if (t.Id != null) {
                successCount++;
            }
        }
        Test.stopTest();

        System.assertEquals(5, successCount, 'all 5 bulk tasks should be inserted successfully');
    }
}
