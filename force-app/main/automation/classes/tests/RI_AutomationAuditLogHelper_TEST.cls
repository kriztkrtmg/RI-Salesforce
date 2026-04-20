/**
 * @description Test class for RI_AutomationAuditLogController / RI_AutomationAuditLogHelper.
 *              The audit-log endpoints are gated to System Administrators, so all test bodies
 *              run under a sysadmin created via RI_TestUtility.createAdminUser. Field-history
 *              rows are platform-generated after commit and are not available inside Apex tests,
 *              so coverage focuses on the synthesized "Created" and "Step Added" branches,
 *              filtering, and the admin gate. The dynamic history-query branches are exercised
 *              against empty child sets.
 */
@IsTest
private class RI_AutomationAuditLogHelper_TEST {
    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            SMS_Template__c smsTemplate = RI_TestUtility.createSMSTemplate('Audit SMS Template', 'Hello');
            insert smsTemplate;

            Communication_Automation__c auto1 = RI_TestUtility.createCommunicationAutomation(
                'Audit Auto 1',
                'Account'
            );
            auto1.Lifecycle_Stage__c = 'Sales';
            Communication_Automation__c auto2 = RI_TestUtility.createCommunicationAutomation(
                'Audit Auto 2 (no children)',
                'Account'
            );
            auto2.Lifecycle_Stage__c = 'Sales';
            insert new List<Communication_Automation__c>{ auto1, auto2 };

