/**
 * @description Test class for RI_MCPReceptionistTaskService.
 *              Exercises the assignee-resolution branches: User-like assignment via
 *              OwnerId, Contact assignment via WhoId with Account-Manager fallback,
 *              validation errors, and unparseable Ids / dates.
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCPReceptionistTaskService_TEST {
    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup — Account with Account Manager + a related Contact
    // ─────────────────────────────────────────────────────────────────────────

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Receptionist Task Test');
        acc.VRNA__First_Name__c = 'Jane';
        acc.VRNA__Last_Name__c = 'Smith';
        acc.VRNA__Account_Manager__c = UserInfo.getUserId();
        insert acc;

        Contact c = RI_TestUtility.createContactFromAccount(acc);
        c.LastName = 'Smith-Contact';
        insert c;
    }

    private static Account getAccount() {
        return [SELECT Id, VRNA__Account_Manager__c FROM Account WHERE Name = 'Receptionist Task Test' LIMIT 1];
    }

    private static Contact getContact() {
        return [SELECT Id, AccountId FROM Contact WHERE LastName = 'Smith-Contact' LIMIT 1];
    }

    private static RI_MCPReceptionistTaskService.TaskRequest baseRequest() {
        RI_MCPReceptionistTaskService.TaskRequest req = new RI_MCPReceptionistTaskService.TaskRequest();
        req.subject = 'Missed forwarded call';
        req.description = 'VAPI forwarded call not answered.';
        req.activityDate = '2026-06-01';
        req.type = 'Call';
        return req;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // User-like assigneeType → OwnerId set
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_assignToAccountManager_setsOwnerId() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'AccountManager';
        req.assigneeId = UserInfo.getUserId();
        req.whatId = getAccount().Id;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertNotEquals(null, created.Id, 'Task should be inserted');
        System.assertEquals(UserInfo.getUserId(), created.OwnerId, 'OwnerId should be the User assignee');
        System.assertEquals(null, created.WhoId, 'WhoId should not be set for User-like assignment');
    }

    @isTest
    static void testCreateTask_assignToMember_setsOwnerId() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Member';
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(UserInfo.getUserId(), created.OwnerId, 'Member type should set OwnerId to the User');
    }

    @isTest
    static void testCreateTask_assignToCsr_setsOwnerId() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'CSR';
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(UserInfo.getUserId(), created.OwnerId, 'CSR type should set OwnerId');
    }

    @isTest
    static void testCreateTask_assignToProducer_setsOwnerId() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Producer';
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(UserInfo.getUserId(), created.OwnerId, 'Producer type should set OwnerId');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Contact assigneeType → WhoId set, OwnerId falls back to Account Manager
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_assignToContact_setsWhoIdAndFallsBackToAccountManager() {
        Contact c = getContact();
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Contact';
        req.assigneeId = c.Id;
        req.accountId = a.Id;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, WhoId, OwnerId FROM Task WHERE Id = :created.Id LIMIT 1];
        System.assertEquals(c.Id, fetched.WhoId, 'WhoId should point at the Contact');
        System.assertEquals(
            a.VRNA__Account_Manager__c,
            fetched.OwnerId,
            'OwnerId should fall back to the Accounts Account Manager'
        );
    }

    @isTest
    static void testCreateTask_assignToContact_resolvesAccountFromContactWhenAccountIdOmitted() {
        Contact c = getContact();
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Contact';
        req.assigneeId = c.Id;
        // accountId intentionally omitted — service should resolve via Contact.AccountId

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, WhoId, OwnerId FROM Task WHERE Id = :created.Id LIMIT 1];
        System.assertEquals(c.Id, fetched.WhoId);
        System.assertEquals(
            a.VRNA__Account_Manager__c,
            fetched.OwnerId,
            'OwnerId should still resolve via Contact.AccountId when accountId not supplied'
        );
    }

    @isTest
    static void testCreateTask_assignToContact_noAccountManager_defaultsToRunningUserOwner() {
        // Strip the Account Manager so the fallback path with no AM is exercised.
        Account a = getAccount();
        a.VRNA__Account_Manager__c = null;
        update a;

        Contact c = getContact();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Contact';
        req.assigneeId = c.Id;
        req.accountId = a.Id;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, WhoId, OwnerId FROM Task WHERE Id = :created.Id LIMIT 1];
        System.assertEquals(c.Id, fetched.WhoId);
        System.assertEquals(
            UserInfo.getUserId(),
            fetched.OwnerId,
            'When no Account Manager is set, OwnerId should default to the running user'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Validation errors
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_nullRequest_throws() {
        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(null);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught, 'Null request should throw IllegalArgumentException');
    }

    @isTest
    static void testCreateTask_missingSubject_throws() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.subject = null;
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught);
        System.assert(caught.getMessage().contains('subject'), 'Message should mention subject');
    }

    @isTest
    static void testCreateTask_missingActivityDate_throws() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.activityDate = null;
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught);
        System.assert(caught.getMessage().contains('activityDate'));
    }

    @isTest
    static void testCreateTask_missingAssigneeType_throws() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught);
        System.assert(caught.getMessage().contains('assigneeType'));
    }

    @isTest
    static void testCreateTask_missingAssigneeId_throws() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught);
        System.assert(caught.getMessage().contains('assigneeId'));
    }

    @isTest
    static void testCreateTask_unsupportedAssigneeType_throws() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Robot';
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught);
        System.assert(caught.getMessage().contains('Unsupported assigneeType'));
    }

    @isTest
    static void testCreateTask_invalidAssigneeId_throws() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = 'not-an-id';

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught);
        System.assert(caught.getMessage().contains('assigneeId'));
    }

    @isTest
    static void testCreateTask_invalidActivityDate_throws() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.activityDate = 'tomorrow';
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught);
        System.assert(caught.getMessage().contains('activityDate'));
    }
}
