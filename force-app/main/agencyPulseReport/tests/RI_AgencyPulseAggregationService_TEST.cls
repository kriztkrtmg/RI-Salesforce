/**
 * @description Test class for RI_AgencyPulseReportAggregationService.
 * Validates SUM-SAFE aggregation, ratio recalculation, weighted average,
 * retention rate, split percentages, and edge cases.
 * @author System
 * @date 2026
 */
@IsTest
@SuppressWarnings('PMD.ExcessiveParameterList,PMD.NcssMethodCount')
private class RI_AgencyPulseAggregationService_TEST {
    // ─────────────────────────────────────────────────────────────────────────
    // Test data helpers
    // ─────────────────────────────────────────────────────────────────────────

    private static Branch_Metric__c createBranchMetric(
        String branchName,
        String agencyName,
        Date snapshotDate,
        Decimal totalCustomers,
        Decimal totalPolicies,
        Decimal totalPremium,
        Decimal personalPremium,
        Decimal commercialPremium,
        Decimal truckingPremium,
        Decimal benefitsPremium,
        Decimal customerLongevity,
        Decimal retainedCustomers,
        Decimal lostCustomers
    ) {
        Branch_Metric__c rec = new Branch_Metric__c();
        rec.Branch_Name__c = branchName;
        rec.Agency__c = agencyName;
        rec.Snapshot_Date__c = snapshotDate;
        rec.Is_TestData__c = true;
        rec.Total_Customers__c = totalCustomers;
        rec.Total_Active_Policies__c = totalPolicies;
        rec.Total_Premium__c = totalPremium;
        rec.Total_Annualized_Premium__c = totalPremium;
        rec.Personal_Premium__c = personalPremium;
        rec.Commercial_Premium__c = commercialPremium;
        rec.Trucking_Premium__c = truckingPremium;
        rec.Benefits_Premium__c = benefitsPremium;
        rec.Personal_Policies_Count__c = 100;
        rec.Commercial_Policies_Count__c = 50;
        rec.Trucking_Policies_Count__c = 20;
        rec.Benefits_Policies_Count__c = 5;
        rec.Personal_Customer__c = 80;
        rec.Commercial_Customer__c = 40;
        rec.Trucking_Customer__c = 15;
        rec.Benefits_Customer__c = 3;
        rec.New_Customers_Count__c = 10;
        rec.Lost_Customers_Count__c = lostCustomers;
        rec.Retained_Customers_Count__c = retainedCustomers;
        rec.Customers_With_Email__c = 90;
        rec.New_Policies_Count__c = 15;
        rec.Renew_Policies_Count__c = 80;
        rec.Rewritten_Policies_Count__c = 5;
        rec.Cancelled_Policies__c = 12;
        rec.Customer_Longevity__c = customerLongevity;
        rec.Customer_Retention_Rate__c = 0;
        rec.Policies_Per_Customer__c = 0;
        rec.Premium_Per_Customer__c = 0;
        rec.Premium_Per_Policy__c = 0;
        rec.Daily_New_Customers__c = 2;
        rec.Daily_Lost_Customers__c = 1;
        rec.Daily_New_Policies__c = 4;
        rec.Daily_Renewed_Policies__c = 5;
        rec.Daily_Rewritten_Policies__c = 1;
        rec.Daily_Cancelled_Policies__c = 2;
        return rec;
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateSingle — multiple branches
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateSingleMultipleBranches() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Date snapDate = Date.newInstance(2026, 4, 1);

            // Branch A: 1000 customers, 1500 policies, $3M premium, longevity 3.5 years
            Branch_Metric__c branchA = createBranchMetric(
                'Branch A',
                'Test Agency',
                snapDate,
                1000,
                1500,
                3000000,
                2000000,
                800000,
                150000,
                50000,
                3.5,
                800,
                200
            );

            // Branch B: 500 customers, 600 policies, $1M premium, longevity 2.0 years
            Branch_Metric__c branchB = createBranchMetric(
                'Branch B',
                'Test Agency',
                snapDate,
                500,
                600,
                1000000,
                700000,
                250000,
                40000,
                10000,
                2.0,
                400,
                100
            );

            Test.startTest();
            Branch_Metric__c result = RI_AgencyPulseReportAggregationService.aggregateSingle(
                new List<Branch_Metric__c>{ branchA, branchB }
            );
            Test.stopTest();

            // SUM-SAFE fields
            System.assertEquals(1500, result.Total_Customers__c, 'Total Customers should be summed');
            System.assertEquals(2100, result.Total_Active_Policies__c, 'Total Policies should be summed');
            System.assertEquals(4000000, result.Total_Premium__c, 'Total Premium should be summed');
            System.assertEquals(
                4000000,
                result.Total_Annualized_Premium__c,
                'Total Annualized Premium should be summed'
            );
            System.assertEquals(2700000, result.Personal_Premium__c, 'Personal Premium should be summed');
            System.assertEquals(1050000, result.Commercial_Premium__c, 'Commercial Premium should be summed');
            System.assertEquals(190000, result.Trucking_Premium__c, 'Trucking Premium should be summed');
            System.assertEquals(60000, result.Benefits_Premium__c, 'Benefits Premium should be summed');

            // Policy counts summed
            System.assertEquals(200, result.Personal_Policies_Count__c, 'Personal Policies summed');
            System.assertEquals(100, result.Commercial_Policies_Count__c, 'Commercial Policies summed');
            System.assertEquals(40, result.Trucking_Policies_Count__c, 'Trucking Policies summed');
            System.assertEquals(10, result.Benefits_Policies_Count__c, 'Benefits Policies summed');

            // Customer counts summed
            System.assertEquals(160, result.Personal_Customer__c, 'Personal Customers summed');
            System.assertEquals(80, result.Commercial_Customer__c, 'Commercial Customers summed');
            System.assertEquals(30, result.Trucking_Customer__c, 'Trucking Customers summed');
            System.assertEquals(6, result.Benefits_Customer__c, 'Benefits Customers summed');

            // Transaction counts summed
            System.assertEquals(20, result.New_Customers_Count__c, 'New Customers summed');
            System.assertEquals(300, result.Lost_Customers_Count__c, 'Lost Customers summed');
            System.assertEquals(1200, result.Retained_Customers_Count__c, 'Retained Customers summed');
            System.assertEquals(180, result.Customers_With_Email__c, 'Customers With Email summed');
            System.assertEquals(30, result.New_Policies_Count__c, 'New Policies summed');
            System.assertEquals(160, result.Renew_Policies_Count__c, 'Renewed Policies summed');
            System.assertEquals(10, result.Rewritten_Policies_Count__c, 'Rewritten Policies summed');
            System.assertEquals(24, result.Cancelled_Policies__c, 'Cancelled Policies summed');

            // Daily metrics summed
            System.assertEquals(4, result.Daily_New_Customers__c, 'Daily New Customers summed');
            System.assertEquals(2, result.Daily_Lost_Customers__c, 'Daily Lost Customers summed');
            System.assertEquals(8, result.Daily_New_Policies__c, 'Daily New Policies summed');
            System.assertEquals(10, result.Daily_Renewed_Policies__c, 'Daily Renewed Policies summed');
            System.assertEquals(2, result.Daily_Rewritten_Policies__c, 'Daily Rewritten Policies summed');
            System.assertEquals(4, result.Daily_Cancelled_Policies__c, 'Daily Cancelled Policies summed');

            // RECALCULATED RATIOS
            // Policies Per Customer = 2100 / 1500 = 1.4
            Decimal expectedPPC = Decimal.valueOf(2100) / Decimal.valueOf(1500);
            System.assertEquals(
                expectedPPC.setScale(4),
                result.Policies_Per_Customer__c.setScale(4),
                'Policies Per Customer should be recalculated from sums'
            );

            // Premium Per Customer = 4000000 / 1500 = 2666.67
            Decimal expectedPremPC = Decimal.valueOf(4000000) / Decimal.valueOf(1500);
            System.assertEquals(
                expectedPremPC.setScale(2),
                result.Premium_Per_Customer__c.setScale(2),
                'Premium Per Customer should be recalculated from sums'
            );

            // Premium Per Policy = 4000000 / 2100 = 1904.76
            Decimal expectedPremPP = Decimal.valueOf(4000000) / Decimal.valueOf(2100);
            System.assertEquals(
                expectedPremPP.setScale(2),
                result.Premium_Per_Policy__c.setScale(2),
                'Premium Per Policy should be recalculated from sums'
            );

            // WEIGHTED AVERAGE — Customer Longevity
            // (3.5 * 1000 + 2.0 * 500) / 1500 = (3500 + 1000) / 1500 = 3.0
            Decimal expectedLongevity = (3.5 * 1000 + 2.0 * 500) / 1500;
            System.assertEquals(
                expectedLongevity.setScale(4),
                result.Customer_Longevity__c.setScale(4),
                'Customer Longevity should be weighted average'
            );

            // RETENTION RATE = 1200 / (1200 + 300) * 100 = 80.0%
            Decimal expectedRetention = (Decimal.valueOf(1200) / Decimal.valueOf(1500)) * 100;
            System.assertEquals(
                expectedRetention.setScale(2),
                result.Customer_Retention_Rate__c.setScale(2),
                'Retention Rate should be recalculated from summed retained and lost'
            );

            // SPLIT PERCENTAGES
            // Personal = 2700000 / 4000000 * 100 = 67.5%
            Decimal expectedPersonalSplit = (Decimal.valueOf(2700000) / Decimal.valueOf(4000000)) * 100;
            System.assertEquals(
                expectedPersonalSplit.setScale(2),
                result.Personal_Split_Percentage__c.setScale(2),
                'Personal Split should be recalculated'
            );
            // Commercial = 1050000 / 4000000 * 100 = 26.25%
            Decimal expectedCommSplit = (Decimal.valueOf(1050000) / Decimal.valueOf(4000000)) * 100;
            System.assertEquals(
                expectedCommSplit.setScale(2),
                result.Commercial_Split_Percentage__c.setScale(2),
                'Commercial Split should be recalculated'
            );

            // String ratio fields
            System.assertNotEquals(null, result.Personal_Commercial_Ratio__c, 'PC Ratio should be set');
            System.assertNotEquals(null, result.Personal_Commercial_Trucking_Ratio__c, 'PCT Ratio should be set');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateSingle — single branch (pass-through)
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateSingleSingleBranch() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Branch_Metric__c branch = createBranchMetric(
                'Only Branch',
                'Test Agency',
                Date.newInstance(2026, 4, 1),
                500,
                700,
                1500000,
                1000000,
                400000,
                80000,
                20000,
                4.2,
                350,
                150
            );

            Test.startTest();
            Branch_Metric__c result = RI_AgencyPulseReportAggregationService.aggregateSingle(
                new List<Branch_Metric__c>{ branch }
            );
            Test.stopTest();

            System.assertEquals(500, result.Total_Customers__c, 'Single branch should pass through');
            System.assertEquals(700, result.Total_Active_Policies__c, 'Single branch should pass through');
            System.assertEquals(4.2, result.Customer_Longevity__c, 'Single branch longevity should pass through');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateSingle — empty and null inputs
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateSingleEmptyList() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Branch_Metric__c result = RI_AgencyPulseReportAggregationService.aggregateSingle(
                new List<Branch_Metric__c>()
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return empty record, not null');
            System.assertEquals(null, result.Total_Customers__c, 'Fields should be default');
        }
    }

