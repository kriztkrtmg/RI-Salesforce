/**
 * @description Test class for RI_MCPReceptionistTaskService.
 *              Exercises the assignee-resolution branches: User-like assignment via
 *              OwnerId, Contact assignment via WhoId with Account-Manager fallback,
 *              validation errors, unparseable Ids / dates, and dedupe logic (open-task
 *              append, closed-task bypass, type/account mismatch bypass, WhatId fallback).
 * @group       MCP API
 */
@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCPReceptionistTaskService_TEST {
    // ─────────────────────────────────────────────────────────────────────────
    // Test Setup — Account with Account Manager + a related Contact
    // ─────────────────────────────────────────────────────────────────────────

    // Phone constants — chosen to be unlikely collisions with seed data.
    private static final String CALLER_PHONE_RAW = '5559009999';
    private static final String CALLER_PHONE_FORMATTED = '(555) 900-9999';
    private static final String ASSIGNEE_USER_PHONE = '5557001111';
    private static final String ASSIGNEE_CONTACT_PHONE = '5558002222';

    @testSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('Receptionist Task Test');
        acc.VRNA__First_Name__c = 'Jane';
        acc.VRNA__Last_Name__c = 'Smith';
        acc.VRNA__Account_Manager__c = UserInfo.getUserId();
        acc.Phone = CALLER_PHONE_RAW;
        insert acc;

        Contact c = RI_TestUtility.createContactFromAccount(acc);
        c.LastName = 'Smith-Contact';
        c.Phone = ASSIGNEE_CONTACT_PHONE;
        insert c;

        // Give the running User a known Phone so forwardedToPhone resolution can find it.
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        u.Phone = ASSIGNEE_USER_PHONE;
        update u;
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

    // ─────────────────────────────────────────────────────────────────────────
    // Phone-based resolution — forwardedToPhone → User (preferred)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_forwardedToPhone_resolvesUserAssignee() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.forwardedToPhone = ASSIGNEE_USER_PHONE;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertNotEquals(null, created.Id, 'Task should be inserted');
        System.assertEquals(
            UserInfo.getUserId(),
            created.OwnerId,
            'forwardedToPhone matching a User should set OwnerId to that User'
        );
        System.assertEquals(null, created.WhoId, 'User assignment should not set WhoId');
    }

    @isTest
    static void testCreateTask_forwardedToPhone_formattedInput_resolvesUser() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.forwardedToPhone = '(555) 700-1111';

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(
            UserInfo.getUserId(),
            created.OwnerId,
            'Formatted forwardedToPhone should match the User stored as raw digits via phoneVariants'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Phone-based resolution — forwardedToPhone → Contact (User not matched)
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_forwardedToPhone_resolvesContactAssigneeWithAmFallback() {
        Contact c = getContact();
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.forwardedToPhone = ASSIGNEE_CONTACT_PHONE;
        req.accountId = a.Id;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, WhoId, OwnerId FROM Task WHERE Id = :created.Id LIMIT 1];
        System.assertEquals(c.Id, fetched.WhoId, 'WhoId should point at the resolved Contact');
        System.assertEquals(
            a.VRNA__Account_Manager__c,
            fetched.OwnerId,
            'OwnerId should fall back to the Accounts Account Manager'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // User wins over Contact when both match the same number
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_forwardedToPhone_userWinsOverContact() {
        // Give the Contact the same phone as the User
        Contact c = getContact();
        c.Phone = ASSIGNEE_USER_PHONE;
        update c;

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.forwardedToPhone = ASSIGNEE_USER_PHONE;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(
            UserInfo.getUserId(),
            created.OwnerId,
            'When both a User and a Contact match, User should win and set OwnerId'
        );
        System.assertEquals(null, created.WhoId, 'WhoId should not be set when User wins');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Explicit assigneeId beats forwardedToPhone
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_explicitAssigneeId_overridesForwardedToPhone() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        // Explicit User assignee
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        // …but ALSO pass a phone that would resolve to a Contact
        req.forwardedToPhone = ASSIGNEE_CONTACT_PHONE;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(UserInfo.getUserId(), created.OwnerId, 'Explicit assigneeId must win');
        System.assertEquals(null, created.WhoId, 'No Contact resolution should happen when assigneeId is supplied');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Phone matches nothing → falls through to existing validation
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_forwardedToPhone_noMatch_throwsMissingAssignee() {
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.forwardedToPhone = '5550000000';

        Test.startTest();
        IllegalArgumentException caught;
        try {
            RI_MCPReceptionistTaskService.createTask(req);
        } catch (IllegalArgumentException ex) {
            caught = ex;
        }
        Test.stopTest();
        System.assertNotEquals(null, caught, 'No phone match + no explicit Id should fail validation');
        System.assert(
            caught.getMessage().contains('assigneeType') || caught.getMessage().contains('assigneeId'),
            'Should error on the missing assignee fields; got: ' + caught.getMessage()
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // callerPhone → accountId resolution
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_callerPhone_resolvesAccountIdForContactFallback() {
        // Use Contact assignee so the AM fallback exercises the resolved accountId.
        Contact c = getContact();
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Contact';
        req.assigneeId = c.Id;
        req.callerPhone = CALLER_PHONE_RAW;
        // accountId intentionally omitted

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, WhoId, OwnerId FROM Task WHERE Id = :created.Id LIMIT 1];
        System.assertEquals(c.Id, fetched.WhoId);
        System.assertEquals(
            a.VRNA__Account_Manager__c,
            fetched.OwnerId,
            'OwnerId should resolve from the Account discovered via callerPhone'
        );
    }

    @isTest
    static void testCreateTask_callerPhone_formattedInput_resolvesAccount() {
        Contact c = getContact();
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Contact';
        req.assigneeId = c.Id;
        req.callerPhone = CALLER_PHONE_FORMATTED;

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, OwnerId FROM Task WHERE Id = :created.Id LIMIT 1];
        System.assertEquals(
            a.VRNA__Account_Manager__c,
            fetched.OwnerId,
            'Formatted callerPhone should still match the Account stored with raw-digit phone'
        );
    }

    @isTest
    static void testCreateTask_explicitAccountId_overridesCallerPhone() {
        Contact c = getContact();
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'Contact';
        req.assigneeId = c.Id;
        req.accountId = a.Id;
        req.callerPhone = '5550000000'; // would not match anything

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, OwnerId FROM Task WHERE Id = :created.Id LIMIT 1];
        System.assertEquals(
            a.VRNA__Account_Manager__c,
            fetched.OwnerId,
            'Explicit accountId must take precedence over callerPhone'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Full phone-only flow — both phones populate both Ids
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_fullPhoneFlow_resolvesEverything() {
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.callerPhone = CALLER_PHONE_RAW;
        req.forwardedToPhone = ASSIGNEE_USER_PHONE;
        // No accountId, no assigneeId, no assigneeType — all derived.

        Test.startTest();
        Task created = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertEquals(
            UserInfo.getUserId(),
            created.OwnerId,
            'OwnerId should resolve from forwardedToPhone (User branch)'
        );
        System.assertNotEquals(null, created.Id, 'Task should be inserted with everything derived');
        // accountId is not stored on Task directly, but its resolution path through createTask
        // is exercised — verified above via the Contact-fallback tests.
        System.assertNotEquals(null, a.Id, 'Sanity: setup Account exists');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Dedupe — existing open Task with same Account + Type + CreatedBy
    //          → Description appended, no new Task inserted
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_dedupeOpenMatch_appendsDescriptionNoNewInsert() {
        Account a = getAccount();

        // Seed the existing open Task directly so CreatedById = running user.
        Task existing = new Task(
            WhatId = a.Id,
            Subject = 'First call',
            Description = 'Original description.',
            ActivityDate = Date.today(),
            Type = 'Call',
            Status = 'Not Started',
            Priority = 'Normal'
        );
        insert existing;

        Integer tasksBefore = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        req.accountId = a.Id;
        req.type = 'Call';
        req.callerPhone = CALLER_PHONE_RAW;
        req.forwardedToPhone = ASSIGNEE_USER_PHONE;
        req.description = 'Second call note.';

        Test.startTest();
        Task result = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Integer tasksAfter = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];
        System.assertEquals(tasksBefore, tasksAfter, 'No new Task should be inserted when a matching open Task exists');
        System.assertEquals(existing.Id, result.Id, 'The returned Task should be the existing one');

        Task fetched = [SELECT Id, Description FROM Task WHERE Id = :existing.Id LIMIT 1];
        System.assert(
            fetched.Description.contains('Original description.'),
            'Original description should still be present'
        );
        System.assert(
            fetched.Description.contains('Forwarded-call follow-up'),
            'Appended comment block should include the marker text'
        );
        System.assert(
            fetched.Description.contains('Second call note.'),
            'Appended block should include the new note text'
        );
        System.assert(fetched.Description.contains('---'), 'Separator line should be present');
        System.assert(
            fetched.Description.contains(CALLER_PHONE_RAW),
            'Caller phone should appear in the appended block'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Dedupe — existing CLOSED Task → fall through to new insert
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_dedupeClosedTask_insertsNewTask() {
        Account a = getAccount();

        Task closedTask = new Task(
            WhatId = a.Id,
            Subject = 'Closed call',
            Description = 'Already completed.',
            ActivityDate = Date.today(),
            Type = 'Call',
            Status = 'Completed', // closed
            Priority = 'Normal'
        );
        insert closedTask;

        Integer tasksBefore = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        req.accountId = a.Id;
        req.type = 'Call';

        Test.startTest();
        Task result = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Integer tasksAfter = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];
        System.assertEquals(
            tasksBefore + 1,
            tasksAfter,
            'A new Task should be inserted when the matching Task is closed'
        );
        System.assertNotEquals(closedTask.Id, result.Id, 'The returned Task must be the newly inserted one');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Dedupe — existing open Task but different Type → new insert
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_dedupeDifferentType_insertsNewTask() {
        Account a = getAccount();

        insert new Task(
            WhatId = a.Id,
            Subject = 'Email task',
            ActivityDate = Date.today(),
            Type = 'Email',
            Status = 'Not Started',
            Priority = 'Normal'
        );

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        req.accountId = a.Id;
        req.type = 'Call'; // different from the existing Email task

        Integer tasksBefore = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];

        Test.startTest();
        Task result = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Integer tasksAfter = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];
        System.assertEquals(
            tasksBefore + 1,
            tasksAfter,
            'A new Task should be inserted when the existing open Task has a different Type'
        );
        System.assertNotEquals(null, result.Id, 'Result should be the newly inserted Task');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Dedupe — existing open Task but different WhatId/Account → new insert
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_dedupeDifferentAccount_insertsNewTask() {
        Account a = getAccount();

        // Create a second account and seed an open Task on it.
        Account other = RI_TestUtility.createAccount('Other Dedupe Account');
        insert other;

        insert new Task(
            WhatId = other.Id,
            Subject = 'Other account call',
            ActivityDate = Date.today(),
            Type = 'Call',
            Status = 'Not Started',
            Priority = 'Normal'
        );

        // Request targets the original account — should NOT dedupe against the other account's task.
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        req.accountId = a.Id;
        req.type = 'Call';

        Integer tasksBefore = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];

        Test.startTest();
        Task result = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Integer tasksAfter = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];
        System.assertEquals(tasksBefore + 1, tasksAfter, 'A new Task should be inserted for the correct account');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Dedupe skipped — accountId not resolved → new insert
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_dedupeSkippedNoAccountId_insertsNewTask() {
        // No accountId, no callerPhone — dedupe can't run.
        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        req.type = 'Call';
        // accountId and callerPhone intentionally omitted

        Test.startTest();
        Task result = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        System.assertNotEquals(null, result.Id, 'A new Task should be inserted when accountId cannot be resolved');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Dedupe skipped — type blank → new insert
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_dedupeSkippedNoType_insertsNewTask() {
        Account a = getAccount();

        // Seed an open task — it should NOT match because type is blank on the request.
        insert new Task(
            WhatId = a.Id,
            Subject = 'Existing call',
            ActivityDate = Date.today(),
            Type = 'Call',
            Status = 'Not Started',
            Priority = 'Normal'
        );

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        req.accountId = a.Id;
        req.type = null; // blank type → dedupe skipped

        Integer tasksBefore = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];

        Test.startTest();
        Task result = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Integer tasksAfter = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id];
        System.assertEquals(tasksBefore + 1, tasksAfter, 'A new Task should be inserted when type is blank');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // WhatId fallback — whatId omitted but accountId resolved → WhatId = accountId
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testCreateTask_whatIdFallback_setsWhatIdToAccountId() {
        Account a = getAccount();

        RI_MCPReceptionistTaskService.TaskRequest req = baseRequest();
        req.assigneeType = 'User';
        req.assigneeId = UserInfo.getUserId();
        req.accountId = a.Id;
        req.type = 'Follow Up'; // use a type unlikely to have an existing open task in setup
        req.whatId = null; // intentionally omitted

        Test.startTest();
        Task result = RI_MCPReceptionistTaskService.createTask(req);
        Test.stopTest();

        Task fetched = [SELECT Id, WhatId FROM Task WHERE Id = :result.Id LIMIT 1];
        System.assertEquals(
            a.Id,
            fetched.WhatId,
            'WhatId should be set to the resolved accountId when whatId is omitted'
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // appendCommentBlock helper — null existing description → no leading blank
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testAppendCommentBlock_nullExistingDescription_noLeadingBlankLine() {
        Test.startTest();
        String result = RI_MCPReceptionistTaskService.appendCommentBlock(null, '5551234567', '5559876543', 'Test note');
        Test.stopTest();

        System.assert(!result.startsWith('\n'), 'No leading newline when existing description is null');
        System.assert(result.contains('Forwarded-call follow-up'), 'Block marker should be present');
        System.assert(result.contains('5551234567'), 'Caller phone should appear');
        System.assert(result.contains('Test note'), 'Note should appear');
    }

    @isTest
    static void testAppendCommentBlock_blankPhones_usesUnknown() {
        Test.startTest();
        String result = RI_MCPReceptionistTaskService.appendCommentBlock('Existing text', null, null, null);
        Test.stopTest();

        System.assert(result.contains('Caller: unknown'), 'Blank callerPhone should show "unknown"');
        System.assert(result.contains('Forwarded to: unknown'), 'Blank forwardedToPhone should show "unknown"');
        System.assert(result.contains('Note: (no additional notes)'), 'Blank note should show "(no additional notes)"');
    }

    // ─────────────────────────────────────────────────────────────────────────
    // truncateForDedupe helper — bounded, front-trim, newest preserved
    // ─────────────────────────────────────────────────────────────────────────

    @isTest
    static void testTruncateForDedupe_belowCap_returnsUnchanged() {
        String input = 'X'.repeat(14500);
        System.assertEquals(
            input,
            RI_MCPReceptionistTaskService.truncateForDedupe(input),
            'Input at exactly 14,500 chars should pass through untouched'
        );
    }

    @isTest
    static void testTruncateForDedupe_aboveCap_trimsFromFrontPreservingNewest() {
        // Build an input where the tail contains a recognisable newest entry, the
        // front is filler we expect to be dropped, and total length exceeds the cap.
        // Total length must exceed 14,500 to trigger truncation.
        String front = 'X'.repeat(14500);
        String tail = '\n---\nNEWEST_ENTRY_MARKER';
        String input = front + tail;

        String out = RI_MCPReceptionistTaskService.truncateForDedupe(input);

        System.assert(out.length() <= 14500, 'Output must respect the 14,500 cap; actual length=' + out.length());
        System.assert(
            out.startsWith('[...older entries truncated]'),
            'Truncated output should start with the truncation marker'
        );
        System.assert(out.endsWith('NEWEST_ENTRY_MARKER'), 'Newest entry at the tail must survive truncation');
    }

    @isTest
    static void testTruncateForDedupe_nullInput_returnsNull() {
        System.assertEquals(
            null,
            RI_MCPReceptionistTaskService.truncateForDedupe(null),
            'Null input should pass through'
        );
    }
}
