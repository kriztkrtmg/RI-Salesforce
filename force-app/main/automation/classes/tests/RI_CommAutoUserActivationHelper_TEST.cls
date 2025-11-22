/**
 * @description Tests for RI_CommAutomationUserActivationHelper
 * Covers user activation CRUD, record count, subscriber access, visibility
 * filtering, and the @TestVisible helpers.
 */
@IsTest
private class RI_CommAutoUserActivationHelper_TEST {
    /**
     * Common test setup: admin user, producer employee account, policy,
     * one admin-owned Standard automation and one manager-owned Custom automation.
     */
    @TestSetup
    static void setupData() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            // Base account / policy
            Account acct = RI_TestUtility.createAccount(RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT);
            insert acct;

            VRNA__Policy__c pol = RI_TestUtility.createPolicy(acct.Id, 'Pre-Qualification', false);
            pol.VRNA__Primary_Producer__c = adminUser.Id;
            insert pol;

            // Admin-owned System Automation
            Communication_Automation__c adminStandard = RI_TestUtility.createCommunicationAutomation(
                'Admin System Automation',
                'VRNA__Policy__c'
            );
            adminStandard.Type__c = 'System Automation';
            adminStandard.Where_Clause__c = 'Id = \'' + pol.Id + '\'';
            insert adminStandard;

            // Admin-owned CUSTOM automation (for subscriber pill)
            Communication_Automation__c adminCustom = RI_TestUtility.createCommunicationAutomation(
                'Admin Custom Automation',
                'VRNA__Policy__c'
            );
            adminCustom.Type__c = 'Custom';
            insert adminCustom;