    @IsTest
    static void testAggregateSingleNullInput() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Branch_Metric__c result = RI_AgencyPulseReportAggregationService.aggregateSingle(null);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return empty record, not null');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateSingle — null field values
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateSingleNullFields() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Branch_Metric__c rec = new Branch_Metric__c();
            rec.Snapshot_Date__c = Date.newInstance(2026, 4, 1);
            // All numeric fields are null

            Test.startTest();
            Branch_Metric__c result = RI_AgencyPulseReportAggregationService.aggregateSingle(
                new List<Branch_Metric__c>{ rec }
            );
            Test.stopTest();

            System.assertEquals(0, result.Total_Customers__c, 'Null fields should be treated as 0');
            System.assertEquals(0, result.Total_Active_Policies__c, 'Null fields should be treated as 0');
            System.assertEquals(0, result.Policies_Per_Customer__c, 'Division by zero should return 0');
            System.assertEquals(0, result.Premium_Per_Customer__c, 'Division by zero should return 0');
            System.assertEquals(0, result.Customer_Longevity__c, 'Division by zero should return 0');
            System.assertEquals(0, result.Customer_Retention_Rate__c, 'Division by zero should return 0');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateSingle — zero denominator edge cases
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateSingleZeroDenominators() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Branch_Metric__c rec = createBranchMetric(
                'Zero Branch',
                'Test Agency',
                Date.newInstance(2026, 4, 1),
                0,
                0,
                0,
                0,
                0,
                0,
                0, // zero customers, policies, premium
                0,
                0,
                0 // zero longevity, retained, lost
            );

