/**
 * @description Unit tests for RI_NbPremiumGoalService and RI_RenewalRateGoalService.
 *              Both services share the same data setup (agency member + Goal__c hierarchy)
 *              and delegate member resolution to RI_GoalSettingController.resolveProducerMemberIds.
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
@IsTest
private class RI_GoalIndicatorServices_TEST {
    @TestSetup
    static void setupTestData() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

            // Manager user
            User managerUser = RI_TestUtility.createUser('Indicator', 'Manager', stdProfile.Id);
            managerUser.Id = null;
            managerUser.Username = 'indicator.manager@renegadeinsurance.com';
            managerUser.Email = 'indicator.manager@renegadeinsurance.com';
            managerUser.Alias = 'indmgr';
            insert managerUser;

            // Producer user
            User producerUser = RI_TestUtility.createUser('Indicator', 'Producer', stdProfile.Id);
            producerUser.Id = null;
            producerUser.Username = 'indicator.producer@renegadeinsurance.com';
            producerUser.Email = 'indicator.producer@renegadeinsurance.com';
            producerUser.Alias = 'indprd';
            insert producerUser;

            // Lonely user (no membership) for no-member tests
            User lonelyUser = RI_TestUtility.createUser('Lonely', 'User', stdProfile.Id);
            lonelyUser.Id = null;
            lonelyUser.Username = 'lonely.goaltest@renegadeinsurance.com';
            lonelyUser.Email = 'lonely.goaltest@renegadeinsurance.com';
            lonelyUser.Alias = 'lnltst';
            insert lonelyUser;

            // Employee accounts
            Account mgrEmpAcct = RI_TestUtility.createEmployeeAccount('Ind Manager Emp', managerUser.Id);
            Account prdEmpAcct = RI_TestUtility.createEmployeeAccount('Ind Producer Emp', producerUser.Id);
            insert new List<Account>{ mgrEmpAcct, prdEmpAcct };

            // Agency
            Agency__c agency = RI_TestUtility.createAgency('Indicator Test Agency');
            agency.Id = null;
            insert agency;

            // Agency members
            Agency_Member__c mgrMember = RI_TestUtility.createAgencyMember(agency.Id, managerUser.Id, 'Agency Manager');
            mgrMember.Id = null;
            mgrMember.Employee_Record_Account__c = mgrEmpAcct.Id;
            insert mgrMember;

            Agency_Member__c prdMember = RI_TestUtility.createAgencyMember(agency.Id, producerUser.Id, 'Producer');
            prdMember.Id = null;
            prdMember.Employee_Record_Account__c = prdEmpAcct.Id;
            insert prdMember;

            // Goal with actuals for producer (current month)
            Goal__c goal = RI_TestUtility.createGoal(prdMember.Id);
            goal.Id = null;
            goal.Target_Bound_Premium__c = 100000;
            goal.Actual_Bound_Premium__c = 75000;
            goal.Target_Renewal_Rate__c = 90;
            goal.Actual_Renewal_Rate__c = 0; // triggers live fallback in renewal rate service
            goal.Target_Close_Rate__c = 30;
            goal.Actual_Close_Rate__c = 25;
            insert goal;

            // Create policies for renewal rate live fallback
            Account testAcct = RI_TestUtility.createAccount('Indicator Policy Acct');
            insert testAcct;

            Account carrierAcct = RI_TestUtility.createCarrierAccount('Test Carrier');
            insert carrierAcct;

            Id writtenPlRtId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Written_PL')
                .getRecordTypeId();

            // 4 expiring policies in current month for the agency
            List<VRNA__Policy__c> expiringPolicies = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 4; i++) {
                VRNA__Policy__c pol = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id, writtenPlRtId, Date.today().addYears(-1), Date.today()
                );
                pol.VRNA__Status__c = 'New';
                pol.VRNA__Branch__c = 'Indicator Test Agency';
                pol.VRNA__Package_Type__c = 'Monoline';
                pol.CCV_Policy__c = false;
                pol.VRNA__Primary_Producer__c = producerUser.Id;
                pol.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                pol.VRNA__Billing_Company__c = carrierAcct.Id;
                expiringPolicies.add(pol);
            }
            insert expiringPolicies;

            // 2 superseding policies (renewed)
            List<VRNA__Policy__c> supersedingPolicies = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 2; i++) {
                VRNA__Policy__c superseding = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id, writtenPlRtId, Date.today(), Date.today().addYears(1)
                );
                superseding.VRNA__Status__c = 'Renewal';
                superseding.VRNA__Branch__c = 'Indicator Test Agency';
                superseding.VRNA__Package_Type__c = 'Monoline';
                superseding.CCV_Policy__c = false;
                superseding.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                superseding.VRNA__Billing_Company__c = carrierAcct.Id;
                supersedingPolicies.add(superseding);
            }
            insert supersedingPolicies;

            // Link 2 expiring policies to their superseding counterparts
            expiringPolicies[0].VRNA__Superseded_By__c = supersedingPolicies[0].Id;
            expiringPolicies[1].VRNA__Superseded_By__c = supersedingPolicies[1].Id;
            update new List<VRNA__Policy__c>{ expiringPolicies[0], expiringPolicies[1] };
        }
    }

    // ── Helpers ─────────────────────────────────────────────────────────────

    static User getManagerUser() {
        return [SELECT Id FROM User WHERE Username = 'indicator.manager@renegadeinsurance.com' LIMIT 1];
    }

    static User getProducerUser() {
        return [SELECT Id FROM User WHERE Username = 'indicator.producer@renegadeinsurance.com' LIMIT 1];
    }

    static User getLonelyUser() {
        return [SELECT Id FROM User WHERE Username = 'lonely.goaltest@renegadeinsurance.com' LIMIT 1];
    }

    // ── NB Premium Goal Service ─────────────────────────────────────────────

    @IsTest
    static void testNbPremiumWithGoal() {
        User prd = getProducerUser();
        Test.startTest();
        RI_NbPremiumGoalService.GoalIndicatorDTO result = RI_NbPremiumGoalService.getGoalIndicator(prd.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Should have a goal');
        System.assertEquals(100000, result.targetBoundPremium, 'Target should be 100000');
        // Actual is calculated live from policies
        System.assert(result.actualBoundPremium >= 0, 'Actual should be non-negative');
        System.assert(result.daysInMonth > 0, 'daysInMonth should be positive');
        System.assertEquals(Date.today().day(), result.currentDayOfMonth, 'currentDayOfMonth should match today');
    }

    @IsTest
    static void testNbPremiumAsManager() {
        User mgr = getManagerUser();
        Test.startTest();
        RI_NbPremiumGoalService.GoalIndicatorDTO result = RI_NbPremiumGoalService.getGoalIndicator(mgr.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Manager should see aggregated goal');
        System.assertEquals(100000, result.targetBoundPremium, 'Should aggregate all member targets');
    }

    @IsTest
    static void testNbPremiumNoMembers() {
        User lonely = getLonelyUser();
        Test.startTest();
        RI_NbPremiumGoalService.GoalIndicatorDTO result = RI_NbPremiumGoalService.getGoalIndicator(lonely.Id);
        Test.stopTest();

        System.assertEquals(false, result.hasGoal, 'No membership means no goal');
        System.assertEquals(0, result.targetBoundPremium, 'Target should be 0');
        System.assertEquals(0, result.actualBoundPremium, 'Actual should be 0');
    }

    @IsTest
    static void testNbPremiumNoGoal() {
        // Create a user with membership but no Goal__c
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User noGoalUser;

        System.runAs(adminUser) {
            Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            noGoalUser = RI_TestUtility.createUser('NoGoal', 'Prod', stdProfile.Id);
            noGoalUser.Id = null;
            noGoalUser.Username = 'nogoal.prod@renegadeinsurance.com';
            noGoalUser.Email = 'nogoal.prod@renegadeinsurance.com';
            noGoalUser.Alias = 'ngprd';
            insert noGoalUser;

            Account empAcct = RI_TestUtility.createEmployeeAccount('NoGoal Emp', noGoalUser.Id);
            insert empAcct;

            Agency__c agency = RI_TestUtility.createAgency('NoGoal Agency');
            agency.Id = null;
            insert agency;

            Agency_Member__c member = RI_TestUtility.createAgencyMember(agency.Id, noGoalUser.Id, 'Producer');
            member.Id = null;
            member.Employee_Record_Account__c = empAcct.Id;
            insert member;
        }

        Test.startTest();
        RI_NbPremiumGoalService.GoalIndicatorDTO result = RI_NbPremiumGoalService.getGoalIndicator(noGoalUser.Id);
        Test.stopTest();

        System.assertEquals(false, result.hasGoal, 'Should have no goal when no Goal__c exists');
    }

    // ── Renewal Rate Goal Service ───────────────────────────────────────────

    @IsTest
    static void testRenewalRateAlwaysLive() {
        // Even when Actual_Renewal_Rate__c is set on Goal__c, the service should calculate live
        User prd = getProducerUser();
        Agency_Member__c prdMember = [
            SELECT Id FROM Agency_Member__c
            WHERE User__c = :prd.Id AND Agency_Member_Role__c = 'Producer' LIMIT 1
        ];
        Goal__c goal = [
            SELECT Id FROM Goal__c
            WHERE Agency_Member__c = :prdMember.Id
              AND CALENDAR_YEAR(Goal_Date__c) = :Date.today().year()
              AND CALENDAR_MONTH(Goal_Date__c) = :Date.today().month()
            LIMIT 1
        ];
        goal.Actual_Renewal_Rate__c = 85;
        update goal;

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(prd.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Should have a goal');
        System.assertEquals(90, result.targetRenewalRate, 'Target should be 90');
        // Live calculation: 2 renewed / 4 total = 50% — ignores pre-calculated 85
        System.assertEquals(50.0, result.actualRenewalRate, 'Should always calculate live (2/4 = 50%)');
    }

    @IsTest
    static void testRenewalRateLiveFallback() {
        User prd = getProducerUser();

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(prd.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Should have a goal');
        System.assertEquals(90, result.targetRenewalRate, 'Target should be 90');
        // Live calculation: 2 renewed / 4 total = 50%
        System.assertEquals(50.0, result.actualRenewalRate, 'Live fallback should calculate 50% (2/4)');
    }

    @IsTest
    static void testRenewalRateAsManager() {
        // Manager should aggregate across all producers in their agency, not just the first one
        User mgr = getManagerUser();

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(mgr.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Manager should see aggregated goal');
        System.assertEquals(90, result.targetRenewalRate, 'Target should be 90');
        // 2 renewed / 4 expiring across all agency producers = 50%
        System.assertEquals(50.0, result.actualRenewalRate, 'Manager should aggregate: 2/4 = 50%');
    }

    @IsTest
    static void testRenewalRateNoGoal() {
        User lonely = getLonelyUser();

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(lonely.Id);
        Test.stopTest();

        System.assertEquals(false, result.hasGoal, 'No membership means no goal');
    }

    @IsTest
    static void testRenewalRateZeroExpiring() {
        // Create a user + agency with a goal but no expiring policies and Actual_Renewal_Rate__c = 0
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User zeroUser;

        System.runAs(adminUser) {
            Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            zeroUser = RI_TestUtility.createUser('Zero', 'Expiring', stdProfile.Id);
            zeroUser.Id = null;
            zeroUser.Username = 'zero.expiring@renegadeinsurance.com';
            zeroUser.Email = 'zero.expiring@renegadeinsurance.com';
            zeroUser.Alias = 'zroexp';
            insert zeroUser;

            Account empAcct = RI_TestUtility.createEmployeeAccount('Zero Emp', zeroUser.Id);
            insert empAcct;

            Agency__c agency = RI_TestUtility.createAgency('Zero Expiring Agency');
            agency.Id = null;
            insert agency;

            Agency_Member__c member = RI_TestUtility.createAgencyMember(agency.Id, zeroUser.Id, 'Producer');
            member.Id = null;
            member.Employee_Record_Account__c = empAcct.Id;
            insert member;

            Goal__c goal = RI_TestUtility.createGoal(member.Id);
            goal.Id = null;
            goal.Target_Renewal_Rate__c = 85;
            goal.Actual_Renewal_Rate__c = 0;
            insert goal;
        }

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(zeroUser.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Should have a goal');
        System.assertEquals(0, result.actualRenewalRate, 'Zero expiring policies should yield 0% renewal rate');
    }
}
