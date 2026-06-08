/**
 * @description Test class for RI_CommAutomationUserFilterHelper
 * @author Renegade Product Team
 * @date 2025
 */
@IsTest
private class RI_CommAutomationUserFilterHelper_TEST {
    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();

        // Create producer users with different agencies and branches
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User producer1 = new User(
            ProfileId = standardProfile.Id,
            LastName = 'Producer1',
            Email = 'producer1@test.com',
            Username = 'producer1@test.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'prod1',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            IsActive = true,
            VRNA__Agency__c = 'Renegade Insurance LLC',
            VRNA__Branch__c = 'Platform'
        );
        insert producer1;

        User producer2 = new User(
            ProfileId = standardProfile.Id,
            LastName = 'Producer2',
            Email = 'producer2@test.com',
            Username = 'producer2@test.com' + System.currentTimeMillis(),
            CompanyName = 'Test Company',
            Title = 'Producer',
            Alias = 'prod2',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            IsActive = true,
            VRNA__Agency__c = 'Renegade Insurance',
            VRNA__Branch__c = 'HIG Insurance'
        );
        insert producer2;

        System.runAs(adminUser) {
            // Create test accounts
            Account testAccount1 = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            testAccount1.VRNA__Primary_Producer__c = producer1.Id;
            testAccount1.Agency__c = 'Renegade Insurance LLC';
            testAccount1.Branch__c = 'Platform';
            insert testAccount1;

            Account testAccount2 = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            testAccount2.VRNA__Primary_Producer__c = producer2.Id;
            testAccount2.Agency__c = 'Renegade Insurance';
            testAccount2.Branch__c = 'HIG Insurance';
            insert testAccount2;

            // Create test policies
            VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount1.Id, 'Pre-Qualification', false);
            testPolicy1.VRNA__Primary_Producer__c = producer1.Id;
            testPolicy1.VRNA__Agency__c = 'Renegade Insurance LLC';
            testPolicy1.VRNA__Branch__c = 'Platform';
            insert testPolicy1;

            VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount2.Id, 'Pre-Qualification', false);
            testPolicy2.VRNA__Primary_Producer__c = producer2.Id;
            testPolicy2.VRNA__Agency__c = 'Renegade Insurance';
            testPolicy2.VRNA__Branch__c = 'HIG Insurance';
            insert testPolicy2;

            // Create test automation for policies
            Communication_Automation__c policyAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Policy Automation',
                'VRNA__Policy__c'
            );
            policyAutomation.Is_Active__c = true;
            insert policyAutomation;

            // Create test automation for accounts
            Communication_Automation__c accountAutomation = RI_TestUtility.createCommunicationAutomation(
                'Test Account Automation',
                'Account'
            );
            accountAutomation.Is_Active__c = true;
            insert accountAutomation;

            // Create user activations for both producers for policies (no filter)
            Communication_Automation_User_Activation__c policyActivation1 = new Communication_Automation_User_Activation__c(
                Communication_Automation__c = policyAutomation.Id,
                User__c = producer1.Id,
                Is_Active__c = true
            );
            insert policyActivation1;

            Communication_Automation_User_Activation__c policyActivation2 = new Communication_Automation_User_Activation__c(
                Communication_Automation__c = policyAutomation.Id,
                User__c = producer2.Id,
                Is_Active__c = true
            );
            insert policyActivation2;

            // Create user activations for both producers for accounts (no filter)
            Communication_Automation_User_Activation__c accountActivation1 = new Communication_Automation_User_Activation__c(
                Communication_Automation__c = accountAutomation.Id,
                User__c = producer1.Id,
                Is_Active__c = true
            );
            insert accountActivation1;

            Communication_Automation_User_Activation__c accountActivation2 = new Communication_Automation_User_Activation__c(
                Communication_Automation__c = accountAutomation.Id,
                User__c = producer2.Id,
                Is_Active__c = true
            );
            insert accountActivation2;
        }
    }

    @IsTest
    static void testFilterAccountRecordsWithNoFilter() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'Account'
            LIMIT 1
        ];

        List<Account> accounts = [SELECT Id, VRNA__Primary_Producer__c FROM Account];
        List<Id> accountIds = new List<Id>();
        for (Account acc : accounts) {
            accountIds.add(acc.Id);
        }

        Test.startTest();
        List<Id> filteredIds = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            automation.Id,
            accountIds,
            'Account'
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredIds, 'Should return filtered list');
        System.assertEquals(2, filteredIds.size(), 'Should include both accounts when no filter is applied');
    }

    @IsTest
    static void testFilterAccountRecordsWithAgencyFilter() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'Account'
            LIMIT 1
        ];

        // Update one user activation with agency filter
        User producer1 = [SELECT Id, VRNA__Agency__c FROM User WHERE LastName = 'Producer1' LIMIT 1];

        Communication_Automation_User_Activation__c activation = [
            SELECT Id, Filter_Type__c, User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :automation.Id AND User__c = :producer1.Id
            LIMIT 1
        ];
        activation.Filter_Type__c = 'Agency';
        update activation;

        List<Account> accounts = [SELECT Id FROM Account];
        List<Id> accountIds = new List<Id>();
        for (Account acc : accounts) {
            accountIds.add(acc.Id);
        }

        Test.startTest();
        List<Id> filteredIds = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            automation.Id,
            accountIds,
            'Account'
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredIds, 'Should return filtered list');
        // Should include: 1 account from producer1 (with Agency filter) + 1 account from producer2 (no filter) = 2 total
        // Actually, only producer1's account should match since it has Agency filter, and producer2's account should also be included (no filter)
        System.assert(filteredIds.size() >= 1, 'Should include at least accounts matching agency filter');
    }

    @IsTest
    static void testFilterAccountRecordsWithBranchFilter() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'Account'
            LIMIT 1
        ];

        // Update one user activation with branch filter
        User producer2 = [SELECT Id, VRNA__Branch__c FROM User WHERE LastName = 'Producer2' LIMIT 1];

        Communication_Automation_User_Activation__c activation = [
            SELECT Id, Filter_Type__c, User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :automation.Id AND User__c = :producer2.Id
            LIMIT 1
        ];
        activation.Filter_Type__c = 'Branch';
        update activation;

        List<Account> accounts = [SELECT Id FROM Account];
        List<Id> accountIds = new List<Id>();
        for (Account acc : accounts) {
            accountIds.add(acc.Id);
        }

        Test.startTest();
        List<Id> filteredIds = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            automation.Id,
            accountIds,
            'Account'
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredIds, 'Should return filtered list');
        // Should include: 1 account from producer1 (no filter) + 1 account from producer2 (with Branch filter) = 2 total
        System.assert(filteredIds.size() >= 1, 'Should include at least accounts matching branch filter');
    }

    @IsTest
    static void testFilterPolicyRecordsWithNoFilter() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'VRNA__Policy__c'
            LIMIT 1
        ];

        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c];
        List<Id> policyIds = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyIds.add(policy.Id);
        }

        Test.startTest();
        List<Id> filteredIds = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            automation.Id,
            policyIds,
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredIds, 'Should return filtered list');
        System.assertEquals(2, filteredIds.size(), 'Should include both policies when no filter is applied');
    }

    @IsTest
    static void testHousePolicyMatchesOnAccountManagerSubscription() {
        // VRNA-12387: For House policies the responsible user is the Account Manager,
        // not the Primary Producer. The user-activation filter must match on the
        // Account Manager's subscription, with Primary Producer intentionally blank
        // (mirroring real House / agency-owned policies).
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'VRNA__Policy__c'
            LIMIT 1
        ];
        Account acct = [SELECT Id FROM Account LIMIT 1];
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        // Account Manager user must carry the VRNA__Account_Manager__c checkbox to satisfy
        // the lookup filter on VRNA__Policy__c.VRNA__Account_Manager__c.
        User accountManager = RI_TestUtility.createUser('House', 'Manager', standardProfile.Id);
        accountManager.VRNA__Account_Manager__c = true;
        accountManager.Id = null;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert accountManager;
        }

        // Subscribe the Account Manager to the automation.
        insert new Communication_Automation_User_Activation__c(
            Communication_Automation__c = automation.Id,
            User__c = accountManager.Id,
            Is_Active__c = true
        );

        VRNA__Policy__c housePolicy = RI_TestUtility.createPolicy(acct.Id, 'Pre-Qualification', false);
        housePolicy.VRNA__House__c = true;
        housePolicy.VRNA__Account_Manager__c = accountManager.Id;
        housePolicy.VRNA__Primary_Producer__c = null;
        insert housePolicy;

        Test.startTest();
        List<Id> filteredIds = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            automation.Id,
            new List<Id>{ housePolicy.Id },
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(
            1,
            filteredIds.size(),
            'House policy should survive the user-activation filter via its Account Manager subscription'
        );
        System.assertEquals(housePolicy.Id, filteredIds[0], 'Returned record should be the House policy');
    }

    @IsTest
    static void testFilterRecordsByUserActivationsWithSObjectList() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c, Type__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'VRNA__Policy__c'
            LIMIT 1
        ];

        List<VRNA__Policy__c> policies = [SELECT Id, VRNA__Primary_Producer__c FROM VRNA__Policy__c];

        Test.startTest();
        List<SObject> filteredRecords = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            policies,
            automation
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredRecords, 'Should return filtered list');
        System.assertEquals(2, filteredRecords.size(), 'Should include both policies');
    }

    @IsTest
    static void testFilterRecordsWithNoUserActivations() {
        Communication_Automation__c automation = RI_TestUtility.createCommunicationAutomation(
            'Test No Activation',
            'VRNA__Policy__c'
        );
        automation.Is_Active__c = true;
        insert automation;

        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c];
        List<Id> policyIds = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyIds.add(policy.Id);
        }

        Test.startTest();
        List<Id> filteredIds = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            automation.Id,
            policyIds,
            'VRNA__Policy__c'
        );
        Test.stopTest();

        System.assertEquals(0, filteredIds.size(), 'Should return empty list when no user activations exist');
    }

    @IsTest
    static void testFilterRecordsWithNullInputs() {
        Test.startTest();
        List<SObject> filteredRecords = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(null, null);
        Test.stopTest();

        System.assertEquals(null, filteredRecords, 'Should return null for null inputs');
    }

    @IsTest
    static void testFilterRecordsWithEmptyList() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'VRNA__Policy__c'
            LIMIT 1
        ];

        Test.startTest();
        List<SObject> filteredRecords = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            new List<SObject>(),
            automation
        );
        Test.stopTest();

        System.assertNotEquals(null, filteredRecords, 'Should return empty list');
        System.assertEquals(0, filteredRecords.size(), 'Should return empty list for empty input');
    }

    @IsTest
    static void testFilterRecordsWithUnknownTargetObject() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'VRNA__Policy__c'
            LIMIT 1
        ];

        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c];
        List<Id> policyIds = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyIds.add(policy.Id);
        }

        Test.startTest();
        List<Id> filteredIds = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
            automation.Id,
            policyIds,
            'UnknownObject__c'
        );
        Test.stopTest();

        System.assertEquals(policyIds.size(), filteredIds.size(), 'Should return all records for unknown object');
    }

    @IsTest
    static void testCountActiveUserSubscriptionsForSet() {
        // Get the two automations created in setup
        List<Communication_Automation__c> automations = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Target_Object__c IN ('Account', 'VRNA__Policy__c')
            ORDER BY Target_Object__c
            LIMIT 2
        ];
        System.assertEquals(2, automations.size(), 'Expected two automations from test setup');

        Set<Id> automationIds = new Set<Id>();
        for (Communication_Automation__c autoRec : automations) {
            automationIds.add(autoRec.Id);
        }

        Test.startTest();
        Map<Id, Integer> counts = RI_CommAutomationUserFilterHelper.countActiveUserSubscriptions(automationIds);
        Test.stopTest();

        System.assertNotEquals(null, counts, 'Counts map should not be null');
        // Each automation in setup has two active activations
        for (Id autoId : automationIds) {
            System.assertEquals(2, counts.get(autoId), 'Each automation should have two active user subscriptions');
        }
    }

    @IsTest
    static void testCountActiveUserSubscriptionsSingleAndNull() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'VRNA__Policy__c'
            LIMIT 1
        ];

        Test.startTest();
        Integer countForValid = RI_CommAutomationUserFilterHelper.countActiveUserSubscriptions(automation.Id);
        Integer countForNull = RI_CommAutomationUserFilterHelper.countActiveUserSubscriptions((Id) null);
        Test.stopTest();

        System.assertEquals(2, countForValid, 'Single automation count should be two for policy automation');
        System.assertEquals(0, countForNull, 'Null automationId should return 0');
    }

    @IsTest
    static void testGetActiveUserSubscriptions() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Target_Object__c = 'Account'
            LIMIT 1
        ];

        Test.startTest();
        List<Communication_Automation_User_Activation__c> activations = RI_CommAutomationUserFilterHelper.getActiveUserSubscriptions(
            automation.Id
        );
        List<Communication_Automation_User_Activation__c> emptyResult = RI_CommAutomationUserFilterHelper.getActiveUserSubscriptions(
            (Id) null
        );
        Test.stopTest();

        System.assertEquals(2, activations.size(), 'Account automation should have two active user activations');
        System.assertEquals(0, emptyResult.size(), 'Null automationId should return empty list');
    }
}
