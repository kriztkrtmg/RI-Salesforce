/**
 * @description Test class for RI_AgencyPulseReportBranchQueryService.
 * Covers branch-level queries, agency-level queries, and agency-branch mapping.
 * @author System
 * @date 2026
 */
@IsTest
@SuppressWarnings('PMD.ExcessiveParameterList')
private class RI_AgencyPulseBranchQuerySvc_TEST {
    @testSetup
    static void setupTestData() {
        List<Branch_Metric__c> metrics = new List<Branch_Metric__c>();
        Date date1 = Date.newInstance(2026, 3, 31);
        Date date2 = Date.newInstance(2026, 4, 1);

        for (Date d : new List<Date>{ date1, date2 }) {
            metrics.add(createRecord('Branch A', 'Agency One', d, 500, 700, 1500000));
            metrics.add(createRecord('Branch B', 'Agency One', d, 300, 400, 800000));
            metrics.add(createRecord('Branch C', 'Agency Two', d, 200, 250, 500000));
        }
        insert metrics;
    }

    static Branch_Metric__c createRecord(
        String branch,
        String agency,
        Date snapDate,
        Decimal customers,
        Decimal policies,
        Decimal premium
    ) {
        Branch_Metric__c rec = new Branch_Metric__c();
        rec.Branch_Name__c = branch;
        rec.Agency__c = agency;
        rec.Snapshot_Date__c = snapDate;
        rec.Is_TestData__c = false;
        rec.Total_Customers__c = customers;
        rec.Total_Active_Policies__c = policies;
        rec.Total_Premium__c = premium;
        rec.Total_Annualized_Premium__c = premium;
        rec.Personal_Premium__c = premium * 0.7;
        rec.Commercial_Premium__c = premium * 0.2;
        rec.Trucking_Premium__c = premium * 0.08;
        rec.Benefits_Premium__c = premium * 0.02;
        rec.Customer_Longevity__c = 3.0;
        rec.Policies_Per_Customer__c = policies / customers;
        rec.Premium_Per_Customer__c = premium / customers;
        return rec;
    }

    // ─── Branch-level queries ───────────────────────────────────────────────

    @IsTest
    static void testGetAvailableBranches() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportBranchQueryService.getAvailableBranches();
            Test.stopTest();

            System.assert(results.size() >= 3, 'Should return at least 3 branches');
        }
    }

    @IsTest
    static void testGetLatestBranchMetric() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetric('Branch A');
            Test.stopTest();

            System.assertEquals(1, results.size(), 'Should return 1 record');
            System.assertEquals(Date.newInstance(2026, 4, 1), results[0].Snapshot_Date__c, 'Should be latest date');
        }
    }

    @IsTest
    static void testGetLatestBranchMetricNoFilter() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetric(null);
            Test.stopTest();

            System.assertEquals(1, results.size(), 'Should return 1 record (latest across all)');
        }
    }

    @IsTest
    static void testGetTrendData() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getTrendData(
                'Branch A',
                Date.newInstance(2026, 1, 1)
            );
            Test.stopTest();

            System.assertEquals(2, results.size(), 'Should return 2 records for Branch A');
        }
    }

    @IsTest
    static void testGetBranchMetricsByDateRange() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRange(
                'Branch A',
                Date.newInstance(2026, 3, 1),
                Date.newInstance(2026, 4, 30)
            );
            Test.stopTest();

            System.assertEquals(2, results.size(), 'Should return 2 records');
            System.assert(results[0].Snapshot_Date__c <= results[1].Snapshot_Date__c, 'Should be ordered ASC');
        }
    }

    @IsTest
    static void testGetBranchMetricsByDateRangeDesc() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByDateRangeDesc(
                'Branch A',
                Date.newInstance(2026, 3, 1),
                Date.newInstance(2026, 4, 30)
            );
            Test.stopTest();

            System.assertEquals(2, results.size(), 'Should return 2 records');
            System.assert(results[0].Snapshot_Date__c >= results[1].Snapshot_Date__c, 'Should be ordered DESC');
        }
    }

    // ─── Agency-level queries ───────────────────────────────────────────────

    @IsTest
    static void testGetBranchMetricsByAgencyAndDateRange() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRange(
                'Agency One',
                Date.newInstance(2026, 3, 1),
                Date.newInstance(2026, 4, 30)
            );
            Test.stopTest();

            System.assertEquals(4, results.size(), 'Should return 4 records (2 branches x 2 dates)');
        }
    }

    @IsTest
    static void testGetBranchMetricsByAgencyAndDateRangeDesc() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getBranchMetricsByAgencyAndDateRangeDesc(
                'Agency One',
                Date.newInstance(2026, 3, 1),
                Date.newInstance(2026, 4, 30)
            );
            Test.stopTest();

            System.assertEquals(4, results.size(), 'Should return 4 records');
            System.assert(
                results[0].Snapshot_Date__c >= results[results.size() - 1].Snapshot_Date__c,
                'Should be ordered DESC'
            );
        }
    }

    @IsTest
    static void testGetTrendDataByAgency() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getTrendDataByAgency(
                'Agency One',
                Date.newInstance(2026, 1, 1)
            );
            Test.stopTest();

            System.assertEquals(4, results.size(), 'Should return 4 records (2 branches x 2 dates)');
        }
    }

    @IsTest
    static void testGetLatestBranchMetricsByAgency() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetricsByAgency(
                'Agency One'
            );
            Test.stopTest();

            System.assertEquals(2, results.size(), 'Should return 2 records (2 branches for latest date)');
        }
    }

    @IsTest
    static void testGetLatestBranchMetricsByAgencyNoData() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> results = RI_AgencyPulseReportBranchQueryService.getLatestBranchMetricsByAgency(
                'Nonexistent Agency'
            );
            Test.stopTest();

            System.assertEquals(0, results.size(), 'Should return empty for nonexistent agency');
        }
    }

    // ─── Agency-branch mapping ──────────────────────────────────────────────

    @IsTest
    static void testGetAgencyBranchMapping() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportBranchQueryService.getAgencyBranchMapping();
            Test.stopTest();

            System.assert(results.size() >= 3, 'Should return at least 3 agency-branch pairs');
        }
    }

    // ─── Agency Member ──────────────────────────────────────────────────────

    @IsTest
    static void testGetAgencyMembersForUser() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Agency_Member__c> results = RI_AgencyPulseReportBranchQueryService.getAgencyMembersForUser(
                UserInfo.getUserId()
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list (may be empty)');
        }
    }
}
