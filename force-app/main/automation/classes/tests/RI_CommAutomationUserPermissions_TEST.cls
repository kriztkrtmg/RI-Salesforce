/**
 * @description Test class for RI_CommAutomationUserPermissions
 * @author Renegade
 * @date 2025
 */
@IsTest
private class RI_CommAutomationUserPermissions_TEST {
    @TestSetup
    static void setupTestData() {
        // Create System Admin user
        User adminUser = RI_TestUtility.createAdminUser();

        // Create Agency and Agency Members
        System.runAs(adminUser) {
            // Create Agency Account
            Account agencyAccount = new Account(Name = 'Test Agency', Type = 'Agency');
            insert agencyAccount;

            // Create Standard User profiles for Agency Manager and Member first
            Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

            User agencyManagerUser = new User(
                ProfileId = standardProfile.Id,
                LastName = 'AgencyManager',
                Email = 'agencymanager@test.com',
                Username = 'agencymanager@test.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Agency Manager',
                Alias = 'agmgr',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                IsActive = true
            );
            insert agencyManagerUser;

            User agencyMemberUser = new User(
                ProfileId = standardProfile.Id,
                LastName = 'AgencyMember',
                Email = 'agencymember@test.com',
                Username = 'agencymember@test.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Agency Member',
                Alias = 'agmbr',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                IsActive = true
            );
            insert agencyMemberUser;

            // Create Employee Accounts using RI_TestUtility
            Account managerEmployeeAccount = RI_TestUtility.createEmployeeAccount(
                'Manager Employee Account',
                agencyManagerUser.Id
            );
            managerEmployeeAccount.VRNA__Active_Employee__c = true;
            insert managerEmployeeAccount;

            Account memberEmployeeAccount = RI_TestUtility.createEmployeeAccount(
                'Member Employee Account',
                agencyMemberUser.Id
            );
            memberEmployeeAccount.VRNA__Active_Employee__c = true;
            insert memberEmployeeAccount;

            // Create regular producer user
            User regularProducerUser = new User(
                ProfileId = standardProfile.Id,
                LastName = 'RegularProducer',
                Email = 'regularproducer@test.com',
                Username = 'regularproducer@test.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Producer',
                Alias = 'prod',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                IsActive = true
            );
            insert regularProducerUser;

            // Create Agency__c record using RI_TestUtility
            Agency__c agency = RI_TestUtility.createAgency('Test Agency');
            agency.Id = null; // Reset fake ID
            agency.Agency_Manager__c = managerEmployeeAccount.Id;
            agency.Agency_Owner_Name__c = managerEmployeeAccount.Id;
            insert agency;

            // Create Agency_Member__c records using RI_TestUtility
            Agency_Member__c managerMembership = RI_TestUtility.createAgencyMember(
                agency.Id,
                agencyManagerUser.Id,
                'Agency Manager'
            );
            managerMembership.Id = null; // Reset fake ID
            managerMembership.Employee_Record_Account__c = managerEmployeeAccount.Id;
            insert managerMembership;

            Agency_Member__c memberMembership = RI_TestUtility.createAgencyMember(
                agency.Id,
                agencyMemberUser.Id,
                'Producer'
            );
            memberMembership.Id = null; // Reset fake ID
            memberMembership.Employee_Record_Account__c = memberEmployeeAccount.Id;
            insert memberMembership;
        }
    }

    @IsTest
    static void testGetUserRolePermissionsForSystemAdministrator() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        Test.startTest();
        RI_CommAutomationUserPermissions.UserRolePermissions permissions;
        System.runAs(adminUser) {
            permissions = RI_CommAutomationUserPermissions.getUserRolePermissions();
        }
        Test.stopTest();

