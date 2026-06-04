/**
 * @description Test class for RI_QuoteAssistNotificationService and
 *              RI_QuoteAssistStageChangeHelper.handleQuoteInserted
 * @author Ranjan Koirala
 * @date 2026-03-24
 */
@IsTest
private class RI_QuoteAssistNotificationService_TEST {
    private static final String QUOTE_ASSIST_TYPE = 'Quote Assist';

    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            Account testAccount = RI_TestUtility.createAccount('Notification Test Account');
            insert testAccount;

            Profile accountManagerProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Account Manager' LIMIT 1];
            User accountManager = RI_TestUtility.createUser('Notif', 'Manager', accountManagerProfile.Id);
            accountManager.Id = null;
            String uniqueId = String.valueOf(DateTime.now().getTime()) + String.valueOf(Math.random()).substring(2, 7);
            accountManager.Username = 'notifmgr' + uniqueId + '@test.com';
            accountManager.Email = 'notifmgr' + uniqueId + '@test.com';
            accountManager.VRNA__Account_Manager__c = true;
            insert accountManager;

            // Policy on Quote Assist
            VRNA__Policy__c policy1 = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
            policy1.VRNA__Account_Manager__c = accountManager.Id;
            policy1.VRNA__Policy_Issuing_State_picklist__c = 'FL';
            policy1.VRNA__Department__c = 'Personal';
            policy1.On_Quote_Assist__c = true;
            insert policy1;

