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
}