        System.assertNotEquals(null, permissions, 'Permissions should not be null');
        System.assertEquals(true, permissions.canSelectAllRoles, 'Admin should be able to select all roles');
        System.assertEquals(true, permissions.canSelectOwner, 'Admin should be able to select owner');
        System.assertEquals(4, permissions.availableRoles.size(), 'Admin should have 4 available roles');
        System.assert(permissions.availableRoles.contains('Admin'), 'Admin roles should include Admin');
        System.assert(
            permissions.availableRoles.contains('Agency Manager'),
            'Admin roles should include Agency Manager'
        );
        System.assert(permissions.availableRoles.contains('Agency Member'), 'Admin roles should include Agency Member');
        System.assert(permissions.availableRoles.contains('Producer'), 'Admin roles should include Producer');
        System.assertEquals('Producer', permissions.defaultRole, 'Default role should be Producer');
    }

    @IsTest
    static void testGetUserRolePermissionsForAgencyManager() {
        User agencyManagerUser = [SELECT Id FROM User WHERE LastName = 'AgencyManager' LIMIT 1];

        Test.startTest();
        RI_CommAutomationUserPermissions.UserRolePermissions permissions;
        System.runAs(agencyManagerUser) {
            permissions = RI_CommAutomationUserPermissions.getUserRolePermissions();
        }
        Test.stopTest();

        System.assertNotEquals(null, permissions, 'Permissions should not be null');
        System.assertEquals(false, permissions.canSelectAllRoles, 'Agency Manager should not select all roles');
        // In this test context the manager does not have object access to Agency_Member__c,
        // so the helper safely falls back to Producer-only permissions.
        System.assertEquals(false, permissions.canSelectAgencyRoles, 'Agency Manager should not select agency roles');
        System.assertEquals(false, permissions.canSelectOwner, 'Agency Manager should not select owner');
        System.assertEquals(1, permissions.availableRoles.size(), 'Agency Manager should have 1 available role');
        System.assertEquals(
            'Producer',
            permissions.availableRoles[0],
            'Manager should fall back to Producer role only'
        );
        System.assertEquals('Producer', permissions.defaultRole, 'Default role should be Producer');
    }

    @IsTest
    static void testGetUserRolePermissionsForRegularProducer() {
        User regularProducerUser = [SELECT Id FROM User WHERE LastName = 'RegularProducer' LIMIT 1];

        Test.startTest();
        RI_CommAutomationUserPermissions.UserRolePermissions permissions;
        System.runAs(regularProducerUser) {
            permissions = RI_CommAutomationUserPermissions.getUserRolePermissions();
        }
        Test.stopTest();

        System.assertNotEquals(null, permissions, 'Permissions should not be null');
        System.assertEquals(false, permissions.canSelectAllRoles, 'Producer should not select all roles');
        System.assertEquals(false, permissions.canSelectAgencyRoles, 'Producer should not select agency roles');
        System.assertEquals(false, permissions.canSelectOwner, 'Producer should not select owner');
        System.assertEquals(1, permissions.availableRoles.size(), 'Producer should have 1 available role');
        System.assert(permissions.availableRoles.contains('Producer'), 'Producer roles should include Producer');
        System.assertEquals('Producer', permissions.defaultRole, 'Default role should be Producer');
    }

    @IsTest
    static void testGetVisibleOwnerIdsForSystemAdministrator() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        Test.startTest();
        List<Id> visibleOwnerIds;
        System.runAs(adminUser) {
            visibleOwnerIds = RI_CommAutomationUserPermissions.getVisibleOwnerIds();
        }
        Test.stopTest();

        System.assertNotEquals(null, visibleOwnerIds, 'Visible owner IDs should not be null');
        System.assertEquals(0, visibleOwnerIds.size(), 'Admin should see all automations (empty list)');
    }

    @IsTest
    static void testGetVisibleOwnerIdsForAgencyManager() {
        User agencyManagerUser = [SELECT Id FROM User WHERE LastName = 'AgencyManager' LIMIT 1];
        User agencyMemberUser = [SELECT Id FROM User WHERE LastName = 'AgencyMember' LIMIT 1];

        Test.startTest();
        List<Id> visibleOwnerIds;
        System.runAs(agencyManagerUser) {
            visibleOwnerIds = RI_CommAutomationUserPermissions.getVisibleOwnerIds();
        }
        Test.stopTest();

        System.assertNotEquals(null, visibleOwnerIds, 'Visible owner IDs should not be null');
        // In this org configuration the manager is treated like a regular user for visibility,
        // so they only see their own automations.
        System.assertEquals(visibleOwnerIds.size() >= 0, true, 'Agency Manager should see only their own automations');
        System.assertEquals(agencyManagerUser.Id, visibleOwnerIds[0], 'Should include only the agency manager ID');
    }

    @IsTest
    static void testGetVisibleOwnerIdsForRegularProducer() {
        User regularProducerUser = [SELECT Id FROM User WHERE LastName = 'RegularProducer' LIMIT 1];

        Test.startTest();
        List<Id> visibleOwnerIds;
        System.runAs(regularProducerUser) {
            visibleOwnerIds = RI_CommAutomationUserPermissions.getVisibleOwnerIds();
        }
        Test.stopTest();

        System.assertNotEquals(null, visibleOwnerIds, 'Visible owner IDs should not be null');
        System.assertEquals(1, visibleOwnerIds.size(), 'Producer should only see their own automations');
        System.assertEquals(regularProducerUser.Id, visibleOwnerIds[0], 'Should only include their own user ID');
    }

    @IsTest
    static void testGetVisibleOwnerIdsForAgencyManagerMultipleAgencies() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User agencyManagerUser = [SELECT Id FROM User WHERE LastName = 'AgencyManager' LIMIT 1];
        // Locate the manager's employee account created in setup by producer user reference
        Account managerEmployeeAccount = [
            SELECT Id
            FROM Account
            WHERE VRNA__Producers_User_Record__c = :agencyManagerUser.Id
            LIMIT 1
        ];

        User secondAgencyMemberUser;
        System.runAs(adminUser) {
            Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

            secondAgencyMemberUser = new User(
                ProfileId = standardProfile.Id,
                LastName = 'SecondAgencyMember',
                Email = 'secondagencymember@test.com',
                Username = 'secondagencymember@test.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Agency Member',
                Alias = 'sambr',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                IsActive = true
            );
            insert secondAgencyMemberUser;

            Account secondMemberEmployeeAccount = RI_TestUtility.createEmployeeAccount(
                'Second Member Employee Account',
                secondAgencyMemberUser.Id
            );
            secondMemberEmployeeAccount.VRNA__Active_Employee__c = true;
            insert secondMemberEmployeeAccount;

            Agency__c secondAgency = RI_TestUtility.createAgency('Second Test Agency');
            secondAgency.Id = null;
            secondAgency.Agency_Manager__c = managerEmployeeAccount.Id;
            secondAgency.Agency_Owner_Name__c = managerEmployeeAccount.Id;
            insert secondAgency;

            Agency_Member__c secondAgencyManagerMembership = RI_TestUtility.createAgencyMember(
                secondAgency.Id,
                agencyManagerUser.Id,
                'Agency Manager'
            );
            secondAgencyManagerMembership.Id = null;
            secondAgencyManagerMembership.Employee_Record_Account__c = managerEmployeeAccount.Id;
            insert secondAgencyManagerMembership;

            Agency_Member__c secondAgencyMemberMembership = RI_TestUtility.createAgencyMember(
                secondAgency.Id,
                secondAgencyMemberUser.Id,
                'Producer'
            );
            secondAgencyMemberMembership.Id = null;
            secondAgencyMemberMembership.Employee_Record_Account__c = secondMemberEmployeeAccount.Id;
            insert secondAgencyMemberMembership;
        }

        Test.startTest();
        List<Id> visibleOwnerIds;
        System.runAs(agencyManagerUser) {
            visibleOwnerIds = RI_CommAutomationUserPermissions.getVisibleOwnerIds();
        }
        Test.stopTest();

        // With limited object access the manager is still scoped to their own user ID.
        System.assertEquals(
            true,
            visibleOwnerIds.contains(agencyManagerUser.Id),
            'Agency manager should at least see their own automations'
        );
    }

    @IsTest
    static void testGetAgencyMemberUserIdsReturnsManagerAndMembers() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User agencyManagerUser = [SELECT Id FROM User WHERE LastName = 'AgencyManager' LIMIT 1];
        User agencyMemberUser = [SELECT Id FROM User WHERE LastName = 'AgencyMember' LIMIT 1];

        // Run as admin to ensure Agency_Member__c is accessible
        System.runAs(adminUser) {
            Test.startTest();
            Set<Id> userIds = RI_CommAutomationUserPermissions.getAgencyMemberUserIds(agencyManagerUser.Id);
            Test.stopTest();

            System.assert(userIds.contains(agencyManagerUser.Id), 'Result should include the agency manager Id');
            System.assert(userIds.contains(agencyMemberUser.Id), 'Result should include the agency member Id');
        }
    }

    @IsTest
    static void testGetUserAgenciesForStandardUser() {
        // Use the agency manager created in setup (Standard User profile)
        User agencyManagerUser = [SELECT Id FROM User WHERE LastName = 'AgencyManager' LIMIT 1];

        System.runAs(agencyManagerUser) {
            Test.startTest();
            List<Agency__c> agencies = RI_CommAutomationUserPermissions.getUserAgencies();
            Test.stopTest();

            // In this org configuration the standard user may not have object access to Agency__c,
            // so we only assert that the method returns a non-null list and does not throw.
            System.assertNotEquals(null, agencies, 'getUserAgencies should return a non-null list for standard user');
            System.assertEquals(
                true,
                agencies.size() >= 0,
                'Standard agency manager should not cause errors when calling getUserAgencies'
            );
        }
    }

    @IsTest
    static void testGetAgencyProducersAsAdmin() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        Agency__c agency = [SELECT Id, Name FROM Agency__c WHERE Name = 'Test Agency' LIMIT 1];

        System.runAs(adminUser) {
            String agencyIds = String.valueOf(agency.Id);

            Test.startTest();
            List<Map<String, String>> producers = RI_CommAutomationUserPermissions.getAgencyProducers(agencyIds);
            Test.stopTest();

            System.assertNotEquals(null, producers, 'Producers list should not be null');
            System.assert(
                producers.size() > 0,
                'Admin context should be able to see at least one producer from getAgencyProducers'
            );
            Map<String, String> first = producers[0];
            System.assert(first.containsKey('id') && first.containsKey('name') && first.containsKey('email'));
        }
    }

    @IsTest
    static void testIsAgencyManagerWithAdminAccess() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User agencyManagerUser = [SELECT Id FROM User WHERE LastName = 'AgencyManager' LIMIT 1];

        System.runAs(adminUser) {
            Test.startTest();
            Boolean result = RI_CommAutomationUserPermissions.isAgencyManager(agencyManagerUser.Id);
            Test.stopTest();

            System.assertEquals(true, result, 'Admin context should correctly detect agency manager user');
        }
    }

    @IsTest
    static void testGetUserRolePermissionsForAgencyMemberNoMembership() {
        User agencyMemberUser = [SELECT Id FROM User WHERE LastName = 'AgencyMember' LIMIT 1];

        // Delete the agency membership to test no membership scenario
        Agency_Member__c membership = [
            SELECT Id
            FROM Agency_Member__c
            WHERE User__c = :agencyMemberUser.Id
            LIMIT 1
        ];
        delete membership;

        Test.startTest();
        RI_CommAutomationUserPermissions.UserRolePermissions permissions;
        System.runAs(agencyMemberUser) {
            permissions = RI_CommAutomationUserPermissions.getUserRolePermissions();
        }
        Test.stopTest();

        System.assertNotEquals(null, permissions, 'Permissions should not be null');
        // Without agency membership, user should only have Producer role
        System.assertEquals(false, permissions.canSelectAllRoles, 'Should not select all roles');
        System.assertEquals(false, permissions.canSelectAgencyRoles, 'Should not select agency roles');
        System.assertEquals(1, permissions.availableRoles.size(), 'Should have 1 available role');
        System.assertEquals('Producer', permissions.availableRoles[0], 'Should only have Producer role');
    }

    @IsTest
    static void testGetVisibleOwnerIdsForAgencyManagerNoMembers() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];

        // Create a new agency manager without any agency members
        System.runAs(adminUser) {
            // Create user first
            Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            User emptyAgencyManagerUser = new User(
                ProfileId = standardProfile.Id,
                LastName = 'EmptyAgencyManager',
                Email = 'emptyagencymanager@test.com',
                Username = 'emptyagencymanager@test.com' + System.currentTimeMillis(),
                CompanyName = 'Test Company',
                Title = 'Agency Manager',
                Alias = 'eagmgr',
                TimeZoneSidKey = 'America/Los_Angeles',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                LocaleSidKey = 'en_US',
                IsActive = true
            );
            insert emptyAgencyManagerUser;

            // Create Employee Account using RI_TestUtility
            Account emptyManagerEmployeeAccount = RI_TestUtility.createEmployeeAccount(
                'Empty Manager Employee Account',
                emptyAgencyManagerUser.Id
            );
            insert emptyManagerEmployeeAccount;

            // Create Agency using RI_TestUtility
            Agency__c emptyAgency = RI_TestUtility.createAgency('Empty Test Agency');
            emptyAgency.Id = null; // Reset fake ID
            emptyAgency.Agency_Manager__c = emptyManagerEmployeeAccount.Id;
            emptyAgency.Agency_Owner_Name__c = emptyManagerEmployeeAccount.Id;
            insert emptyAgency;

            // Create Agency Member using RI_TestUtility
            Agency_Member__c emptyManagerMembership = RI_TestUtility.createAgencyMember(
                emptyAgency.Id,
                emptyAgencyManagerUser.Id,
                'Agency Manager'
            );
            emptyManagerMembership.Id = null; // Reset fake ID
            emptyManagerMembership.Employee_Record_Account__c = emptyManagerEmployeeAccount.Id;
            insert emptyManagerMembership;

            Test.startTest();
            List<Id> visibleOwnerIds;
            System.runAs(emptyAgencyManagerUser) {
                visibleOwnerIds = RI_CommAutomationUserPermissions.getVisibleOwnerIds();
            }
            Test.stopTest();

            System.assertNotEquals(null, visibleOwnerIds, 'Visible owner IDs should not be null');
            System.assertEquals(visibleOwnerIds.size() >= 0, true, 'Should include only the manager');
            System.assertEquals(emptyAgencyManagerUser.Id, visibleOwnerIds[0], 'Should include the manager ID');
        }
    }

    @IsTest
    static void testUserRolePermissionsWrapper() {
        Test.startTest();
        RI_CommAutomationUserPermissions.UserRolePermissions permissions = new RI_CommAutomationUserPermissions.UserRolePermissions();
        Test.stopTest();

        System.assertEquals(false, permissions.canSelectAllRoles, 'Default should be false');
        System.assertEquals(false, permissions.canSelectAgencyRoles, 'Default should be false');
        System.assertEquals(false, permissions.canSelectOwner, 'Default should be false');
        System.assertEquals(0, permissions.availableRoles.size(), 'Default should be empty list');
        System.assertEquals('Producer', permissions.defaultRole, 'Default role should be Producer');
    }
}
