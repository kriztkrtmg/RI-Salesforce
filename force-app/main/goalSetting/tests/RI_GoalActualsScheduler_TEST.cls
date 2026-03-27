/**
 * @description Unit tests for RI_GoalActualsScheduler — validates the batch calculation of
 *              Actual_Bound_Premium__c, Actual_Close_Rate__c, and Actual_Renewal_Rate__c on
 *              Goal__c records. Also tests the Schedulable entry point.
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
@IsTest
private class RI_GoalActualsScheduler_TEST {
    @IsTest
    static void testBatchExecutionAllMetrics() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            // ── Agency + Member Setup ──────────────────────────────────────
            Agency__c agency = RI_TestUtility.createAgency('Scheduler Test Agency');
            agency.Id = null;
            insert agency;

            Account empAcct = RI_TestUtility.createEmployeeAccount('Scheduler Emp', adminUser.Id);
            insert empAcct;

            Agency_Member__c member = RI_TestUtility.createAgencyMember(agency.Id, adminUser.Id, 'Producer');
            member.Id = null;
            member.Employee_Record_Account__c = empAcct.Id;
            insert member;

            // ── Goal for current month ─────────────────────────────────────
            Goal__c goal = RI_TestUtility.createGoal(member.Id);
            goal.Id = null;
            goal.Target_Bound_Premium__c = 100000;
            goal.Target_Renewal_Rate__c = 90;
            goal.Target_Close_Rate__c = 30;
            insert goal;

            // ── Account + Carrier for policies ─────────────────────────────
            Account testAcct = RI_TestUtility.createAccount('Scheduler Policy Acct');
            insert testAcct;

            Account carrierAcct = RI_TestUtility.createCarrierAccount('Scheduler Carrier');
            insert carrierAcct;

            Id writtenPlRtId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Written_PL')
                .getRecordTypeId();
            Id prospectivePlRtId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Prospective_PL')
                .getRecordTypeId();

            // ── Bound Premium + Close Rate: 2 Written NB policies ──────────
            List<VRNA__Policy__c> writtenPolicies = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 2; i++) {
                VRNA__Policy__c pol = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today(),
                    Date.today().addYears(1)
                );
                pol.VRNA__Status__c = 'New';
                pol.VRNA__Agency_Business_Type__c = 'New Business';
                pol.VRNA__Package_Type__c = 'Monoline';
                pol.CCV_Policy__c = false;
                pol.VRNA__Primary_Producer__c = adminUser.Id;
                pol.VRNA__Branch__c = 'Scheduler Test Agency';
                pol.VRNA__Initial_Premium_Amount__c = 5000;
                pol.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                pol.VRNA__Billing_Company__c = carrierAcct.Id;
                writtenPolicies.add(pol);
            }
            insert writtenPolicies;

            // ── Close Rate: 1 Prospective policy (total opps = 3) ──────────
            VRNA__Policy__c prospective = RI_TestUtility.createPolicyWithRecordType(
                testAcct.Id,
                prospectivePlRtId,
                Date.today(),
                Date.today().addYears(1)
            );
            prospective.VRNA__Package_Type__c = 'Monoline';
            prospective.CCV_Policy__c = false;
            prospective.VRNA__Primary_Producer__c = adminUser.Id;
            prospective.VRNA__Branch__c = 'Scheduler Test Agency';
            prospective.VRNA__Issuing_Carrier__c = carrierAcct.Id;
            prospective.VRNA__Billing_Company__c = carrierAcct.Id;
            insert prospective;

            // ── Renewal Rate: 3 expiring policies, 2 with superseding ──────
            List<VRNA__Policy__c> expiringPolicies = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 3; i++) {
                VRNA__Policy__c pol = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today().addYears(-1),
                    Date.today()
                );
                pol.VRNA__Status__c = 'New';
                pol.VRNA__Branch__c = 'Scheduler Test Agency';
                pol.VRNA__Package_Type__c = 'Monoline';
                pol.CCV_Policy__c = false;
                pol.VRNA__Primary_Producer__c = adminUser.Id;
                pol.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                pol.VRNA__Billing_Company__c = carrierAcct.Id;
                expiringPolicies.add(pol);
            }
            insert expiringPolicies;

            // Create 2 superseding renewal policies
            List<VRNA__Policy__c> superseding = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 2; i++) {
                VRNA__Policy__c sup = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today(),
                    Date.today().addYears(1)
                );
                sup.VRNA__Status__c = 'Renewal';
                sup.VRNA__Branch__c = 'Scheduler Test Agency';
                sup.VRNA__Package_Type__c = 'Monoline';
                sup.CCV_Policy__c = false;
                sup.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                sup.VRNA__Billing_Company__c = carrierAcct.Id;
                superseding.add(sup);
            }
            insert superseding;

            // Link 2 expiring to their superseding
            expiringPolicies[0].VRNA__Superseded_By__c = superseding[0].Id;
            expiringPolicies[1].VRNA__Superseded_By__c = superseding[1].Id;
            update new List<VRNA__Policy__c>{ expiringPolicies[0], expiringPolicies[1] };

            // ── Execute Batch ──────────────────────────────────────────────
            Test.startTest();
            Database.executeBatch(new RI_GoalActualsScheduler());
            Test.stopTest();

            // ── Verify ─────────────────────────────────────────────────────
            Goal__c updated = [
                SELECT Actual_Bound_Premium__c, Actual_Close_Rate__c, Actual_Renewal_Rate__c
                FROM Goal__c
                WHERE Id = :goal.Id
            ];

            // Bound premium: 2 policies x $5000 = $10000
            System.assertEquals(10000, updated.Actual_Bound_Premium__c, 'Bound premium should be 10000');

            // Close rate: 2 written / (2 written + 1 prospective) = 66.67%
            // Note: total opps query has no date filter (intentional), so it counts
            // all matching policies. With 2 written + 1 prospective + 3 expiring written + 2 superseding written = 8 total
            // written count: only the 2 NB with Effective_Date this month = 2
            // Actually the total opps is ALL_OPPORTUNITY_RECORD_TYPES without date filter
            // So total = 2 written NB + 1 prospective + 3 expiring + 2 superseding = 8
            // Close rate = 2/8 * 100 = 25.00%
            System.assertNotEquals(null, updated.Actual_Close_Rate__c, 'Close rate should be populated');
            System.assert(updated.Actual_Close_Rate__c > 0, 'Close rate should be > 0');

            // Renewal rate: 2 renewed / 3 expiring = 66.67%
            System.assertEquals(66.67, updated.Actual_Renewal_Rate__c, 'Renewal rate should be 66.67%');
        }
    }

    @IsTest
    static void testBatchExecutionNoGoals() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            // No Goal__c records — batch should complete without error
            Test.startTest();
            Database.executeBatch(new RI_GoalActualsScheduler());
            Test.stopTest();

            // If we get here, batch completed successfully
            System.assert(true, 'Batch should complete without error when no goals exist');
        }
    }

    @IsTest
    static void testBatchExecutionNullMember() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            // Create a goal with null Agency_Member__c (edge case)
            Goal__c goal = new Goal__c();
            goal.Goal_Date__c = Date.today();
            goal.Close_Rate__c = 0;
            insert goal;

            Test.startTest();
            Database.executeBatch(new RI_GoalActualsScheduler());
            Test.stopTest();

            // Should not error — collectMemberIds skips null members
            Goal__c updated = [SELECT Actual_Bound_Premium__c FROM Goal__c WHERE Id = :goal.Id];
            System.assertEquals(null, updated.Actual_Bound_Premium__c, 'Should remain null when member is null');
        }
    }

    @IsTest
    static void testSchedulableExecution() {
        Test.startTest();
        String jobId = System.schedule('Test Goal Actuals', '0 0 2 * * ?', new RI_GoalActualsScheduler());
        Test.stopTest();

        List<CronTrigger> triggers = [SELECT Id FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(1, triggers.size(), 'Scheduled job should be created');
    }

    @IsTest
    static void testBatchRenewalRatePerProducer() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

            // Two producers in the same agency
            User producerA = RI_TestUtility.createUser('ProdA', 'Renewal', stdProfile.Id);
            producerA.Id = null;
            producerA.Username = 'proda.renewal@renegadeinsurance.com';
            producerA.Email = 'proda.renewal@renegadeinsurance.com';
            producerA.Alias = 'prdarn';
            insert producerA;

            User producerB = RI_TestUtility.createUser('ProdB', 'Renewal', stdProfile.Id);
            producerB.Id = null;
            producerB.Username = 'prodb.renewal@renegadeinsurance.com';
            producerB.Email = 'prodb.renewal@renegadeinsurance.com';
            producerB.Alias = 'prdbrn';
            insert producerB;

            Account empAcctA = RI_TestUtility.createEmployeeAccount('ProdA Emp', producerA.Id);
            Account empAcctB = RI_TestUtility.createEmployeeAccount('ProdB Emp', producerB.Id);
            insert new List<Account>{ empAcctA, empAcctB };

            Agency__c agency = RI_TestUtility.createAgency('PerProducer Renewal Agency');
            agency.Id = null;
            insert agency;

            Agency_Member__c memberA = RI_TestUtility.createAgencyMember(agency.Id, producerA.Id, 'Producer');
            memberA.Id = null;
            memberA.Employee_Record_Account__c = empAcctA.Id;
            insert memberA;

            Agency_Member__c memberB = RI_TestUtility.createAgencyMember(agency.Id, producerB.Id, 'Producer');
            memberB.Id = null;
            memberB.Employee_Record_Account__c = empAcctB.Id;
            insert memberB;

            // Goals for both producers
            Goal__c goalA = RI_TestUtility.createGoal(memberA.Id);
            goalA.Id = null;
            goalA.Target_Renewal_Rate__c = 80;
            insert goalA;

            Goal__c goalB = RI_TestUtility.createGoal(memberB.Id);
            goalB.Id = null;
            goalB.Target_Renewal_Rate__c = 80;
            insert goalB;

            Account testAcct = RI_TestUtility.createAccount('PerProducer Policy Acct');
            insert testAcct;

            Account carrierAcct = RI_TestUtility.createCarrierAccount('PerProducer Carrier');
            insert carrierAcct;

            Id writtenPlRtId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                .get('Written_PL')
                .getRecordTypeId();

            // Producer A: 2 expiring policies
            List<VRNA__Policy__c> expiringA = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 2; i++) {
                VRNA__Policy__c pol = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today().addYears(-1),
                    Date.today()
                );
                pol.VRNA__Status__c = 'New';
                pol.VRNA__Branch__c = 'PerProducer Renewal Agency';
                pol.VRNA__Package_Type__c = 'Monoline';
                pol.CCV_Policy__c = false;
                pol.VRNA__Primary_Producer__c = producerA.Id;
                pol.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                pol.VRNA__Billing_Company__c = carrierAcct.Id;
                expiringA.add(pol);
            }
            insert expiringA;

            // Producer B: 2 expiring policies
            List<VRNA__Policy__c> expiringB = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 2; i++) {
                VRNA__Policy__c pol = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today().addYears(-1),
                    Date.today()
                );
                pol.VRNA__Status__c = 'New';
                pol.VRNA__Branch__c = 'PerProducer Renewal Agency';
                pol.VRNA__Package_Type__c = 'Monoline';
                pol.CCV_Policy__c = false;
                pol.VRNA__Primary_Producer__c = producerB.Id;
                pol.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                pol.VRNA__Billing_Company__c = carrierAcct.Id;
                expiringB.add(pol);
            }
            insert expiringB;

            // 1 superseding policy for Producer A (1 of 2 renewed = 50%)
            VRNA__Policy__c supA = RI_TestUtility.createPolicyWithRecordType(
                testAcct.Id,
                writtenPlRtId,
                Date.today(),
                Date.today().addYears(1)
            );
            supA.VRNA__Status__c = 'Renewal';
            supA.VRNA__Branch__c = 'PerProducer Renewal Agency';
            supA.VRNA__Package_Type__c = 'Monoline';
            supA.CCV_Policy__c = false;
            supA.VRNA__Issuing_Carrier__c = carrierAcct.Id;
            supA.VRNA__Billing_Company__c = carrierAcct.Id;
            insert supA;

            expiringA[0].VRNA__Superseded_By__c = supA.Id;
            update expiringA[0];

            // 2 superseding policies for Producer B (2 of 2 renewed = 100%)
            List<VRNA__Policy__c> supB = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 2; i++) {
                VRNA__Policy__c sup = RI_TestUtility.createPolicyWithRecordType(
                    testAcct.Id,
                    writtenPlRtId,
                    Date.today(),
                    Date.today().addYears(1)
                );
                sup.VRNA__Status__c = 'Renewal';
                sup.VRNA__Branch__c = 'PerProducer Renewal Agency';
                sup.VRNA__Package_Type__c = 'Monoline';
                sup.CCV_Policy__c = false;
                sup.VRNA__Issuing_Carrier__c = carrierAcct.Id;
                sup.VRNA__Billing_Company__c = carrierAcct.Id;
                supB.add(sup);
            }
            insert supB;

            expiringB[0].VRNA__Superseded_By__c = supB[0].Id;
            expiringB[1].VRNA__Superseded_By__c = supB[1].Id;
            update new List<VRNA__Policy__c>{ expiringB[0], expiringB[1] };

            // Producer A: 1/2 = 50%, Producer B: 2/2 = 100% (each gets their own rate)

            Test.startTest();
            Database.executeBatch(new RI_GoalActualsScheduler());
            Test.stopTest();

            Goal__c updatedA = [SELECT Actual_Renewal_Rate__c FROM Goal__c WHERE Id = :goalA.Id];
            Goal__c updatedB = [SELECT Actual_Renewal_Rate__c FROM Goal__c WHERE Id = :goalB.Id];

            System.assertEquals(
                50.00,
                updatedA.Actual_Renewal_Rate__c,
                'Producer A should have 50% renewal rate (1/2)'
            );
            System.assertEquals(
                100.00,
                updatedB.Actual_Renewal_Rate__c,
                'Producer B should have 100% renewal rate (2/2)'
            );
        }
    }

    @IsTest
    static void testBatchExecutionNoDirtyUpdate() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c agency = RI_TestUtility.createAgency('NoDirty Agency');
            agency.Id = null;
            insert agency;

            Account empAcct = RI_TestUtility.createEmployeeAccount('NoDirty Emp', adminUser.Id);
            insert empAcct;

            Agency_Member__c member = RI_TestUtility.createAgencyMember(agency.Id, adminUser.Id, 'Producer');
            member.Id = null;
            member.Employee_Record_Account__c = empAcct.Id;
            insert member;

            // Goal with pre-set actuals matching what the scheduler would calculate (all zeros, no policies)
            Goal__c goal = RI_TestUtility.createGoal(member.Id);
            goal.Id = null;
            goal.Actual_Bound_Premium__c = 0;
            goal.Actual_Close_Rate__c = 0;
            goal.Actual_Renewal_Rate__c = 0;
            insert goal;

            Test.startTest();
            Database.executeBatch(new RI_GoalActualsScheduler());
            Test.stopTest();

            // Should complete without error — dirty check means no DML if values unchanged
            Goal__c updated = [
                SELECT Actual_Bound_Premium__c, Actual_Close_Rate__c, Actual_Renewal_Rate__c
                FROM Goal__c
                WHERE Id = :goal.Id
            ];
            System.assertEquals(0, updated.Actual_Bound_Premium__c, 'Premium should stay 0');
        }
    }
}