            Test.startTest();
            Branch_Metric__c result = RI_AgencyPulseReportAggregationService.aggregateSingle(
                new List<Branch_Metric__c>{ rec }
            );
            Test.stopTest();

            System.assertEquals(0, result.Policies_Per_Customer__c, 'Zero customers should yield 0 ratio');
            System.assertEquals(0, result.Premium_Per_Customer__c, 'Zero customers should yield 0 ratio');
            System.assertEquals(0, result.Premium_Per_Policy__c, 'Zero policies should yield 0 ratio');
            System.assertEquals(0, result.Customer_Longevity__c, 'Zero customers should yield 0 longevity');
            System.assertEquals(0, result.Customer_Retention_Rate__c, 'Zero retained+lost should yield 0 rate');
            System.assertEquals(0, result.Personal_Split_Percentage__c, 'Zero premium should yield 0 split');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateByDate — groups records by date
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateByDateMultipleDates() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Date date1 = Date.newInstance(2026, 3, 1);
            Date date2 = Date.newInstance(2026, 4, 1);

            List<Branch_Metric__c> records = new List<Branch_Metric__c>{
                // Date 1 — Branch A
                createBranchMetric(
                    'Branch A',
                    'Test Agency',
                    date1,
                    1000,
                    1500,
                    3000000,
                    2000000,
                    800000,
                    150000,
                    50000,
                    3.5,
                    800,
                    200
                ),
                // Date 1 — Branch B
                createBranchMetric(
                    'Branch B',
                    'Test Agency',
                    date1,
                    500,
                    600,
                    1000000,
                    700000,
                    250000,
                    40000,
                    10000,
                    2.0,
                    400,
                    100
                ),
                // Date 2 — Branch A
                createBranchMetric(
                    'Branch A',
                    'Test Agency',
                    date2,
                    1100,
                    1600,
                    3200000,
                    2100000,
                    850000,
                    180000,
                    70000,
                    3.6,
                    850,
                    250
                ),
                // Date 2 — Branch B
                createBranchMetric(
                    'Branch B',
                    'Test Agency',
                    date2,
                    550,
                    650,
                    1100000,
                    750000,
                    280000,
                    50000,
                    20000,
                    2.1,
                    420,
                    130
                )
            };

            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportAggregationService.aggregateByDate(records);
            Test.stopTest();