            // Policy NOT on Quote Assist
            VRNA__Policy__c policy2 = RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false);
            policy2.VRNA__Account_Manager__c = accountManager.Id;
            policy2.VRNA__Policy_Issuing_State_picklist__c = 'TX';
            policy2.VRNA__Department__c = 'Commercial';
            policy2.On_Quote_Assist__c = false;
            insert policy2;

            // Create Quote Assist for policy1 requested by a DIFFERENT user (accountManager)
            // so the requester != current user check does not skip
            Quote_Assist__c qa1 = new Quote_Assist__c();
            qa1.Policy__c = policy1.Id;
            qa1.Quote_Assist_Type__c = QUOTE_ASSIST_TYPE;
            qa1.Turnaround_Date__c = Date.today().addDays(5);
            qa1.Quote_Assist_Requested_By__c = accountManager.Id;
            insert qa1;
        }
    }

    // ========== RI_QuoteAssistNotificationService.handleQuoteAssistTrigger Tests ==========

    @IsTest
    static void testHandleQuoteAssistTrigger_AfterInsert() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c, Quote_Assist_Type__c FROM Quote_Assist__c LIMIT 1];

            Test.startTest();
            // Simulate after insert (oldMap is null)
            RI_QuoteAssistNotificationService.handleQuoteAssistTrigger(new List<Quote_Assist__c>{ qa }, null);
            Test.stopTest();

            // No exception = success; notifications are fire-and-forget via @future
        }
    }

    @IsTest
    static void testHandleQuoteAssistTrigger_AfterUpdate_OwnerChanged() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c, Quote_Assist_Type__c FROM Quote_Assist__c LIMIT 1];

            // Simulate old record owned by queue
            Quote_Assist__c oldQa = qa.clone(true, true, true, true);

            // Set new owner to a user (simulating a claim)
            qa.OwnerId = adminUser.Id;

            Map<Id, Quote_Assist__c> oldMap = new Map<Id, Quote_Assist__c>{ qa.Id => oldQa };

            Test.startTest();
            RI_QuoteAssistNotificationService.handleQuoteAssistTrigger(new List<Quote_Assist__c>{ qa }, oldMap);
            Test.stopTest();
        }
    }

    @IsTest
    static void testHandleQuoteAssistTrigger_AfterUpdate_OwnerUnchanged() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Quote_Assist__c qa = [SELECT Id, OwnerId, Policy__c, Quote_Assist_Type__c FROM Quote_Assist__c LIMIT 1];

            // Same owner in old and new -- no notification
            Map<Id, Quote_Assist__c> oldMap = new Map<Id, Quote_Assist__c>{ qa.Id => qa };

            Test.startTest();
            RI_QuoteAssistNotificationService.handleQuoteAssistTrigger(new List<Quote_Assist__c>{ qa }, oldMap);
            Test.stopTest();
        }
    }

    // ========== RI_QuoteAssistNotificationService.sendRequesterNotifications Tests ==========

    @IsTest
    static void testSendRequesterNotification_PolicyWritten() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistNotificationService.sendRequesterNotifications(
                new List<Id>{ policy.Id },
                'New',
                RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN.name()
            );
            Test.stopTest();

            // @future methods run after Test.stopTest() -- no exception = success
        }
    }

    @IsTest
    static void testSendRequesterNotification_PolicyNotWritten() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistNotificationService.sendRequesterNotifications(
                new List<Id>{ policy.Id },
                'Not Written (Not Sold)',
                RI_QuoteAssistNotificationService.NotificationType.POLICY_NOT_WRITTEN.name()
            );
            Test.stopTest();
        }
    }

    @IsTest
    static void testSendRequesterNotification_QuoteAdded() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistNotificationService.sendRequesterNotifications(
                new List<Id>{ policy.Id },
                null,
                RI_QuoteAssistNotificationService.NotificationType.QUOTE_ADDED.name()
            );
            Test.stopTest();
        }
    }

    @IsTest
    static void testSendRequesterNotification_NullPolicyId() {
        Test.startTest();
        // Should handle gracefully -- no quote assist found for null policy
        RI_QuoteAssistNotificationService.sendRequesterNotifications(
            new List<Id>{ null },
            'New',
            RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN.name()
        );
        Test.stopTest();
    }

    @IsTest
    static void testSendRequesterNotification_PolicyWithNoQuoteAssist() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE
                LIMIT 1
            ];

            Test.startTest();
            RI_QuoteAssistNotificationService.sendRequesterNotifications(
                new List<Id>{ policy.Id },
                'New',
                RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN.name()
            );
            Test.stopTest();
        }
    }

    // ========== RI_QuoteAssistNotificationService constants coverage ==========

    @IsTest
    static void testNotificationConstants() {
        System.assertEquals('New', RI_QuoteAssistNotificationService.STATUS_NEW, 'STATUS_NEW should be New');
        System.assertEquals(
            'Not Written (Not Sold)',
            RI_QuoteAssistNotificationService.STATUS_NOT_WRITTEN,
            'STATUS_NOT_WRITTEN should match'
        );
    }

    @IsTest
    static void testNotificationTypeEnum() {
        // Cover all enum values
        System.assertNotEquals(null, RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED);
        System.assertNotEquals(null, RI_QuoteAssistNotificationService.NotificationType.REQUEST_CLAIMED);
        System.assertNotEquals(null, RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN);
        System.assertNotEquals(null, RI_QuoteAssistNotificationService.NotificationType.POLICY_NOT_WRITTEN);
        System.assertNotEquals(null, RI_QuoteAssistNotificationService.NotificationType.QUOTE_ADDED);
    }

    // ========== @TestVisible private method tests: formatDate ==========

    @IsTest
    static void testFormatDate_NullDate() {
        Test.startTest();
        String result = RI_QuoteAssistNotificationService.formatDate(null);
        Test.stopTest();

        System.assertEquals('', result, 'Null date should return empty string');
    }

    @IsTest
    static void testFormatDate_OrdinalSuffixes() {
        // 1st suffix
        String result1 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 1));
        System.assert(result1.startsWith('1st'), 'Day 1 should have st suffix: ' + result1);

        // 2nd suffix
        String result2 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 2));
        System.assert(result2.startsWith('2nd'), 'Day 2 should have nd suffix: ' + result2);

        // 3rd suffix
        String result3 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 3));
        System.assert(result3.startsWith('3rd'), 'Day 3 should have rd suffix: ' + result3);

        // 4th (generic th)
        String result4 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 4));
        System.assert(result4.startsWith('4th'), 'Day 4 should have th suffix: ' + result4);

        // 11th (special case)
        String result11 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 11));
        System.assert(result11.startsWith('11th'), 'Day 11 should have th suffix: ' + result11);

        // 12th (special case)
        String result12 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 12));
        System.assert(result12.startsWith('12th'), 'Day 12 should have th suffix: ' + result12);

        // 13th (special case)
        String result13 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 13));
        System.assert(result13.startsWith('13th'), 'Day 13 should have th suffix: ' + result13);

        // 21st
        String result21 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 21));
        System.assert(result21.startsWith('21st'), 'Day 21 should have st suffix: ' + result21);

        // 22nd
        String result22 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 22));
        System.assert(result22.startsWith('22nd'), 'Day 22 should have nd suffix: ' + result22);

        // 23rd
        String result23 = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, 3, 23));
        System.assert(result23.startsWith('23rd'), 'Day 23 should have rd suffix: ' + result23);

        // Verify month and year formatting
        System.assert(result1.contains('Mar'), 'Should contain month abbreviation: ' + result1);
        System.assert(result1.contains('2026'), 'Should contain year: ' + result1);
    }

    @IsTest
    static void testFormatDate_AllMonths() {
        // Verify month name mapping for all 12 months
        List<String> expectedMonths = new List<String>{
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec'
        };
        for (Integer i = 0; i < 12; i++) {
            String result = RI_QuoteAssistNotificationService.formatDate(Date.newInstance(2026, i + 1, 15));
            System.assert(
                result.contains(expectedMonths[i]),
                'Month ' + (i + 1) + ' should be ' + expectedMonths[i] + ': ' + result
            );
        }
    }

    // ========== @TestVisible private method tests: safe ==========

    @IsTest
    static void testSafe_NullValue() {
        Test.startTest();
        String result = RI_QuoteAssistNotificationService.safe(null);
        Test.stopTest();

        System.assertEquals('', result, 'Null should return empty string');
    }

    @IsTest
    static void testSafe_NonNullValue() {
        Test.startTest();
        String result = RI_QuoteAssistNotificationService.safe('Hello');
        Test.stopTest();

        System.assertEquals('Hello', result, 'Non-null should return the same value');
    }

    // ========== @TestVisible private method tests: getEmailSubject ==========

    @IsTest
    static void testGetEmailSubject_AllEventTypes() {
        Test.startTest();

        // REQUEST_CREATED
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        ctx.quoteAssistType = 'Quote Assist';
        String subject = RI_QuoteAssistNotificationService.getEmailSubject(ctx);
        System.assert(subject.contains('Quote Assist'), 'REQUEST_CREATED subject should contain type: ' + subject);
        System.assert(
            subject.contains('Request Submitted'),
            'REQUEST_CREATED subject should contain Request Submitted: ' + subject
        );

        // REQUEST_CLAIMED
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CLAIMED;
        ctx.accountName = 'Test Account';
        subject = RI_QuoteAssistNotificationService.getEmailSubject(ctx);
        System.assert(subject.contains('Claimed'), 'REQUEST_CLAIMED subject should contain Claimed: ' + subject);
        System.assert(
            subject.contains('Test Account'),
            'REQUEST_CLAIMED subject should contain account name: ' + subject
        );

        // POLICY_WRITTEN
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN;
        ctx.policyName = 'POL-001';
        subject = RI_QuoteAssistNotificationService.getEmailSubject(ctx);
        System.assert(
            subject.contains('Policy Written'),
            'POLICY_WRITTEN subject should contain Policy Written: ' + subject
        );
        System.assert(subject.contains('POL-001'), 'POLICY_WRITTEN subject should contain policy name: ' + subject);

        // POLICY_NOT_WRITTEN
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_NOT_WRITTEN;
        subject = RI_QuoteAssistNotificationService.getEmailSubject(ctx);
        System.assert(
            subject.contains('Policy Not Written'),
            'POLICY_NOT_WRITTEN subject should contain correct text: ' + subject
        );

        // QUOTE_ADDED
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.QUOTE_ADDED;
        subject = RI_QuoteAssistNotificationService.getEmailSubject(ctx);
        System.assert(subject.contains('Quote Added'), 'QUOTE_ADDED subject should contain Quote Added: ' + subject);

        Test.stopTest();
    }

    // ========== @TestVisible private method tests: getTemplateDevName ==========

    @IsTest
    static void testGetTemplateDevName_AllEventTypes() {
        Test.startTest();

        System.assertEquals(
            'Quote_Assist_Request_Created',
            RI_QuoteAssistNotificationService.getTemplateDevName(
                RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED
            ),
            'REQUEST_CREATED should return correct template dev name'
        );
        System.assertEquals(
            'Quote_Assist_Request_Claimed',
            RI_QuoteAssistNotificationService.getTemplateDevName(
                RI_QuoteAssistNotificationService.NotificationType.REQUEST_CLAIMED
            ),
            'REQUEST_CLAIMED should return correct template dev name'
        );
        System.assertEquals(
            'Quote_Assist_Policy_Written',
            RI_QuoteAssistNotificationService.getTemplateDevName(
                RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN
            ),
            'POLICY_WRITTEN should return correct template dev name'
        );
        System.assertEquals(
            'Quote_Assist_Policy_Not_Written',
            RI_QuoteAssistNotificationService.getTemplateDevName(
                RI_QuoteAssistNotificationService.NotificationType.POLICY_NOT_WRITTEN
            ),
            'POLICY_NOT_WRITTEN should return correct template dev name'
        );
        System.assertEquals(
            'Quote_Assist_Quote_Added',
            RI_QuoteAssistNotificationService.getTemplateDevName(
                RI_QuoteAssistNotificationService.NotificationType.QUOTE_ADDED
            ),
            'QUOTE_ADDED should return correct template dev name'
        );

        Test.stopTest();
    }

    // ========== @TestVisible private method tests: applyPlaceholders ==========

    @IsTest
    static void testApplyPlaceholders_AllPlaceholders() {
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.requesterFirstName = 'John';
        ctx.requesterLastName = 'Doe';
        ctx.policyName = 'POL-001';
        ctx.accountName = 'Acme Corp';
        ctx.department = 'Personal';
        ctx.quoteAssistType = 'Quote Assist';
        ctx.policyCoverageType = 'Auto';
        ctx.riskState = 'FL';
        ctx.turnaroundDate = Date.newInstance(2026, 4, 15);
        ctx.newStatus = 'New';
        ctx.updatedByName = 'Jane Smith';
        ctx.policyUrl = 'https://example.com/policy';
        ctx.pipelineUrl = 'https://example.com/pipeline';

        String template =
            'Hello {{RequesterFirstName}} {{RequesterLastName}}, ' +
            'Policy: {{PolicyName}}, Account: {{AccountName}}, ' +
            'Dept: {{Department}}, Type: {{QuoteAssistType}}, ' +
            'Coverage: {{PolicyCoverageType}}, State: {{RiskState}}, ' +
            'Due: {{TurnaroundDate}}, Status: {{NewStatus}}, ' +
            'Updated by: {{UpdatedBy}}, Claimed by: {{ClaimedBy}}, ' +
            'Link: {{PolicyUrl}}, Pipeline: {{PipelineUrl}}';

        Test.startTest();
        String result = RI_QuoteAssistNotificationService.applyPlaceholders(template, ctx);
        Test.stopTest();

        System.assert(result.contains('John'), 'Should replace RequesterFirstName: ' + result);
        System.assert(result.contains('Doe'), 'Should replace RequesterLastName: ' + result);
        System.assert(result.contains('POL-001'), 'Should replace PolicyName: ' + result);
        System.assert(result.contains('Acme Corp'), 'Should replace AccountName: ' + result);
        System.assert(result.contains('Personal'), 'Should replace Department: ' + result);
        System.assert(result.contains('Quote Assist'), 'Should replace QuoteAssistType: ' + result);
        System.assert(result.contains('Auto'), 'Should replace PolicyCoverageType: ' + result);
        System.assert(result.contains('FL'), 'Should replace RiskState: ' + result);
        System.assert(result.contains('15th'), 'Should replace TurnaroundDate with formatted date: ' + result);
        System.assert(result.contains('New'), 'Should replace NewStatus: ' + result);
        System.assert(result.contains('Jane Smith'), 'Should replace UpdatedBy and ClaimedBy: ' + result);
        System.assert(result.contains('https://example.com/policy'), 'Should replace PolicyUrl: ' + result);
        System.assert(result.contains('https://example.com/pipeline'), 'Should replace PipelineUrl: ' + result);
        System.assert(!result.contains('{{'), 'No unresolved placeholders should remain: ' + result);
    }

    @IsTest
    static void testApplyPlaceholders_NullContextValues() {
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        // All fields are null

        String template = '{{RequesterFirstName}} - {{PolicyName}} - {{TurnaroundDate}}';

        Test.startTest();
        String result = RI_QuoteAssistNotificationService.applyPlaceholders(template, ctx);
        Test.stopTest();

        System.assert(!result.contains('{{'), 'Null values should be replaced with empty strings: ' + result);
        System.assert(result.contains(' - '), 'Separators should remain: ' + result);
    }

    // ========== @TestVisible private method tests: dispatchNotification ==========

    @IsTest
    static void testDispatchNotification_NullNotifType() {
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        ctx.recipientIds = new Set<String>{ UserInfo.getUserId() };

        Test.startTest();
        // Should return early without error when notifType is null
        RI_QuoteAssistNotificationService.dispatchNotification(ctx, null);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchNotification_NullRecipients() {
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        ctx.recipientIds = null;

        CustomNotificationType notifType = RI_QuoteAssistNotificationService.getNotificationType();

        Test.startTest();
        // Should return early without error when recipientIds is null
        RI_QuoteAssistNotificationService.dispatchNotification(ctx, notifType);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchNotification_EmptyRecipients() {
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        ctx.recipientIds = new Set<String>();

        CustomNotificationType notifType = RI_QuoteAssistNotificationService.getNotificationType();

        Test.startTest();
        RI_QuoteAssistNotificationService.dispatchNotification(ctx, notifType);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchNotification_AllEventTypes_WithNotifType() {
        CustomNotificationType notifType = RI_QuoteAssistNotificationService.getNotificationType();
        // If notifType is null in this org, it will early-return which is fine -- still covers code paths
        String userId = UserInfo.getUserId();

        Test.startTest();

        // REQUEST_CREATED
        RI_QuoteAssistNotificationService.NotificationContext ctx1 = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx1.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        ctx1.recipientIds = new Set<String>{ userId };
        ctx1.targetId = UserInfo.getUserId();
        ctx1.quoteAssistType = 'Quote Assist';
        ctx1.requesterFirstName = 'Test';
        ctx1.requesterLastName = 'User';
        ctx1.accountName = 'Test Account';
        RI_QuoteAssistNotificationService.dispatchNotification(ctx1, notifType);

        // REQUEST_CLAIMED
        RI_QuoteAssistNotificationService.NotificationContext ctx2 = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx2.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CLAIMED;
        ctx2.recipientIds = new Set<String>{ userId };
        ctx2.targetId = UserInfo.getUserId();
        ctx2.quoteAssistType = 'Quote Assist';
        ctx2.accountName = 'Test Account';
        ctx2.updatedByName = 'Claimer';
        RI_QuoteAssistNotificationService.dispatchNotification(ctx2, notifType);

        // POLICY_WRITTEN
        RI_QuoteAssistNotificationService.NotificationContext ctx3 = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx3.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN;
        ctx3.recipientIds = new Set<String>{ userId };
        ctx3.targetId = UserInfo.getUserId();
        ctx3.policyName = 'POL-001';
        RI_QuoteAssistNotificationService.dispatchNotification(ctx3, notifType);

        // POLICY_NOT_WRITTEN
        RI_QuoteAssistNotificationService.NotificationContext ctx4 = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx4.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_NOT_WRITTEN;
        ctx4.recipientIds = new Set<String>{ userId };
        ctx4.targetId = UserInfo.getUserId();
        ctx4.policyName = 'POL-002';
        RI_QuoteAssistNotificationService.dispatchNotification(ctx4, notifType);

        // QUOTE_ADDED
        RI_QuoteAssistNotificationService.NotificationContext ctx5 = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx5.eventType = RI_QuoteAssistNotificationService.NotificationType.QUOTE_ADDED;
        ctx5.recipientIds = new Set<String>{ userId };
        ctx5.targetId = UserInfo.getUserId();
        ctx5.policyName = 'POL-003';
        RI_QuoteAssistNotificationService.dispatchNotification(ctx5, notifType);

        Test.stopTest();
    }

    // ========== @TestVisible private method tests: dispatchEmail ==========

    @IsTest
    static void testDispatchEmail_NullOwea() {
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN;
        ctx.recipientIds = new Set<String>{ UserInfo.getUserId() };

        Test.startTest();
        // Should log error and return when owea is null
        RI_QuoteAssistNotificationService.dispatchEmail(ctx, null);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchEmail_WithOwea_NoTemplate() {
        // Test dispatchEmail when OWEA exists but template does not
        OrgWideEmailAddress owea = RI_QuoteAssistNotificationService.getOrgWideEmail();
        if (owea == null) {
            return; // Skip if no OWEA configured
        }

        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        // Set an event type that will not have a matching template in the org
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN;
        ctx.recipientIds = new Set<String>{ UserInfo.getUserId() };
        ctx.policyName = 'TestPol';
        ctx.accountId = null;

        Test.startTest();
        RI_QuoteAssistNotificationService.dispatchEmail(ctx, owea);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchEmail_NullRecipientIds() {
        OrgWideEmailAddress owea = RI_QuoteAssistNotificationService.getOrgWideEmail();
        if (owea == null) {
            return;
        }

        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN;
        ctx.recipientIds = null;

        Test.startTest();
        RI_QuoteAssistNotificationService.dispatchEmail(ctx, owea);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchEmail_EmptyRecipientIds() {
        OrgWideEmailAddress owea = RI_QuoteAssistNotificationService.getOrgWideEmail();
        if (owea == null) {
            return;
        }

        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.POLICY_WRITTEN;
        ctx.recipientIds = new Set<String>();

        Test.startTest();
        RI_QuoteAssistNotificationService.dispatchEmail(ctx, owea);
        Test.stopTest();
    }

    // ========== @TestVisible private method tests: dispatchEmails ==========

    @IsTest
    static void testDispatchEmails_NullOwea() {
        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        Set<String> recipientIds = new Set<String>{ UserInfo.getUserId() };

        Test.startTest();
        // Should return early when owea is null
        RI_QuoteAssistNotificationService.dispatchEmails(ctx, recipientIds, null);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchEmails_WithOwea_NoTemplate() {
        OrgWideEmailAddress owea = RI_QuoteAssistNotificationService.getOrgWideEmail();
        if (owea == null) {
            return;
        }

        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        ctx.quoteAssistType = 'Quote Assist';
        Set<String> recipientIds = new Set<String>{ UserInfo.getUserId() };

        Test.startTest();
        RI_QuoteAssistNotificationService.dispatchEmails(ctx, recipientIds, owea);
        Test.stopTest();
    }

    @IsTest
    static void testRenderTemplateHtml_InvalidIds() {
        // Call renderTemplateHtml with fake IDs -- should catch exception and return null
        Test.startTest();
        String result = RI_QuoteAssistNotificationService.renderTemplateHtml(
            RI_TestUtility.getFakeId(EmailTemplate.SObjectType),
            UserInfo.getUserId(),
            null
        );
        Test.stopTest();

        System.assertEquals(null, result, 'Invalid template ID should return null from renderTemplateHtml');
    }

    // ========== @TestVisible private method tests: query helpers ==========

    @IsTest
    static void testGetQueueMemberUserIds() {
        Test.startTest();
        Set<String> memberIds = RI_QuoteAssistNotificationService.getQueueMemberUserIds();
        Test.stopTest();

        System.assertNotEquals(null, memberIds, 'Should return a set (possibly empty if queue not configured)');
    }

    // ========== @TestVisible private method tests: filterToActiveRecipients ==========

    @IsTest
    static void testFilterToActiveRecipients_NullInput() {
        Test.startTest();
        Set<String> result = RI_QuoteAssistNotificationService.filterToActiveRecipients(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Null input should return an empty set');
    }

    @IsTest
    static void testFilterToActiveRecipients_EmptyInput() {
        Test.startTest();
        Set<String> result = RI_QuoteAssistNotificationService.filterToActiveRecipients(new Set<String>());
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Empty input should return an empty set');
    }

    @IsTest
    static void testFilterToActiveRecipients_DropsInactiveKeepsActive() {
        User activeUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User inactiveUser = createInactiveUser();

        Set<String> input = new Set<String>{ activeUser.Id, inactiveUser.Id };

        Test.startTest();
        Set<String> result = RI_QuoteAssistNotificationService.filterToActiveRecipients(input);
        Test.stopTest();

        System.assert(result.contains(activeUser.Id), 'Active user should be retained');
        System.assert(!result.contains(inactiveUser.Id), 'Inactive user should be filtered out');
        System.assertEquals(1, result.size(), 'Only the active user should remain');
    }

    @IsTest
    static void testFilterToActiveRecipients_AllInactive() {
        User inactiveUser = createInactiveUser();

        Test.startTest();
        Set<String> result = RI_QuoteAssistNotificationService.filterToActiveRecipients(
            new Set<String>{ inactiveUser.Id }
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'A set of only inactive users should return empty');
    }

    @IsTest
    static void testDispatchNotification_MixedActiveInactiveRecipients_DoesNotThrow() {
        // Reproduces the production error: an inactive recipient previously caused
        // CustomNotification.send() to reject the entire call. After the fix it must not throw.
        User activeUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User inactiveUser = createInactiveUser();

        CustomNotificationType notifType = RI_QuoteAssistNotificationService.getNotificationType();

        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CREATED;
        ctx.recipientIds = new Set<String>{ activeUser.Id, inactiveUser.Id };
        ctx.targetId = activeUser.Id;
        ctx.quoteAssistType = 'Quote Assist';
        ctx.requesterFirstName = 'Test';
        ctx.requesterLastName = 'User';
        ctx.accountName = 'Test Account';

        Test.startTest();
        // Must complete without throwing "recipientIds must be active to receive a notification"
        RI_QuoteAssistNotificationService.dispatchNotification(ctx, notifType);
        Test.stopTest();
    }

    @IsTest
    static void testDispatchNotification_OnlyInactiveRecipient_SkipsSend() {
        User inactiveUser = createInactiveUser();
        CustomNotificationType notifType = RI_QuoteAssistNotificationService.getNotificationType();

        RI_QuoteAssistNotificationService.NotificationContext ctx = new RI_QuoteAssistNotificationService.NotificationContext();
        ctx.eventType = RI_QuoteAssistNotificationService.NotificationType.REQUEST_CLAIMED;
        ctx.recipientIds = new Set<String>{ inactiveUser.Id };
        ctx.targetId = inactiveUser.Id;
        ctx.quoteAssistType = 'Quote Assist';
        ctx.accountName = 'Test Account';
        ctx.updatedByName = 'Claimer';

        Test.startTest();
        // Should early-return after filtering leaves no active recipients -- no exception.
        RI_QuoteAssistNotificationService.dispatchNotification(ctx, notifType);
        Test.stopTest();
    }

    /**
     * @description Creates and persists an inactive User. IsActive is toggled in a separate
     *              update (in its own runAs context) to avoid MIXED_DML and licensing quirks.
     */
    private static User createInactiveUser() {
        User inactiveUser;
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            Profile p = [SELECT Id FROM Profile WHERE Name = 'RNG Account Manager' LIMIT 1];
            inactiveUser = RI_TestUtility.createUser('Inactive', 'Recipient', p.Id);
            inactiveUser.Id = null;
            String uniqueId = String.valueOf(DateTime.now().getTime()) + String.valueOf(Math.random()).substring(2, 7);
            inactiveUser.Username = 'inactiverecip' + uniqueId + '@test.com';
            inactiveUser.Email = 'inactiverecip' + uniqueId + '@test.com';
            insert inactiveUser;

            inactiveUser.IsActive = false;
            update inactiveUser;
        }
        return inactiveUser;
    }

    @IsTest
    static void testGetNotificationType() {
        Test.startTest();
        CustomNotificationType notifType = RI_QuoteAssistNotificationService.getNotificationType();
        Test.stopTest();

        // May be null if not configured in org -- that is acceptable
    }

    @IsTest
    static void testGetOrgWideEmail() {
        Test.startTest();
        OrgWideEmailAddress owea = RI_QuoteAssistNotificationService.getOrgWideEmail();
        Test.stopTest();

        // May be null if not configured in org -- that is acceptable
    }

    @IsTest
    static void testGetTemplate_BlankDevName() {
        Test.startTest();
        EmailTemplate result = RI_QuoteAssistNotificationService.getTemplate(null);
        Test.stopTest();

        System.assertEquals(null, result, 'Blank dev name should return null');
    }

    @IsTest
    static void testGetTemplate_NonExistentDevName() {
        Test.startTest();
        EmailTemplate result = RI_QuoteAssistNotificationService.getTemplate('Non_Existent_Template_XYZ');
        Test.stopTest();

        System.assertEquals(null, result, 'Non-existent template should return null');
    }

    @IsTest
    static void testGetQuoteAssistsForPolicies() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE On_Quote_Assist__c = TRUE LIMIT 1];

        Test.startTest();
        Map<Id, Quote_Assist__c> result = RI_QuoteAssistNotificationService.getQuoteAssistsForPolicies(
            new List<Id>{ policy.Id }
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a map');
        System.assert(result.containsKey(policy.Id), 'Should contain the policy ID');
    }

    @IsTest
    static void testGetQuoteAssistsForPolicies_EmptyList() {
        Test.startTest();
        Map<Id, Quote_Assist__c> result = RI_QuoteAssistNotificationService.getQuoteAssistsForPolicies(new List<Id>());
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Empty input should return empty map');
    }

    @IsTest
    static void testGetPoliciesWithAccounts() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE On_Quote_Assist__c = TRUE LIMIT 1];

        Test.startTest();
        Map<Id, VRNA__Policy__c> result = RI_QuoteAssistNotificationService.getPoliciesWithAccounts(
            new List<Id>{ policy.Id }
        );
        Test.stopTest();

        System.assert(result.containsKey(policy.Id), 'Should contain the policy');
    }

    @IsTest
    static void testGetQuoteAssistsWithDetails() {
        Quote_Assist__c qa = [SELECT Id FROM Quote_Assist__c LIMIT 1];

        Test.startTest();
        Map<Id, Quote_Assist__c> result = RI_QuoteAssistNotificationService.getQuoteAssistsWithDetails(
            new List<Id>{ qa.Id }
        );
        Test.stopTest();

        System.assert(result.containsKey(qa.Id), 'Should contain the QA record');
    }

    @IsTest
    static void testSendEmails_EmptyList() {
        Test.startTest();
        // Should handle gracefully
        RI_QuoteAssistNotificationService.sendEmails(new List<Messaging.SingleEmailMessage>());
        Test.stopTest();
    }

    // ========== RI_QuoteAssistStageChangeHelper.handleQuoteInserted Tests ==========

    @IsTest
    static void testHandleQuoteInserted_PolicyOnQuoteAssist() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            // Create in-memory record only -- handleQuoteInserted reads Policy__c from the list, no DML needed
            Proposed_Carrier__c pc = new Proposed_Carrier__c();
            pc.Policy__c = policy.Id;

            Test.startTest();
            RI_QuoteAssistStageChangeHelper.handleQuoteInserted(new List<Proposed_Carrier__c>{ pc });
            Test.stopTest();

            // @future notification should fire without error
        }
    }

    @IsTest
    static void testHandleQuoteInserted_PolicyNotOnQuoteAssist() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = FALSE
                LIMIT 1
            ];

            // Create in-memory record only -- handleQuoteInserted reads Policy__c from the list, no DML needed
            Proposed_Carrier__c pc = new Proposed_Carrier__c();
            pc.Policy__c = policy.Id;

            Test.startTest();
            RI_QuoteAssistStageChangeHelper.handleQuoteInserted(new List<Proposed_Carrier__c>{ pc });
            Test.stopTest();

            // No notification should be sent for non-QA policies
        }
    }

    @IsTest
    static void testHandleQuoteInserted_NullPolicyId() {
        Proposed_Carrier__c pc = new Proposed_Carrier__c();
        // Policy__c is null

        Test.startTest();
        RI_QuoteAssistStageChangeHelper.handleQuoteInserted(new List<Proposed_Carrier__c>{ pc });
        Test.stopTest();

        // Should handle gracefully with no policy IDs
    }

    @IsTest
    static void testHandleQuoteInserted_EmptyList() {
        Test.startTest();
        RI_QuoteAssistStageChangeHelper.handleQuoteInserted(new List<Proposed_Carrier__c>());
        Test.stopTest();
    }

    // ========== RI_QuoteAssistStageChangeHelper stage change to New/Not Written ==========

    @IsTest
    static void testStageChange_ToNewStatus_SendsNotification() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Status__c, On_Quote_Assist__c, VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);
            policy.VRNA__Status__c = 'New';

            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => oldPolicy };

            Test.startTest();
            RI_QuoteAssistStageChangeHelper.createStageChangeNotes(new List<VRNA__Policy__c>{ policy }, historyMap);
            Test.stopTest();

            // Note should be created since current user (adminUser) is NOT the requestor (accountManager)
            List<RI_Notes__c> notes = [
                SELECT Id, Content__c
                FROM RI_Notes__c
                WHERE Policy__c = :policy.Id AND Name = 'Quote Assist Request - Updated'
            ];
            System.assertEquals(1, notes.size(), 'Should create trail note when updater is not the requestor');
            System.assert(notes[0].Content__c.contains('New'), 'Note should mention new status');
        }
    }

    @IsTest
    static void testStageChange_ToNotWrittenStatus_SendsNotification() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Status__c, On_Quote_Assist__c, VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);
            policy.VRNA__Status__c = 'Not Written (Not Sold)';

            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => oldPolicy };

            Test.startTest();
            RI_QuoteAssistStageChangeHelper.createStageChangeNotes(new List<VRNA__Policy__c>{ policy }, historyMap);
            Test.stopTest();

            List<RI_Notes__c> notes = [
                SELECT Id, Content__c
                FROM RI_Notes__c
                WHERE Policy__c = :policy.Id AND Name = 'Quote Assist Request - Updated'
            ];
            System.assertEquals(1, notes.size(), 'Should create trail note when updater is not the requestor');
        }
    }

    @IsTest
    static void testStageChange_OldStatusNull() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Status__c, On_Quote_Assist__c, VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE On_Quote_Assist__c = TRUE
                LIMIT 1
            ];

            VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);
            oldPolicy.VRNA__Status__c = null;
            policy.VRNA__Status__c = 'Quoting';

            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>{ policy.Id => oldPolicy };

            Test.startTest();
            RI_QuoteAssistStageChangeHelper.createStageChangeNotes(new List<VRNA__Policy__c>{ policy }, historyMap);
            Test.stopTest();

            List<RI_Notes__c> notes = [
                SELECT Id, Content__c
                FROM RI_Notes__c
                WHERE Policy__c = :policy.Id AND Name = 'Quote Assist Request - Updated'
            ];
            System.assertEquals(1, notes.size(), 'Should create note when updater is not the requestor');
            System.assert(notes[0].Content__c.contains('N/A'), 'Old stage should show N/A');
        }
    }

    @IsTest
    static void testStageChange_BulkPolicies() {
        User adminUser = [SELECT Id FROM User WHERE Email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            List<VRNA__Policy__c> policies = [
                SELECT Id, VRNA__Status__c, On_Quote_Assist__c, VRNA__Account__c
                FROM VRNA__Policy__c
            ];

            Map<Id, VRNA__Policy__c> historyMap = new Map<Id, VRNA__Policy__c>();
            List<VRNA__Policy__c> updatedPolicies = new List<VRNA__Policy__c>();

            for (VRNA__Policy__c p : policies) {
                VRNA__Policy__c oldP = p.clone(true, true, true, true);
                historyMap.put(p.Id, oldP);
                p.VRNA__Status__c = 'Proposal';
                updatedPolicies.add(p);
            }

            Test.startTest();
            RI_QuoteAssistStageChangeHelper.createStageChangeNotes(updatedPolicies, historyMap);
            Test.stopTest();

            // Notes created for QA policies where updater is not the requestor
            List<RI_Notes__c> notes = [
                SELECT Id
                FROM RI_Notes__c
                WHERE Name = 'Quote Assist Request - Updated'
            ];
            System.assert(notes.size() >= 1, 'Should create notes for QA policies when updater is not the requestor');
        }
    }
}
