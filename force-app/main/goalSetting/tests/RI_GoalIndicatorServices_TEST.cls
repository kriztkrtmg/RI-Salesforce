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
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today().addYears(-1),
                    Date.today()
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
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today(),
                    Date.today().addYears(1)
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
    static void testRenewalRateProducer() {
        // Service returns hasGoal + targetRenewalRate only — actualRenewalRate is always 0
        // because actual rate is computed in the LWC from pipeline counter data
        User prd = getProducerUser();

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(prd.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Should have a goal');
        System.assertEquals(90, result.targetRenewalRate, 'Target should be 90');
        System.assertEquals(0, result.actualRenewalRate, 'Actual is always 0 — computed in LWC from pipeline counts');
    }

    @IsTest
    static void testRenewalRateAsManager() {
        User mgr = getManagerUser();

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(mgr.Id);
        Test.stopTest();

        System.assertEquals(true, result.hasGoal, 'Manager should see goal');
        System.assertEquals(90, result.targetRenewalRate, 'Target should be 90');
        System.assertEquals(0, result.actualRenewalRate, 'Actual is always 0 — computed in LWC from pipeline counts');
    }

    @IsTest
    static void testRenewalRateNoGoal() {
        User lonely = getLonelyUser();

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(
            lonely.Id
        );
        Test.stopTest();

        System.assertEquals(false, result.hasGoal, 'No membership means no goal');
        System.assertEquals(0, result.targetRenewalRate, 'Target should be 0 when no goal');
        System.assertEquals(0, result.actualRenewalRate, 'Actual should be 0 when no goal');
    }

    @IsTest
    static void testRenewalRateNoMembers() {
        // User with membership but no Goal__c for current month → hasGoal false
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        User noGoalUser;

        System.runAs(adminUser) {
            Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
            noGoalUser = RI_TestUtility.createUser('RRNoGoal', 'User', stdProfile.Id);
            noGoalUser.Id = null;
            noGoalUser.Username = 'rr.nogoal@renegadeinsurance.com';
            noGoalUser.Email = 'rr.nogoal@renegadeinsurance.com';
            noGoalUser.Alias = 'rrng';
            insert noGoalUser;

            Account empAcct = RI_TestUtility.createEmployeeAccount('RR NoGoal Emp', noGoalUser.Id);
            insert empAcct;

            Agency__c agency = RI_TestUtility.createAgency('RR NoGoal Agency');
            agency.Id = null;
            insert agency;

            Agency_Member__c member = RI_TestUtility.createAgencyMember(agency.Id, noGoalUser.Id, 'Producer');
            member.Id = null;
            member.Employee_Record_Account__c = empAcct.Id;
            insert member;
            // No Goal__c inserted
        }

        Test.startTest();
        RI_RenewalRateGoalService.GoalIndicatorDTO result = RI_RenewalRateGoalService.getRenewalRateIndicator(
            noGoalUser.Id
        );
        Test.stopTest();

        System.assertEquals(false, result.hasGoal, 'No Goal__c record means hasGoal is false');
        System.assertEquals(0, result.targetRenewalRate, 'Target should be 0 when no Goal__c exists');
    }
}