            System.assertEquals(2, results.size(), 'Should return 2 aggregated records (one per date)');

            // First record = date1 aggregated
            System.assertEquals(date1, results[0].Snapshot_Date__c, 'First record should be earlier date');
            System.assertEquals(1500, results[0].Total_Customers__c, 'Date1: 1000 + 500');
            System.assertEquals(2100, results[0].Total_Active_Policies__c, 'Date1: 1500 + 600');

            // Second record = date2 aggregated
            System.assertEquals(date2, results[1].Snapshot_Date__c, 'Second record should be later date');
            System.assertEquals(1650, results[1].Total_Customers__c, 'Date2: 1100 + 550');
            System.assertEquals(2250, results[1].Total_Active_Policies__c, 'Date2: 1600 + 650');

            // Verify sorted ASC
            System.assert(results[0].Snapshot_Date__c < results[1].Snapshot_Date__c, 'Results should be sorted ASC');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateByDate — empty and null inputs
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateByDateEmptyList() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportAggregationService.aggregateByDate(
                new List<Branch_Metric__c>()
            );
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Empty input should return empty list');
        }
    }

    @IsTest
    static void testAggregateByDateNullInput() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportAggregationService.aggregateByDate(null);
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Null input should return empty list');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // aggregateByDate — skips null dates
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testAggregateByDateSkipsNullDates() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Branch_Metric__c withDate = createBranchMetric(
                'Branch A',
                'Test Agency',
                Date.newInstance(2026, 4, 1),
                1000,
                1500,
                3000000,
                2000000,
                800000,
                150000,
                50000,
                3.5,
                800,
                200
            );
            Branch_Metric__c noDate = createBranchMetric(
                'Branch B',
                'Test Agency',
                null,
                500,
                600,
                1000000,
                700000,
                250000,
                40000,
                10000,
                2.0,
                400,
                100
            );

            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportAggregationService.aggregateByDate(
                new List<Branch_Metric__c>{ withDate, noDate }
            );
            Test.stopTest();

            System.assertEquals(1, results.size(), 'Should skip record with null date');
            System.assertEquals(1000, results[0].Total_Customers__c, 'Only dated record should be included');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Weighted average verification — unequal branch sizes
    // ─────────────────────────────────────────────────────────────────────────

    @IsTest
    static void testWeightedAverageUnequalBranches() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Date snapDate = Date.newInstance(2026, 4, 1);

            // Large branch: 5000 customers, longevity 4.0
            Branch_Metric__c large = createBranchMetric(
                'Large Branch',
                'Test Agency',
                snapDate,
                5000,
                7000,
                15000000,
                10000000,
                4000000,
                800000,
                200000,
                4.0,
                4000,
                1000
            );

            // Small branch: 10 customers, longevity 1.0
            Branch_Metric__c small = createBranchMetric(
                'Small Branch',
                'Test Agency',
                snapDate,
                10,
                12,
                25000,
                20000,
                4000,
                800,
                200,
                1.0,
                8,
                2
            );

            Test.startTest();
            Branch_Metric__c result = RI_AgencyPulseReportAggregationService.aggregateSingle(
                new List<Branch_Metric__c>{ large, small }
            );
            Test.stopTest();

            // Weighted: (4.0 * 5000 + 1.0 * 10) / 5010 = 20010 / 5010 = 3.994
            Decimal expected = (4.0 * 5000 + 1.0 * 10) / 5010;
            System.assertEquals(
                expected.setScale(4),
                result.Customer_Longevity__c.setScale(4),
                'Weighted average should heavily favor the large branch'
            );

            // Simple average would be (4.0 + 1.0) / 2 = 2.5 — which is WRONG
            System.assertNotEquals(2.5, result.Customer_Longevity__c.setScale(1), 'Should NOT be a simple average');
        }
    }
}