            List<SObject> children = new List<SObject>();
            children.add(RI_TestUtility.createEmailAutomation(auto1.Id, null));
            children.add(RI_TestUtility.createSMSAutomation(auto1.Id, smsTemplate.Id));
            children.add(RI_TestUtility.createTaskAutomation(auto1.Id));
            insert children;
        }
    }

    private static User getAdminUser() {
        return [
            SELECT Id
            FROM User
            WHERE Username = 'unitTestUser@renegadeinsurance.com'
            LIMIT 1
        ];
    }

    private static Id auto1Id() {
        return [SELECT Id FROM Communication_Automation__c WHERE Name = 'Audit Auto 1' LIMIT 1].Id;
    }

    private static Id auto2Id() {
        return [SELECT Id FROM Communication_Automation__c WHERE Name = 'Audit Auto 2 (no children)' LIMIT 1].Id;
    }

    @IsTest
    static void loadAuditLogReturnsCreatedEntries() {
        User admin = getAdminUser();
        Id automationId = auto1Id();

        System.runAs(admin) {
            Test.startTest();
            RI_AutomationAuditLogHelper.AuditLogResult result = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                null,
                null
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Result should not be null');
            // 1 parent Created + 3 Step Added (email/sms/task) = 4
            System.assertEquals(4, result.entries.size(), 'Should surface parent Created + 3 Step Added entries');
            System.assertEquals(false, result.truncated, 'Result should not be truncated for a small set');

            Integer createdCount = 0;
            Integer stepAddedCount = 0;
            for (RI_AutomationAuditLogHelper.AuditLogEntry entry : result.entries) {
                if (entry.actionType == 'Created') {
                    createdCount++;
                    System.assertEquals('Communication Automation', entry.recordType);
                } else if (entry.actionType == 'Step Added') {
                    stepAddedCount++;
                }
                System.assertNotEquals(null, entry.occurredAt, 'Every entry should carry a timestamp');
            }

            System.assertEquals(1, createdCount, 'Exactly one parent Created entry expected');
            System.assertEquals(3, stepAddedCount, 'One Step Added entry per child record expected');
        }
    }

    @IsTest
    static void loadAuditLogSortsNewestFirst() {
        User admin = getAdminUser();
        Id automationId = auto1Id();

        System.runAs(admin) {
            RI_AutomationAuditLogHelper.AuditLogResult result = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                null,
                null
            );

            for (Integer i = 1; i < result.entries.size(); i++) {
                Datetime prev = result.entries[i - 1].occurredAt;
                Datetime curr = result.entries[i].occurredAt;
                System.assert(prev >= curr, 'Entries must be sorted newest-first');
            }
        }
    }

    @IsTest
    static void loadAuditLogUserFilterExcludesNonMatches() {
        User admin = getAdminUser();
        Id automationId = auto1Id();

        System.runAs(admin) {
            RI_AutomationAuditLogHelper.AuditLogResult allResult = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                null,
                null
            );
            System.assert(allResult.entries.size() > 0, 'Precondition: audit log should have entries');

            // Filter by the admin's id (creator of all test data) — should keep every entry
            RI_AutomationAuditLogHelper.AuditLogResult mineResult = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                admin.Id,
                null
            );
            System.assertEquals(
                allResult.entries.size(),
                mineResult.entries.size(),
                'Filtering by creator id should keep every entry'
            );

            // Filter by a different active user — should drop all entries
            User otherUser = [
                SELECT Id FROM User WHERE Id != :admin.Id AND IsActive = true LIMIT 1
            ];
            RI_AutomationAuditLogHelper.AuditLogResult noneResult = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                otherUser.Id,
                null
            );
            System.assertEquals(0, noneResult.entries.size(), 'Filtering by a different user should drop all entries');
        }
    }

    @IsTest
    static void loadAuditLogDateRangeFilters() {
        User admin = getAdminUser();
        Id automationId = auto1Id();

        System.runAs(admin) {
            Datetime startFuture = Datetime.now().addDays(2);
            Datetime endFuture = Datetime.now().addDays(3);
            RI_AutomationAuditLogHelper.AuditLogResult future = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                startFuture,
                endFuture,
                null,
                null
            );
            System.assertEquals(0, future.entries.size(), 'Future date range should exclude existing entries');

            Datetime startPast = Datetime.now().addDays(-1);
            Datetime endSoon = Datetime.now().addDays(1);
            RI_AutomationAuditLogHelper.AuditLogResult covered = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                startPast,
                endSoon,
                null,
                null
            );
            System.assert(covered.entries.size() > 0, 'Covering date range should keep existing entries');
        }
    }

    @IsTest
    static void loadAuditLogBlankOrUnknownInputs() {
        User admin = getAdminUser();

        System.runAs(admin) {
            RI_AutomationAuditLogHelper.AuditLogResult blank = RI_AutomationAuditLogController.getAuditLog(
                '',
                null,
                null,
                null,
                null
            );
            System.assertEquals(0, blank.entries.size(), 'Blank automation id returns empty result');

            Id unknownId = '001000000000000AAA';
            RI_AutomationAuditLogHelper.AuditLogResult unknown = RI_AutomationAuditLogController.getAuditLog(
                unknownId,
                null,
                null,
                null,
                null
            );
            System.assertEquals(0, unknown.entries.size(), 'Unknown automation id returns empty result');

            Id automationId = auto1Id();
            RI_AutomationAuditLogHelper.AuditLogResult garbage = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                'not-an-id',
                null
            );
            System.assert(garbage.entries.size() > 0, 'Garbage user filter should be treated as no filter');
        }
    }

    @IsTest
    static void loadAuditLogAutomationWithoutChildren() {
        User admin = getAdminUser();
        Id automationId = auto2Id();

        System.runAs(admin) {
            RI_AutomationAuditLogHelper.AuditLogResult result = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                null,
                null
            );

            System.assertEquals(1, result.entries.size(), 'Only the parent Created entry expected');
            System.assertEquals('Created', result.entries[0].actionType);
            System.assertEquals('Communication Automation', result.entries[0].recordType);
        }
    }

    @IsTest
    static void loadAuditLogRespectsMaxRecords() {
        User admin = getAdminUser();
        Id automationId = auto1Id();

        System.runAs(admin) {
            RI_AutomationAuditLogHelper.AuditLogResult result = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                null,
                2
            );

            System.assertEquals(2, result.entries.size(), 'Should trim to maxRecords');
            System.assertEquals(true, result.truncated, 'Should flag truncated when over limit');
        }
    }

    @IsTest
    static void loadUsersReturnsCreators() {
        User admin = getAdminUser();
        Id automationId = auto1Id();

        System.runAs(admin) {
            Test.startTest();
            List<RI_AutomationAuditLogHelper.UserOption> options = RI_AutomationAuditLogController.getAuditLogUsers(
                automationId
            );
            Test.stopTest();

            System.assert(options.size() >= 1, 'At least the admin creator should appear');

            Boolean foundAdmin = false;
            for (RI_AutomationAuditLogHelper.UserOption opt : options) {
                if (opt.id == admin.Id) {
                    foundAdmin = true;
                    System.assertNotEquals(null, opt.name, 'User name should be populated');
                }
            }
            System.assert(foundAdmin, 'Admin (creator) should be represented in the user list');
        }
    }

    @IsTest
    static void loadUsersBlankId() {
        User admin = getAdminUser();
        System.runAs(admin) {
            List<RI_AutomationAuditLogHelper.UserOption> options = RI_AutomationAuditLogController.getAuditLogUsers('');
            System.assertEquals(0, options.size(), 'Blank automation id returns empty list');
        }
    }

    @IsTest
    static void nonAdminCallersReceiveEmptyResults() {
        Id automationId = auto1Id();

        // Build a non-admin user (Standard User profile) and verify the gate returns empty results.
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User nonAdmin = new User(
            Username = 'audit_nonadmin_' + String.valueOf(System.currentTimeMillis()) + '@renegadeinsurance.com.test',
            Email = 'audit_nonadmin@renegadeinsurance.com',
            LastName = 'NonAdmin',
            Alias = 'nadm',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = standardProfile.Id
        );
        insert nonAdmin;

        System.runAs(nonAdmin) {
            RI_AutomationAuditLogHelper.AuditLogResult result = RI_AutomationAuditLogController.getAuditLog(
                automationId,
                null,
                null,
                null,
                null
            );
            System.assertEquals(
                0,
                result.entries.size(),
                'Non-admin caller must receive an empty audit-log result'
            );

            List<RI_AutomationAuditLogHelper.UserOption> users = RI_AutomationAuditLogController.getAuditLogUsers(
                automationId
            );
            System.assertEquals(0, users.size(), 'Non-admin caller must receive an empty user list');
        }
    }
}