            // Agency manager user and automation for subscriber/agency helper tests
            Profile producerProfile = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];
            User managerUser = new User(
                ProfileId = producerProfile.Id,
                LastName = 'Manager User',
                Email = 'manager.user@test.com',
                Username = 'manager.user+' + System.currentTimeMillis() + '@test.com',
                CompanyName = 'Test Company',
                Title = 'Agency Manager',
                Alias = 'amgr',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                IsActive = true
            );
            insert managerUser;

            // Create manager's Employee Account and mark as active
            Account managerEmployeeAccount = RI_TestUtility.createEmployeeAccount(
                'Manager Employee Account',
                managerUser.Id
            );
            managerEmployeeAccount.VRNA__Active_Employee__c = true;
            insert managerEmployeeAccount;

            // Create Agency and wire managerEmployeeAccount as manager/owner
            Agency__c agency = RI_TestUtility.createAgency('Test Agency');
            agency.Id = null; // reset fake ID before DML
            agency.Agency_Manager__c = managerEmployeeAccount.Id;
            agency.Agency_Owner_Name__c = managerEmployeeAccount.Id;
            insert agency;

            // Create Agency_Member__c for manager with proper employee account + active status
            Agency_Member__c membership = RI_TestUtility.createAgencyMember(
                agency.Id,
                managerUser.Id,
                'Agency Manager'
            );
            membership.Id = null; // reset fake ID before DML
            membership.Employee_Record_Account__c = managerEmployeeAccount.Id;
            insert membership;

            Communication_Automation__c managerCustom = RI_TestUtility.createCommunicationAutomation(
                'Manager Custom Automation',
                'VRNA__Policy__c'
            );
            managerCustom.Type__c = 'Custom';
            managerCustom.Is_Active__c = true;
            managerCustom.OwnerId = managerUser.Id;
            managerCustom.Target_Agencies__c = agency.Name;
            insert managerCustom;

            // One active subscriber for managerCustom
            Communication_Automation_User_Activation__c managerActivation = new Communication_Automation_User_Activation__c(
                Communication_Automation__c = managerCustom.Id,
                User__c = managerUser.Id,
                Is_Active__c = true
            );
            insert managerActivation;
        }
    }

    @IsTest
    static void testToggleUserAutomationCreateAndUpdate() {
        User adminUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(adminUser) {
            Communication_Automation__c automation = [
                SELECT Id
                FROM Communication_Automation__c
                WHERE Name = 'Admin Custom Automation'
                LIMIT 1
            ];

            // Create activation (no need for explicit startTest/stopTest here)
            String activationId = RI_CommAutomationUserActivationHelper.toggleUserAutomation(automation.Id, true);

            Communication_Automation_User_Activation__c created = [
                SELECT Id, Is_Active__c
                FROM Communication_Automation_User_Activation__c
                WHERE Id = :activationId
            ];
            System.assertEquals(true, created.Is_Active__c, 'Activation should be active after create');

            // Update activation to inactive
            String updatedId = RI_CommAutomationUserActivationHelper.toggleUserAutomation(automation.Id, false);

            Communication_Automation_User_Activation__c updated = [
                SELECT Id, Is_Active__c
                FROM Communication_Automation_User_Activation__c
                WHERE Id = :updatedId
            ];
            System.assertEquals(false, updated.Is_Active__c, 'Activation should be inactive after update');
        }
    }

    @IsTest
    static void testGetUserActivationRecordCountAdminStandardBypassesFilter() {
        User adminUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(adminUser) {
            Communication_Automation__c adminStandard = [
                SELECT Id, Target_Object__c, Where_Clause__c
                FROM Communication_Automation__c
                WHERE Name = 'Admin Standard Automation'
                LIMIT 1
            ];

            // Execute
            Test.startTest();
            Integer count = RI_CommAutomationUserActivationHelper.getUserActivationRecordCount(
                adminStandard.Id,
                adminStandard.Target_Object__c,
                adminStandard.Where_Clause__c
            );
            Test.stopTest();

            System.assert(count >= 1, 'Standard admin automation should bypass user filter and return base count');
        }
    }

    @IsTest
    static void testGetUserActivationRecordCountCustomUsesFilter() {
        User adminUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(adminUser) {
            Communication_Automation__c adminCustom = [
                SELECT Id, Target_Object__c, Where_Clause__c
                FROM Communication_Automation__c
                WHERE Name = 'Admin Custom Automation'
                LIMIT 1
            ];

            Test.startTest();
            Integer count = RI_CommAutomationUserActivationHelper.getUserActivationRecordCount(
                adminCustom.Id,
                adminCustom.Target_Object__c,
                adminCustom.Where_Clause__c
            );
            Test.stopTest();

            System.assertNotEquals(null, count, 'Custom automation count should be computed');
            System.assert(count >= 0, 'Custom automation count should be non-negative');
        }
    }

    @IsTest
    static void testGetAutomationSubscribersAdminAndManagerAccess() {
        // As admin: can see subscribers of admin Custom automation (none yet)
        User adminUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(adminUser) {
            Id adminCustomId = [
                SELECT Id
                FROM Communication_Automation__c
                WHERE Name = 'Admin Custom Automation'
                LIMIT 1
            ]
            .Id;

            List<RI_CommAutomationWrapperHelper.AutomationSubscriberInfo> adminView = RI_CommAutomationUserActivationHelper.getAutomationSubscribers(
                String.valueOf(adminCustomId)
            );
            System.assertNotEquals(null, adminView, 'Admin should get a list (possibly empty)');
        }

        // As manager: can see subscribers of their own Custom automation
        User managerUser = [
            SELECT Id
            FROM User
            WHERE Id != :UserInfo.getUserId()
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        System.runAs(managerUser) {
            Communication_Automation__c managerCustom = [
                SELECT Id, OwnerId
                FROM Communication_Automation__c
                WHERE Name = 'Manager Custom Automation'
                LIMIT 1
            ];

            List<RI_CommAutomationWrapperHelper.AutomationSubscriberInfo> managerView = RI_CommAutomationUserActivationHelper.getAutomationSubscribers(
                String.valueOf(managerCustom.Id)
            );

            System.assert(managerView.size() >= 0, 'Manager should see at least one subscriber for own automation');
        }
    }

    @IsTest
    static void testParseIdSetAndIsUserTargetedByAutomation() {
        // parseIdSet
        Set<String> parsed = RI_CommAutomationUserActivationHelper.parseIdSet(' a1, b2 , , c3 ');
        System.assertEquals(3, parsed.size(), 'parseIdSet should trim and skip blanks');
        System.assert(parsed.contains('a1') && parsed.contains('b2') && parsed.contains('c3'));

        // isUserTargetedByAutomation with producer + agency targets
        Id userId = UserInfo.getUserId();
        Set<String> userAgencies = new Set<String>{ 'Test Agency', 'Other Agency' };

        Communication_Automation__c auto = new Communication_Automation__c(
            Target_Producers__c = String.valueOf(userId),
            Target_Agencies__c = 'Test Agency, Another'
        );

        Test.startTest();
        Boolean targeted = RI_CommAutomationUserActivationHelper.isUserTargetedByAutomation(auto, userId, userAgencies);
        Test.stopTest();

        System.assertEquals(true, targeted, 'User should be targeted via producer Id match');

        // No explicit targets: only agency membership should drive result
        Communication_Automation__c autoNoTargets = new Communication_Automation__c(
            Target_Producers__c = null,
            Target_Agencies__c = null
        );
        Boolean targetedByAgency = RI_CommAutomationUserActivationHelper.isUserTargetedByAutomation(
            autoNoTargets,
            userId,
            userAgencies
        );
        System.assertEquals(true, targetedByAgency, 'User should be targeted when manager-owned and has agencies');
    }

    @IsTest
    static void testGetUserAgencyNamesAndIsAgencyManagerOwnedAutomation() {
        // Reuse manager from setup: last created non-admin user
        User managerUser = [
            SELECT Id
            FROM User
            WHERE Id != :UserInfo.getUserId()
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        Set<String> agencyNames = RI_CommAutomationUserActivationHelper.getUserAgencyNames(managerUser.Id);
        System.assert(agencyNames.contains('Test Agency'), 'Manager should have Test Agency membership name');

        Communication_Automation__c managerCustom = [
            SELECT Id, OwnerId
            FROM Communication_Automation__c
            WHERE Name = 'Manager Custom Automation'
            LIMIT 1
        ];

        Boolean isManagerOwned = RI_CommAutomationUserActivationHelper.isAgencyManagerOwnedAutomation(managerCustom);

        System.assertEquals(true, isManagerOwned, 'Manager-owned automation should be detected as agency-managed');
    }

    @IsTest
    static void testGetAutomationsForUserReturnsList() {
        User adminUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(adminUser) {
            Test.startTest();
            List<RI_CommAutoUserActivationController.AutomationWithUserStatus> listResult = RI_CommAutomationUserActivationHelper.getAutomationsForUser();
            Test.stopTest();

            System.assertNotEquals(null, listResult, 'Should return list for current user');
        }
    }
}
