/**
 * @description Unit tests for RI_GoalSettingController — covers getUserInfo, getAgencyMembers,
 *              resolveProducerMemberIds, saveGoals, and getDashboardData for both Agency Manager
 *              and Producer contexts.
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
@IsTest
private class RI_GoalSettingController_TEST {
    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            // Create standard users for manager and producers
            Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

            User managerUser = RI_TestUtility.createUser('Manager', 'User', stdProfile.Id);
            managerUser.Id = null;
            managerUser.Username = 'manager.goaltest@renegadeinsurance.com';
            managerUser.Email = 'manager.goaltest@renegadeinsurance.com';
            managerUser.Alias = 'mgrtst';
            insert managerUser;

            User producerUser1 = RI_TestUtility.createUser('Producer', 'One', stdProfile.Id);
            producerUser1.Id = null;
            producerUser1.Username = 'producer1.goaltest@renegadeinsurance.com';
            producerUser1.Email = 'producer1.goaltest@renegadeinsurance.com';
            producerUser1.Alias = 'prd1ts';
            insert producerUser1;

            User producerUser2 = RI_TestUtility.createUser('Producer', 'Two', stdProfile.Id);
            producerUser2.Id = null;
            producerUser2.Username = 'producer2.goaltest@renegadeinsurance.com';
            producerUser2.Email = 'producer2.goaltest@renegadeinsurance.com';
            producerUser2.Alias = 'prd2ts';
            insert producerUser2;

            // Create employee accounts (required for active membership filter)
            Account mgrEmpAcct = RI_TestUtility.createEmployeeAccount('Manager Emp', managerUser.Id);
            Account prd1EmpAcct = RI_TestUtility.createEmployeeAccount('Producer1 Emp', producerUser1.Id);
            Account prd2EmpAcct = RI_TestUtility.createEmployeeAccount('Producer2 Emp', producerUser2.Id);
            insert new List<Account>{ mgrEmpAcct, prd1EmpAcct, prd2EmpAcct };

            // Create agency
            Agency__c agency = RI_TestUtility.createAgency('Test Goal Agency');
            agency.Id = null;
            insert agency;

            // Create agency members with employee account links
            Agency_Member__c mgrMember = RI_TestUtility.createAgencyMember(agency.Id, managerUser.Id, 'Agency Manager');
            mgrMember.Id = null;
            mgrMember.Employee_Record_Account__c = mgrEmpAcct.Id;
            insert mgrMember;

            Agency_Member__c prd1Member = RI_TestUtility.createAgencyMember(agency.Id, producerUser1.Id, 'Producer');
            prd1Member.Id = null;
            prd1Member.Employee_Record_Account__c = prd1EmpAcct.Id;
            insert prd1Member;

            Agency_Member__c prd2Member = RI_TestUtility.createAgencyMember(agency.Id, producerUser2.Id, 'Producer');
            prd2Member.Id = null;
            prd2Member.Employee_Record_Account__c = prd2EmpAcct.Id;
            insert prd2Member;

            // Create goals for current month
            Goal__c goal1 = RI_TestUtility.createGoal(prd1Member.Id);
            goal1.Id = null;
            goal1.Target_Bound_Premium__c = 50000;
            goal1.Target_Renewal_Rate__c = 85;
            goal1.Target_Close_Rate__c = 30;
            goal1.Actual_Bound_Premium__c = 60000;
            goal1.Actual_Renewal_Rate__c = 80;
            goal1.Actual_Close_Rate__c = 25;
            insert goal1;

            Goal__c goal2 = RI_TestUtility.createGoal(prd2Member.Id);
            goal2.Id = null;
            goal2.Target_Bound_Premium__c = 40000;
            goal2.Target_Renewal_Rate__c = 90;
            goal2.Target_Close_Rate__c = 20;
            insert goal2;
        }
    }

    // ── Helper queries ──────────────────────────────────────────────────────

    static User getManagerUser() {
        return [SELECT Id FROM User WHERE Username = 'manager.goaltest@renegadeinsurance.com' LIMIT 1];
    }

    static User getProducerUser1() {
        return [SELECT Id FROM User WHERE Username = 'producer1.goaltest@renegadeinsurance.com' LIMIT 1];
    }

    static User getProducerUser2() {
        return [SELECT Id FROM User WHERE Username = 'producer2.goaltest@renegadeinsurance.com' LIMIT 1];
    }

    static User getAdminUser() {
        return [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    // ── resolveProducerMemberIds ────────────────────────────────────────────

    @IsTest
    static void testResolveProducerMemberIdsAsManager() {
        User mgr = getManagerUser();
        Test.startTest();
        Set<Id> memberIds = RI_GoalSettingController.resolveProducerMemberIds(mgr.Id);
        Test.stopTest();

        // Returns all active members in managed agencies (manager + 2 producers = 3)
        System.assertEquals(3, memberIds.size(), 'Manager should resolve all active member IDs in managed agencies');
    }

    @IsTest
    static void testResolveProducerMemberIdsAsProducer() {
        User prd = getProducerUser1();
        Test.startTest();
        Set<Id> memberIds = RI_GoalSettingController.resolveProducerMemberIds(prd.Id);
        Test.stopTest();

        System.assertEquals(1, memberIds.size(), 'Producer should resolve own membership only');
    }

    @IsTest
    static void testResolveProducerMemberIdsNoMembership() {
        User admin = getAdminUser();
        Test.startTest();
        Set<Id> memberIds = RI_GoalSettingController.resolveProducerMemberIds(admin.Id);
        Test.stopTest();

        System.assertEquals(0, memberIds.size(), 'User with no membership should return empty set');
    }

    // ── getUserInfo ─────────────────────────────────────────────────────────

    @IsTest
    static void testGetUserInfoAgencyManager() {
        User mgr = getManagerUser();
        Test.startTest();
        RI_GoalSettingDTO.UserInfoDTO result = RI_GoalSettingController.getUserInfo(mgr.Id);
        Test.stopTest();

        System.assertEquals(true, result.isAdmin, 'Agency Manager should be admin');
        System.assertNotEquals(null, result.agencyId, 'Agency ID should be populated');
        System.assertEquals('Test Goal Agency', result.agencyName, 'Agency name should match');
    }

    @IsTest
    static void testGetUserInfoSysAdmin() {
        User admin = getAdminUser();
        Test.startTest();
        RI_GoalSettingDTO.UserInfoDTO result = RI_GoalSettingController.getUserInfo(admin.Id);
        Test.stopTest();

        System.assertEquals(true, result.isAdmin, 'System Administrator should be admin via fallback');
    }

    @IsTest
    static void testGetUserInfoStandardUser() {
        User prd = getProducerUser1();
        Test.startTest();
        RI_GoalSettingDTO.UserInfoDTO result = RI_GoalSettingController.getUserInfo(prd.Id);
        Test.stopTest();

        System.assertEquals(false, result.isAdmin, 'Standard producer should not be admin');
    }

    // ── getAgencyMembers ────────────────────────────────────────────────────

    @IsTest
    static void testGetAgencyMembersAsManager() {
        User mgr = getManagerUser();
        Test.startTest();
        List<RI_GoalSettingDTO.AgencyMemberDTO> members = RI_GoalSettingController.getAgencyMembers(mgr.Id);
        Test.stopTest();

        System.assertEquals(3, members.size(), 'Manager should see own record + 2 producer members');
    }

    @IsTest
    static void testGetAgencyMembersAsProducer() {
        User prd = getProducerUser1();
        Test.startTest();
        List<RI_GoalSettingDTO.AgencyMemberDTO> members = RI_GoalSettingController.getAgencyMembers(prd.Id);
        Test.stopTest();

        System.assert(members.size() > 0, 'Producer should see agency members');
    }

    // ── saveGoals ───────────────────────────────────────────────────────────

    @IsTest
    static void testSaveGoalsInsert() {
        Agency_Member__c prd1Member = [
            SELECT Id
            FROM Agency_Member__c
            WHERE User__c = :getProducerUser1().Id AND Agency_Member_Role__c = 'Producer'
            LIMIT 1
        ];

        // Use a future month so no existing goal conflicts
        Date futureDate = Date.today().addMonths(2).toStartOfMonth();
        String goalsJson = JSON.serialize(
            new List<Map<String, Object>>{
                new Map<String, Object>{
                    'agencyMemberId' => prd1Member.Id,
                    'goalDate' => String.valueOf(futureDate),
                    'targetBoundPremium' => 80000,
                    'targetCloseRate' => 40
                }
            }
        );

        Test.startTest();
        RI_GoalSettingController.saveGoals(goalsJson, false);
        Test.stopTest();

        List<Goal__c> goals = [
            SELECT Target_Bound_Premium__c, Target_Close_Rate__c
            FROM Goal__c
            WHERE
                Agency_Member__c = :prd1Member.Id
                AND CALENDAR_YEAR(Goal_Date__c) = :futureDate.year()
                AND CALENDAR_MONTH(Goal_Date__c) = :futureDate.month()
        ];
        System.assertEquals(1, goals.size(), 'Should have inserted 1 new goal');
        System.assertEquals(80000, goals[0].Target_Bound_Premium__c, 'Target premium should match');
        System.assertEquals(40, goals[0].Target_Close_Rate__c, 'Target close rate should match');
    }

    @IsTest
    static void testSaveGoalsUpdate() {
        Agency_Member__c prd1Member = [
            SELECT Id
            FROM Agency_Member__c
            WHERE User__c = :getProducerUser1().Id AND Agency_Member_Role__c = 'Producer'
            LIMIT 1
        ];

        Date today = Date.today();
        String goalsJson = JSON.serialize(
            new List<Map<String, Object>>{
                new Map<String, Object>{
                    'agencyMemberId' => prd1Member.Id,
                    'goalDate' => String.valueOf(today.toStartOfMonth()),
                    'targetBoundPremium' => 99000,
                    'targetCloseRate' => 45
                }
            }
        );

        Test.startTest();
        RI_GoalSettingController.saveGoals(goalsJson, false);
        Test.stopTest();

        Goal__c updated = [
            SELECT Target_Bound_Premium__c, Target_Close_Rate__c
            FROM Goal__c
            WHERE
                Agency_Member__c = :prd1Member.Id
                AND CALENDAR_YEAR(Goal_Date__c) = :today.year()
                AND CALENDAR_MONTH(Goal_Date__c) = :today.month()
            LIMIT 1
        ];
        System.assertEquals(99000, updated.Target_Bound_Premium__c, 'Should have updated target premium');
        System.assertEquals(45, updated.Target_Close_Rate__c, 'Should have updated target close rate');
    }

    @IsTest
    static void testSaveGoalsInvalidData() {
        String goalsJson = JSON.serialize(
            new List<Map<String, Object>>{
                new Map<String, Object>{
                    'agencyMemberId' => '',
                    'goalDate' => '2026-03-01',
                    'targetBoundPremium' => 70000,
                    'targetCloseRate' => 30
                }
            }
        );

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            RI_GoalSettingController.saveGoals(goalsJson, false);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should throw AuraHandledException for blank agencyMemberId');
    }

    // ── getDashboardData ────────────────────────────────────────────────────

    @IsTest
    static void testGetDashboardDataAsManager() {
        User mgr = getManagerUser();
        Date today = Date.today();

        Test.startTest();
        RI_GoalSettingDTO.DashboardDTO dash = RI_GoalSettingController.getDashboardData(
            mgr.Id,
            today.year(),
            today.month()
        );
        Test.stopTest();

        System.assertEquals(3, dash.rows.size(), 'Manager dashboard should have own row + 2 producer rows');
        System.assert(dash.daysInMonth > 0, 'daysInMonth should be positive');
        System.assert(dash.totalTargetBoundPremium > 0, 'totalTargetBoundPremium should be positive');

        // Verify status assignment
        Integer onTrack = 0;
        Integer behind = 0;
        Integer notSet = 0;
        for (RI_GoalSettingDTO.ProducerRowDTO row : dash.rows) {
            if (row.status == 'on_track') {
                onTrack++;
            } else if (row.status == 'behind') {
                behind++;
            } else if (row.status == 'not_set') {
                notSet++;
            }
        }
        System.assert(onTrack + behind + notSet == 3, 'All rows should have a status');
    }

    @IsTest
    static void testGetDashboardDataAsProducer() {
        User prd = getProducerUser1();
        Date today = Date.today();

        Test.startTest();
        RI_GoalSettingDTO.DashboardDTO dash = RI_GoalSettingController.getDashboardData(
            prd.Id,
            today.year(),
            today.month()
        );
        Test.stopTest();

        System.assert(dash.rows.size() > 0, 'Producer dashboard should have rows');
    }

    @IsTest
    static void testGetDashboardDataNoAgency() {
        User admin = getAdminUser();
        Date today = Date.today();

        Test.startTest();
        RI_GoalSettingDTO.DashboardDTO dash = RI_GoalSettingController.getDashboardData(
            admin.Id,
            today.year(),
            today.month()
        );
        Test.stopTest();

        // Admin user may see all agency data
        System.assertNotEquals(null, dash.rows, 'Dashboard rows should not be null');
    }

    @IsTest
    static void testGetDashboardDataRollupTotals() {
        User mgr = getManagerUser();
        Date today = Date.today();

        Test.startTest();
        RI_GoalSettingDTO.DashboardDTO dash = RI_GoalSettingController.getDashboardData(
            mgr.Id,
            today.year(),
            today.month()
        );
        Test.stopTest();

        // totalTargetBoundPremium = 50000 + 40000 = 90000 (manager row has no goal → 0)
        System.assertEquals(
            90000,
            dash.totalTargetBoundPremium,
            'Total target premium should sum all producer targets'
        );

        // totalBoundPremium = 60000 (prd1 actual) + 0 (prd2 no actual) = 60000
        System.assertEquals(60000, dash.totalBoundPremium, 'Total actual premium should sum stored actuals');

        // overallTargetCloseRate = avg(30, 20) = 25
        System.assertEquals(25, dash.overallTargetCloseRate, 'Target close rate should be average of producer targets');

        // overallCloseRate — no policies in test org, so live query returns 0
        System.assertEquals(0, dash.overallCloseRate, 'Overall close rate should be 0 with no policies');

        // overallTargetRenewalRate — first non-zero target renewal rate found
        System.assert(dash.overallTargetRenewalRate > 0, 'Target renewal rate should be populated');

        // overallRenewalRate — no policies in test org
        System.assertEquals(0, dash.overallRenewalRate, 'Overall renewal rate should be 0 with no policies');
    }

    @IsTest
    static void testGetDashboardDataHistoricalMonth() {
        User mgr = getManagerUser();
        // Query a past month with no goals
        Date pastDate = Date.today().addMonths(-3);

        Test.startTest();
        RI_GoalSettingDTO.DashboardDTO dash = RI_GoalSettingController.getDashboardData(
            mgr.Id,
            pastDate.year(),
            pastDate.month()
        );
        Test.stopTest();

        System.assertNotEquals(null, dash.rows, 'Rows should not be null for historical month');
        System.assertEquals(0, dash.totalTargetBoundPremium, 'No goals for past month — target should be 0');
        System.assertEquals(0, dash.overallCloseRate, 'No policies for past month — close rate should be 0');
        // currentDayOfMonth should be capped to daysInMonth for past months
        System.assertEquals(
            dash.daysInMonth,
            dash.currentDayOfMonth,
            'Past month currentDayOfMonth should equal daysInMonth'
        );
    }

    @IsTest
    static void testGetDashboardDataProducerRowValues() {
        User prd = getProducerUser1();
        Date today = Date.today();

        Test.startTest();
        RI_GoalSettingDTO.DashboardDTO dash = RI_GoalSettingController.getDashboardData(
            prd.Id,
            today.year(),
            today.month()
        );
        Test.stopTest();

        // Producer's dashboard shows all agency members
        System.assert(dash.rows.size() > 0, 'Producer dashboard should have rows');

        // Find producer1's own row and verify values
        RI_GoalSettingDTO.ProducerRowDTO prd1Row = null;
        for (RI_GoalSettingDTO.ProducerRowDTO row : dash.rows) {
            if (row.targetBoundPremium == 50000) {
                prd1Row = row;
                break;
            }
        }
        System.assertNotEquals(null, prd1Row, 'Producer1 row should be present');
        System.assertEquals(60000, prd1Row.actualBoundPremium, 'Actual premium should match stored value');
        System.assertEquals('on_track', prd1Row.status, 'Producer1 actual >= target so should be on_track');
    }

    // ── resolveAllMemberIds ──────────────────────────────────────────────────

    @IsTest
    static void testResolveAllMemberIdsAsManager() {
        User mgr = getManagerUser();
        Test.startTest();
        Set<Id> memberIds = RI_GoalSettingController.resolveAllMemberIds(mgr.Id);
        Test.stopTest();

        // Manager sees own membership + 2 producer memberships = 3
        System.assertEquals(3, memberIds.size(), 'Manager should resolve all 3 agency member IDs');
    }

    @IsTest
    static void testResolveAllMemberIdsAsProducer() {
        User prd = getProducerUser1();
        Test.startTest();
        Set<Id> memberIds = RI_GoalSettingController.resolveAllMemberIds(prd.Id);
        Test.stopTest();

        // resolveAllMemberIds uses buildFilteredMembers — returns all members in the agency (3)
        System.assertEquals(3, memberIds.size(), 'Producer resolveAllMemberIds returns all agency members');
    }

    @IsTest
    static void testResolveAllMemberIdsNoMembership() {
        User admin = getAdminUser();
        Test.startTest();
        Set<Id> memberIds = RI_GoalSettingController.resolveAllMemberIds(admin.Id);
        Test.stopTest();

        // Sys admin with no agency membership → resolves all agencies
        System.assertNotEquals(null, memberIds, 'Should return a non-null set');
    }

    // ── saveRenewalGoal ──────────────────────────────────────────────────────

    @IsTest
    static void testSaveRenewalGoalInsert() {
        User mgr = getManagerUser();
        // Use a future month with no existing goals
        Date futureDate = Date.today().addMonths(3);

        Test.startTest();
        RI_GoalSettingController.saveRenewalGoal(mgr.Id, futureDate.year(), futureDate.month(), 88);
        Test.stopTest();

        Agency_Member__c prd1Member = [
            SELECT Id
            FROM Agency_Member__c
            WHERE User__c = :getProducerUser1().Id AND Agency_Member_Role__c = 'Producer'
            LIMIT 1
        ];
        List<Goal__c> goals = [
            SELECT Target_Renewal_Rate__c
            FROM Goal__c
            WHERE
                Agency_Member__c = :prd1Member.Id
                AND CALENDAR_YEAR(Goal_Date__c) = :futureDate.year()
                AND CALENDAR_MONTH(Goal_Date__c) = :futureDate.month()
        ];
        System.assertEquals(1, goals.size(), 'Should have inserted a goal for the producer');
        System.assertEquals(88, goals[0].Target_Renewal_Rate__c, 'Renewal rate should match the saved value');
    }

    @IsTest
    static void testSaveRenewalGoalUpdate() {
        User mgr = getManagerUser();
        Date today = Date.today();

        Test.startTest();
        RI_GoalSettingController.saveRenewalGoal(mgr.Id, today.year(), today.month(), 92);
        Test.stopTest();

        Agency_Member__c prd1Member = [
            SELECT Id
            FROM Agency_Member__c
            WHERE User__c = :getProducerUser1().Id AND Agency_Member_Role__c = 'Producer'
            LIMIT 1
        ];
        Goal__c goal = [
            SELECT Target_Renewal_Rate__c
            FROM Goal__c
            WHERE
                Agency_Member__c = :prd1Member.Id
                AND CALENDAR_YEAR(Goal_Date__c) = :today.year()
                AND CALENDAR_MONTH(Goal_Date__c) = :today.month()
            LIMIT 1
        ];
        System.assertEquals(92, goal.Target_Renewal_Rate__c, 'Existing goal should have updated renewal rate');
    }

    @IsTest
    static void testSaveRenewalGoalInvalidRateTooHigh() {
        User mgr = getManagerUser();
        Date today = Date.today();

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            RI_GoalSettingController.saveRenewalGoal(mgr.Id, today.year(), today.month(), 150);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should throw AuraHandledException for rate > 100');
    }

    @IsTest
    static void testSaveRenewalGoalInvalidRateNegative() {
        User mgr = getManagerUser();
        Date today = Date.today();

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            RI_GoalSettingController.saveRenewalGoal(mgr.Id, today.year(), today.month(), -5);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should throw AuraHandledException for negative rate');
    }

    @IsTest
    static void testSaveRenewalGoalNoManagedAgency() {
        User prd = getProducerUser1();
        Date today = Date.today();

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            RI_GoalSettingController.saveRenewalGoal(prd.Id, today.year(), today.month(), 85);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Producer with no managed agencies should throw AuraHandledException');
    }

    // ── saveGoals edge cases ─────────────────────────────────────────────────

    @IsTest
    static void testSaveGoalsBlankGoalDate() {
        Agency_Member__c prd1Member = [
            SELECT Id
            FROM Agency_Member__c
            WHERE User__c = :getProducerUser1().Id AND Agency_Member_Role__c = 'Producer'
            LIMIT 1
        ];

        String goalsJson = JSON.serialize(
            new List<Map<String, Object>>{
                new Map<String, Object>{
                    'agencyMemberId' => prd1Member.Id,
                    'goalDate' => '',
                    'targetBoundPremium' => 70000,
                    'targetCloseRate' => 30
                }
            }
        );

        Test.startTest();
        Boolean exceptionThrown = false;
        try {
            RI_GoalSettingController.saveGoals(goalsJson, false);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assert(exceptionThrown, 'Should throw AuraHandledException for blank goalDate');
    }
}
