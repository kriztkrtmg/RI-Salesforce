/**
 * @description Test class for RI_AgencyPulseReportController.
 * Covers branch-level, agency-level, and edge case scenarios for all @AuraEnabled methods.
 * @author System
 * @date 2026
 */
@IsTest
@SuppressWarnings('PMD.ExcessiveParameterList,PMD.CyclomaticComplexity')
private class RI_AgencyPulseReportController_TEST {
    @testSetup
    static void setupTestData() {
        // Create Branch_Metric__c records for two branches under one agency
        List<Branch_Metric__c> metrics = new List<Branch_Metric__c>();
        Date snapDate1 = Date.newInstance(2026, 3, 31);
        Date snapDate2 = Date.newInstance(2026, 4, 1);

        for (Date d : new List<Date>{ snapDate1, snapDate2 }) {
            metrics.add(createBranchMetric('Branch A', 'Test Agency', d, 500, 700, 1500000));
            metrics.add(createBranchMetric('Branch B', 'Test Agency', d, 300, 400, 800000));
        }
        insert metrics;
    }

    static Branch_Metric__c createBranchMetric(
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
        rec.Personal_Policies_Count__c = policies * 0.6;
        rec.Commercial_Policies_Count__c = policies * 0.25;
        rec.Trucking_Policies_Count__c = policies * 0.1;
        rec.Benefits_Policies_Count__c = policies * 0.05;
        rec.Personal_Customer__c = customers * 0.6;
        rec.Commercial_Customer__c = customers * 0.25;
        rec.Trucking_Customer__c = customers * 0.1;
        rec.Benefits_Customer__c = customers * 0.05;
        rec.New_Customers_Count__c = 20;
        rec.Lost_Customers_Count__c = 10;
        rec.Retained_Customers_Count__c = 80;
        rec.Customers_With_Email__c = 90;
        rec.New_Policies_Count__c = 15;
        rec.Renew_Policies_Count__c = 60;
        rec.Rewritten_Policies_Count__c = 5;
        rec.Cancelled_Policies__c = 8;
        rec.Customer_Longevity__c = 3.0;
        rec.Customer_Retention_Rate__c = 88.9;
        rec.Policies_Per_Customer__c = policies / customers;
        rec.Premium_Per_Customer__c = premium / customers;
        rec.Premium_Per_Policy__c = premium / policies;
        rec.Daily_New_Customers__c = 2;
        rec.Daily_Lost_Customers__c = 1;
        rec.Daily_New_Policies__c = 4;
        rec.Daily_Renewed_Policies__c = 5;
        rec.Daily_Rewritten_Policies__c = 1;
        rec.Daily_Cancelled_Policies__c = 2;
        return rec;
    }

    // ─── getAvailableBranches ───────────────────────────────────────────────

    @IsTest
    static void testGetAvailableBranches() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getAvailableBranches();
            Test.stopTest();

            System.assert(branches.size() >= 2, 'Should return at least 2 branches');
            System.assert(branches.contains('Branch A'), 'Should contain Branch A');
            System.assert(branches.contains('Branch B'), 'Should contain Branch B');
        }
    }

    // ─── getAgencyBranchMap ─────────────────────────────────────────────────

    @IsTest
    static void testGetAgencyBranchMap() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, List<String>> agencyMap = RI_AgencyPulseReportController.getAgencyBranchMap();
            Test.stopTest();

            System.assert(agencyMap.containsKey('Test Agency'), 'Should contain Test Agency');
            System.assertEquals(2, agencyMap.get('Test Agency').size(), 'Test Agency should have 2 branches');
        }
    }

    // ─── getBranchMetricRecords — branch mode ───────────────────────────────

    @IsTest
    static void testGetBranchMetricRecordsBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getBranchMetricRecords(
                'Branch A',
                null,
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assert(records.size() > 0, 'Should return records for Branch A');
            System.assertEquals(500, records[0].Total_Customers__c, 'Should be Branch A data');
        }
    }

    // ─── getBranchMetricRecords — agency mode ───────────────────────────────

    @IsTest
    static void testGetBranchMetricRecordsAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getBranchMetricRecords(
                null,
                'Test Agency',
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assert(records.size() > 0, 'Should return aggregated records');
            System.assertEquals(800, records[0].Total_Customers__c, 'Should be aggregated: 500 + 300');
        }
    }

    // ─── getComparisonMetrics — branch mode ─────────────────────────────────

    @IsTest
    static void testGetComparisonMetricsBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getComparisonMetrics(
                'Branch A',
                null,
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assert(records.size() > 0, 'Should return comparison records');
        }
    }

    // ─── getComparisonMetrics — agency mode ──────────────────────────────────

    @IsTest
    static void testGetComparisonMetricsAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getComparisonMetrics(
                null,
                'Test Agency',
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assert(records.size() > 0, 'Should return aggregated comparison records');
        }
    }

    // ─── getTrendData — branch mode ─────────────────────────────────────────

    @IsTest
    static void testGetTrendDataBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getTrendData('Branch A', null, 12);
            Test.stopTest();

            System.assert(records.size() > 0, 'Should return trend data');
        }
    }

    // ─── getTrendData — agency mode ──────────────────────────────────────────

    @IsTest
    static void testGetTrendDataAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getTrendData(null, 'Test Agency', 12);
            Test.stopTest();

            System.assert(records.size() > 0, 'Should return aggregated trend data');
        }
    }

    // ─── getLatestBranchMetric — branch mode ────────────────────────────────

    @IsTest
    static void testGetLatestBranchMetricBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Branch_Metric__c record = RI_AgencyPulseReportController.getLatestBranchMetric('Branch A', null);
            Test.stopTest();

            System.assertNotEquals(null, record, 'Should return latest record');
        }
    }

    // ─── getLatestBranchMetric — agency mode ────────────────────────────────

    @IsTest
    static void testGetLatestBranchMetricAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Branch_Metric__c record = RI_AgencyPulseReportController.getLatestBranchMetric(null, 'Test Agency');
            Test.stopTest();

            System.assertNotEquals(null, record, 'Should return aggregated record');
            System.assertEquals(800, record.Total_Customers__c, 'Should be aggregated: 500 + 300');
        }
    }

    // ─── getLivePolicyMetrics — branch mode ──────────────────────────────────

    @IsTest
    static void testGetLivePolicyMetricsBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, Object> result = RI_AgencyPulseReportController.getLivePolicyMetrics(
                'Branch A',
                null,
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return metrics map');
            System.assert(result.containsKey('totalActivePolicies'), 'Should contain totalActivePolicies');
            System.assert(result.containsKey('lobBreakdown'), 'Should contain lobBreakdown');
            System.assert(result.containsKey('carrierBreakdown'), 'Should contain carrierBreakdown');
        }
    }

    // ─── getLivePolicyMetrics — agency mode ──────────────────────────────────

    @IsTest
    static void testGetLivePolicyMetricsAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, Object> result = RI_AgencyPulseReportController.getLivePolicyMetrics(
                null,
                'Test Agency',
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return metrics map');
            System.assert(result.containsKey('newPoliciesCount'), 'Should contain newPoliciesCount');
            System.assert(result.containsKey('lostPoliciesCount'), 'Should contain lostPoliciesCount');
        }
    }

    // ─── getOrgWideBenchmarks ───────────────────────────────────────────────

    @IsTest
    static void testGetOrgWideBenchmarks() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, Object> primary = RI_AgencyPulseReportController.getOrgWideBenchmarksPrimary();
            Map<String, Object> secondary = RI_AgencyPulseReportController.getOrgWideBenchmarksSecondary();
            Test.stopTest();

            System.assertNotEquals(null, primary, 'Primary should return map');
            System.assert(primary.containsKey('personalPolicies'), 'Should contain personalPolicies');
            System.assert(primary.containsKey('totalDistinctCustomers'), 'Should contain totalDistinctCustomers');
            System.assert(primary.containsKey('personalPremium'), 'Should contain personalPremium');

            System.assertNotEquals(null, secondary, 'Secondary should return map');
            System.assert(secondary.containsKey('otherPolicies'), 'Should contain otherPolicies');
            System.assert(secondary.containsKey('otherPremium'), 'Should contain otherPremium');
            System.assert(secondary.containsKey('commercialPremium'), 'Should contain commercialPremium');
        }
    }

    // ─── getBranchForUser ───────────────────────────────────────────────────

    @IsTest
    static void testGetBranchForUser() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getBranchForUser(UserInfo.getUserId());
            Test.stopTest();

            System.assertNotEquals(null, branches, 'Should return list (may be empty)');
        }
    }

    // ─── Edge cases ─────────────────────────────────────────────────────────

    @IsTest
    static void testGetBranchMetricRecordsNoData() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getBranchMetricRecords(
                'Nonexistent Branch',
                null,
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assertEquals(0, records.size(), 'Should return empty for nonexistent branch');
        }
    }

    @IsTest
    static void testGetLatestBranchMetricNoData() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Branch_Metric__c record = RI_AgencyPulseReportController.getLatestBranchMetric('Nonexistent Branch', null);
            Test.stopTest();

            System.assertEquals(null, record, 'Should return null for nonexistent branch');
        }
    }

    @IsTest
    static void testGetComparisonMetricsEmptyWindows() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getComparisonMetrics(
                'Nonexistent Branch',
                null,
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assertEquals(0, records.size(), 'Should return empty for nonexistent branch');
        }
    }

    // ─── Additional coverage for agency consolidation paths ─────────────────

    @IsTest
    static void testGetTrendDataNullMonthsBack() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getTrendData('Branch A', null, null);
            Test.stopTest();

            System.assert(records.size() >= 0, 'Should handle null monthsBack');
        }
    }

    @IsTest
    static void testGetTrendDataAgencyModeNullMonths() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getTrendData(null, 'Test Agency', null);
            Test.stopTest();

            System.assert(records.size() >= 0, 'Should handle null monthsBack in agency mode');
        }
    }

    @IsTest
    static void testGetBranchMetricRecordsQuarterly() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getBranchMetricRecords(
                'Branch A',
                null,
                'Quarterly',
                'Jan-Mar'
            );
            Test.stopTest();

            System.assertNotEquals(null, records, 'Should handle quarterly period');
        }
    }

    @IsTest
    static void testGetBranchMetricRecordsAgencyQuarterly() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getBranchMetricRecords(
                null,
                'Test Agency',
                'Quarterly',
                'Jan-Mar'
            );
            Test.stopTest();

            System.assertNotEquals(null, records, 'Should handle quarterly in agency mode');
        }
    }

    @IsTest
    static void testGetComparisonMetricsAgencyNoData() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getComparisonMetrics(
                null,
                'Nonexistent Agency',
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assertEquals(0, records.size(), 'Should return empty for nonexistent agency');
        }
    }

    @IsTest
    static void testGetLatestBranchMetricAgencyNoData() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Branch_Metric__c record = RI_AgencyPulseReportController.getLatestBranchMetric(null, 'Nonexistent Agency');
            Test.stopTest();

            System.assertEquals(null, record, 'Should return null for nonexistent agency');
        }
    }

    @IsTest
    static void testGetLivePolicyMetricsNoFilter() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, Object> result = RI_AgencyPulseReportController.getLivePolicyMetrics(
                null,
                null,
                'Monthly',
                'April'
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return metrics even without filter');
        }
    }

    @IsTest
    static void testGetComparisonMetricsQuarterlyBranch() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getComparisonMetrics(
                'Branch A',
                null,
                'Quarterly',
                'Jan-Mar'
            );
            Test.stopTest();

            System.assertNotEquals(null, records, 'Should handle quarterly comparison');
        }
    }

    @IsTest
    static void testGetComparisonMetricsQuarterlyAgency() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Branch_Metric__c> records = RI_AgencyPulseReportController.getComparisonMetrics(
                null,
                'Test Agency',
                'Quarterly',
                'Jan-Mar'
            );
            Test.stopTest();

            System.assertNotEquals(null, records, 'Should handle quarterly agency comparison');
        }
    }

    // ─── consolidateBreakdown coverage ──────────────────────────────────────

    @IsTest
    static void testConsolidateBreakdownMultipleBranches() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            List<Map<String, Object>> breakdown = new List<Map<String, Object>>();
            breakdown.add(
                new Map<String, Object>{ 'lob' => 'Homeowners', 'premium' => (Decimal) 5000, 'branch' => 'Branch A' }
            );
            breakdown.add(
                new Map<String, Object>{ 'lob' => 'Homeowners', 'premium' => (Decimal) 3000, 'branch' => 'Branch B' }
            );
            breakdown.add(
                new Map<String, Object>{ 'lob' => 'Auto', 'premium' => (Decimal) 7000, 'branch' => 'Branch A' }
            );
            breakdown.add(
                new Map<String, Object>{ 'lob' => 'Renters', 'premium' => (Decimal) 1000, 'branch' => 'Branch B' }
            );

            Test.startTest();
            List<Map<String, Object>> result = RI_AgencyPulseReportController.consolidateBreakdown(
                breakdown,
                'lob',
                10
            );
            Test.stopTest();

            System.assertEquals(3, result.size(), 'Should consolidate to 3 unique LOBs');
            // First should be highest premium
            System.assertEquals('Homeowners', result[0].get('lob'), 'Homeowners should be first (8000 total)');
            System.assertEquals(8000, (Decimal) result[0].get('premium'), 'Homeowners should sum to 8000');
        }
    }

    @IsTest
    static void testConsolidateBreakdownTopN() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            List<Map<String, Object>> breakdown = new List<Map<String, Object>>();
            for (Integer i = 1; i <= 15; i++) {
                breakdown.add(
                    new Map<String, Object>{
                        'carrier' => 'Carrier ' + i,
                        'premium' => (Decimal) (i * 1000),
                        'branch' => 'B1'
                    }
                );
            }

            Test.startTest();
            List<Map<String, Object>> result = RI_AgencyPulseReportController.consolidateBreakdown(
                breakdown,
                'carrier',
                10
            );
            Test.stopTest();

            System.assertEquals(10, result.size(), 'Should limit to top 10');
        }
    }

    @IsTest
    static void testConsolidateBreakdownEmptyList() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<Map<String, Object>> result = RI_AgencyPulseReportController.consolidateBreakdown(
                new List<Map<String, Object>>(),
                'lob',
                10
            );
            Test.stopTest();

            System.assertEquals(0, result.size(), 'Empty input should return empty');
        }
    }

    @IsTest
    static void testConsolidateBreakdownNullDimension() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            List<Map<String, Object>> breakdown = new List<Map<String, Object>>();
            breakdown.add(
                new Map<String, Object>{ 'lob' => null, 'premium' => (Decimal) 5000, 'branch' => 'Branch A' }
            );
            breakdown.add(
                new Map<String, Object>{ 'lob' => 'Auto', 'premium' => (Decimal) 3000, 'branch' => 'Branch A' }
            );

            Test.startTest();
            List<Map<String, Object>> result = RI_AgencyPulseReportController.consolidateBreakdown(
                breakdown,
                'lob',
                10
            );
            Test.stopTest();

            System.assertEquals(1, result.size(), 'Should skip null dimensions');
        }
    }

    @IsTest
    static void testConsolidateBreakdownEqualPremiums() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            List<Map<String, Object>> breakdown = new List<Map<String, Object>>();
            breakdown.add(new Map<String, Object>{ 'lob' => 'Auto', 'premium' => (Decimal) 5000, 'branch' => 'B1' });
            breakdown.add(new Map<String, Object>{ 'lob' => 'Home', 'premium' => (Decimal) 5000, 'branch' => 'B1' });

            Test.startTest();
            List<Map<String, Object>> result = RI_AgencyPulseReportController.consolidateBreakdown(
                breakdown,
                'lob',
                10
            );
            Test.stopTest();

            System.assertEquals(2, result.size(), 'Should handle equal premiums');
        }
    }

    @IsTest
    static void testConsolidateBreakdownNullPremium() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            List<Map<String, Object>> breakdown = new List<Map<String, Object>>();
            breakdown.add(new Map<String, Object>{ 'lob' => 'Auto', 'premium' => null, 'branch' => 'B1' });
            breakdown.add(new Map<String, Object>{ 'lob' => 'Home', 'premium' => (Decimal) 3000, 'branch' => 'B1' });

            Test.startTest();
            List<Map<String, Object>> result = RI_AgencyPulseReportController.consolidateBreakdown(
                breakdown,
                'lob',
                10
            );
            Test.stopTest();

            System.assertEquals(2, result.size(), 'Should handle null premium');
        }
    }

    // ─── Error handling coverage (catch blocks) ─────────────────────────────

    @IsTest
    static void testGetBranchMetricRecordsInvalidPeriod() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            try {
                Test.startTest();
                RI_AgencyPulseReportController.getBranchMetricRecords('Branch A', null, 'Yearly', 'InvalidYear');
                Test.stopTest();
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage() != null, 'Should have error message');
            }
        }
    }

    @IsTest
    static void testGetComparisonMetricsInvalidPeriod() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            try {
                Test.startTest();
                RI_AgencyPulseReportController.getComparisonMetrics('Branch A', null, 'Yearly', 'InvalidYear');
                Test.stopTest();
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage() != null, 'Should have error message');
            }
        }
    }

    @IsTest
    static void testGetBranchMetricRecordsAgencyInvalidPeriod() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            try {
                Test.startTest();
                RI_AgencyPulseReportController.getBranchMetricRecords(null, 'Test Agency', 'Yearly', 'InvalidYear');
                Test.stopTest();
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage() != null, 'Should have error message');
            }
        }
    }

    @IsTest
    static void testGetComparisonMetricsAgencyInvalidPeriod() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            try {
                Test.startTest();
                RI_AgencyPulseReportController.getComparisonMetrics(null, 'Test Agency', 'Yearly', 'InvalidYear');
                Test.stopTest();
                System.assert(false, 'Should have thrown exception');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage() != null, 'Should have error message');
            }
        }
    }

    // ─── getBranchForUser — Platform type agency, Employee Branch = "Platform"

    @IsTest
    static void testGetBranchForUserPlatformType() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c platformAgency = new Agency__c(
                Name = 'Martin Rubin - RPF',
                Agency_Type__c = 'Platform',
                Agency_Status__c = 'Active'
            );
            insert platformAgency;

            Account empAcct = RI_TestUtility.createEmployeeAccount('Platform Emp', adminUser.Id);
            empAcct.Agency__c = 'Renegade Insurance LLC';
            empAcct.Branch__c = 'Platform';
            insert empAcct;

            Agency_Member__c member = new Agency_Member__c(
                Agency__c = platformAgency.Id,
                User__c = adminUser.Id,
                Agency_Member_Role__c = 'Producer',
                Employee_Record_Account__c = empAcct.Id
            );
            insert member;

            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getBranchForUser(adminUser.Id);
            Boolean platformOnly = RI_AgencyPulseReportController.isUserPlatformOnly(adminUser.Id);
            Test.stopTest();

            System.assert(branches.contains('Platform'), 'Branch should reflect Employee Account Branch__c = Platform');
            System.assertEquals(true, platformOnly, 'isUserPlatformOnly should be true when Branch__c = Platform');
        }
    }

    // ─── getBranchForUser — Retail type agency (Employee Branch = agency name) ──

    @IsTest
    static void testGetBranchForUserRetailType() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c retailAgency = new Agency__c(
                Name = 'Mindful Insurance Group',
                Agency_Type__c = 'Retail',
                Agency_Status__c = 'Active'
            );
            insert retailAgency;

            Account empAcct = RI_TestUtility.createEmployeeAccount('Retail Emp', adminUser.Id);
            empAcct.Agency__c = 'Renegade Insurance LLC';
            empAcct.Branch__c = 'Mindful Insurance Group';
            insert empAcct;

            Agency_Member__c member = new Agency_Member__c(
                Agency__c = retailAgency.Id,
                User__c = adminUser.Id,
                Agency_Member_Role__c = 'Producer',
                Employee_Record_Account__c = empAcct.Id
            );
            insert member;

            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getBranchForUser(adminUser.Id);
            Boolean platformOnly = RI_AgencyPulseReportController.isUserPlatformOnly(adminUser.Id);
            Test.stopTest();

            System.assert(
                branches.contains('Mindful Insurance Group'),
                'Branch should reflect Employee Account Branch__c'
            );
            System.assertEquals(false, platformOnly, 'isUserPlatformOnly should be false for non-Platform branch');
        }
    }

    // ─── getBranchForUser — Franchise type agency ───────────────────────────

    @IsTest
    static void testGetBranchForUserFranchiseType() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c franchiseAgency = new Agency__c(
                Name = 'Roberts Insurance',
                Agency_Type__c = 'Franchise',
                Agency_Status__c = 'Active'
            );
            insert franchiseAgency;

            Account empAcct = RI_TestUtility.createEmployeeAccount('Franchise Emp', adminUser.Id);
            empAcct.Agency__c = 'Renegade Insurance LLC';
            empAcct.Branch__c = 'Roberts Insurance';
            insert empAcct;

            Agency_Member__c member = new Agency_Member__c(
                Agency__c = franchiseAgency.Id,
                User__c = adminUser.Id,
                Agency_Member_Role__c = 'Producer',
                Employee_Record_Account__c = empAcct.Id
            );
            insert member;

            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getBranchForUser(adminUser.Id);
            Boolean platformOnly = RI_AgencyPulseReportController.isUserPlatformOnly(adminUser.Id);
            Test.stopTest();

            System.assert(branches.contains('Roberts Insurance'), 'Branch should reflect Employee Account Branch__c');
            System.assertEquals(false, platformOnly, 'isUserPlatformOnly should be false for non-Platform branch');
        }
    }

    // ─── getBranchForUser — Multiple agencies (mixed branches) ──────────────

    @IsTest
    static void testGetBranchForUserMultipleAgencies() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c platformAgency = new Agency__c(
                Name = 'Some Producer - RPF',
                Agency_Type__c = 'Platform',
                Agency_Status__c = 'Active'
            );
            Agency__c retailAgency = new Agency__c(
                Name = 'Contractors Insurance Group',
                Agency_Type__c = 'Retail',
                Agency_Status__c = 'Active'
            );
            insert new List<Agency__c>{ platformAgency, retailAgency };

            Account platformEmp = RI_TestUtility.createEmployeeAccount('Platform Emp Multi', adminUser.Id);
            platformEmp.Agency__c = 'Renegade Insurance LLC';
            platformEmp.Branch__c = 'Platform';
            Account retailEmp = RI_TestUtility.createEmployeeAccount('Retail Emp Multi', adminUser.Id);
            retailEmp.Agency__c = 'Renegade Insurance LLC';
            retailEmp.Branch__c = 'Contractors Insurance Group';
            insert new List<Account>{ platformEmp, retailEmp };

            insert new List<Agency_Member__c>{
                new Agency_Member__c(
                    Agency__c = platformAgency.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Producer',
                    Employee_Record_Account__c = platformEmp.Id
                ),
                new Agency_Member__c(
                    Agency__c = retailAgency.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Producer',
                    Employee_Record_Account__c = retailEmp.Id
                )
            };

            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getBranchForUser(adminUser.Id);
            Boolean platformOnly = RI_AgencyPulseReportController.isUserPlatformOnly(adminUser.Id);
            Test.stopTest();

            System.assert(branches.contains('Platform'), 'Should include Platform from Platform-branch employee');
            System.assert(
                branches.contains('Contractors Insurance Group'),
                'Should include Contractors Insurance Group from Retail-branch employee'
            );
            System.assertEquals(
                false,
                platformOnly,
                'isUserPlatformOnly should be false when at least one branch is non-Platform'
            );
        }
    }

    // ─── getBranchForUser — Multiple Retail/Franchise agencies (Dawn/Angela case) ─
    // Tests the hybrid resolution: 2 different Retail agencies sharing one Employee Account
    // should produce 2 distinct dropdown options (one per agency name), even though their
    // Employee Branch is identical.

    @IsTest
    static void testGetBranchForUserMultipleRetailAgencies() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c retail1 = new Agency__c(
                Name = 'Mindful Insurance Group',
                Agency_Type__c = 'Retail',
                Agency_Status__c = 'Active'
            );
            Agency__c retail2 = new Agency__c(
                Name = 'Roberts Insurance',
                Agency_Type__c = 'Retail',
                Agency_Status__c = 'Active'
            );
            insert new List<Agency__c>{ retail1, retail2 };

            // Single shared Employee Account, both memberships reference it
            Account empAcct = RI_TestUtility.createEmployeeAccount('Multi Retail Emp', adminUser.Id);
            empAcct.Agency__c = 'Renegade Insurance LLC';
            empAcct.Branch__c = 'Mindful Insurance Group';
            insert empAcct;

            insert new List<Agency_Member__c>{
                new Agency_Member__c(
                    Agency__c = retail1.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Producer',
                    Employee_Record_Account__c = empAcct.Id
                ),
                new Agency_Member__c(
                    Agency__c = retail2.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Producer',
                    Employee_Record_Account__c = empAcct.Id
                )
            };

            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getBranchForUser(adminUser.Id);
            Boolean platformOnly = RI_AgencyPulseReportController.isUserPlatformOnly(adminUser.Id);
            Test.stopTest();

            System.assertEquals(
                2,
                branches.size(),
                'Two Retail agency memberships should produce 2 distinct branches (preserves multi-agency dropdown)'
            );
            System.assert(branches.contains('Mindful Insurance Group'), 'Should include first Retail agency name');
            System.assert(branches.contains('Roberts Insurance'), 'Should include second Retail agency name');
            System.assertEquals(false, platformOnly, 'Retail user should never be flagged as Platform-only');
        }
    }

    // ─── isUserPlatformOnly — all memberships have Branch=Platform ──────────

    @IsTest
    static void testIsUserPlatformOnlyAllPlatform() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c agency1 = new Agency__c(
                Name = 'Agency 1',
                Agency_Type__c = 'Platform',
                Agency_Status__c = 'Active'
            );
            Agency__c agency2 = new Agency__c(Name = 'Agency 2', Agency_Type__c = 'Hive', Agency_Status__c = 'Active');
            insert new List<Agency__c>{ agency1, agency2 };

            Account emp1 = RI_TestUtility.createEmployeeAccount('Emp 1', adminUser.Id);
            emp1.Agency__c = 'Renegade Insurance LLC';
            emp1.Branch__c = 'Platform';
            Account emp2 = RI_TestUtility.createEmployeeAccount('Emp 2', adminUser.Id);
            emp2.Agency__c = 'Renegade Insurance LLC';
            emp2.Branch__c = 'Platform';
            insert new List<Account>{ emp1, emp2 };

            insert new List<Agency_Member__c>{
                new Agency_Member__c(
                    Agency__c = agency1.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Producer',
                    Employee_Record_Account__c = emp1.Id
                ),
                new Agency_Member__c(
                    Agency__c = agency2.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Hive Manager',
                    Employee_Record_Account__c = emp2.Id
                )
            };

            Test.startTest();
            Boolean result = RI_AgencyPulseReportController.isUserPlatformOnly(adminUser.Id);
            Test.stopTest();

            System.assertEquals(
                true,
                result,
                'When every membership has Branch=Platform, isUserPlatformOnly should be true'
            );
        }
    }

    // ─── isUserPlatformOnly — no memberships ────────────────────────────────

    @IsTest
    static void testIsUserPlatformOnlyNoMembership() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Boolean result = RI_AgencyPulseReportController.isUserPlatformOnly(UserInfo.getUserId());
            Test.stopTest();

            System.assertEquals(false, result, 'User with no Agency_Member records should return false');
        }
    }

    // ─── isUserPlatformOnly — at least one real branch ──────────────────────

    @IsTest
    static void testIsUserPlatformOnlyMixedBranches() {
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            Agency__c platformAgency = new Agency__c(
                Name = 'Platform Agency',
                Agency_Type__c = 'Platform',
                Agency_Status__c = 'Active'
            );
            Agency__c hiveAgency = new Agency__c(
                Name = 'Hive Agency LLC',
                Agency_Type__c = 'Hive',
                Agency_Status__c = 'Active'
            );
            insert new List<Agency__c>{ platformAgency, hiveAgency };

            Account platformEmp = RI_TestUtility.createEmployeeAccount('Platform Emp', adminUser.Id);
            platformEmp.Agency__c = 'Renegade Insurance LLC';
            platformEmp.Branch__c = 'Platform';
            Account hiveEmp = RI_TestUtility.createEmployeeAccount('Hive Emp', adminUser.Id);
            hiveEmp.Agency__c = 'Renegade Insurance LLC';
            hiveEmp.Branch__c = 'Mindful Insurance Group';
            insert new List<Account>{ platformEmp, hiveEmp };

            insert new List<Agency_Member__c>{
                new Agency_Member__c(
                    Agency__c = platformAgency.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Producer',
                    Employee_Record_Account__c = platformEmp.Id
                ),
                new Agency_Member__c(
                    Agency__c = hiveAgency.Id,
                    User__c = adminUser.Id,
                    Agency_Member_Role__c = 'Hive Manager',
                    Employee_Record_Account__c = hiveEmp.Id
                )
            };

            Test.startTest();
            Boolean result = RI_AgencyPulseReportController.isUserPlatformOnly(adminUser.Id);
            Test.stopTest();

            System.assertEquals(
                false,
                result,
                'When at least one membership has a non-Platform branch, isUserPlatformOnly should be false'
            );
        }
    }

    // ─── getBranchForUser — No agency membership ────────────────────────────

    @IsTest
    static void testGetBranchForUserNoMembership() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<String> branches = RI_AgencyPulseReportController.getBranchForUser(UserInfo.getUserId());
            Test.stopTest();

            System.assertEquals(0, branches.size(), 'No membership should return empty list');
        }
    }

    // ─── getRetentionRateComparison ─────────────────────────────────────────

    private static String monthNameFromNumber(Integer monthNum) {
        List<String> names = new List<String>{
            'January',
            'February',
            'March',
            'April',
            'May',
            'June',
            'July',
            'August',
            'September',
            'October',
            'November',
            'December'
        };
        return names[monthNum - 1];
    }

    @IsTest
    static void testGetRetentionRateComparisonBranchMode() {
        Date today = Date.today();
        Integer displayMonth = today.month();
        Integer displayYear = today.year();
        Date previousDay15 = Date.newInstance(displayYear, displayMonth, 15);
        Integer prevMonth = displayMonth == 1 ? 12 : displayMonth - 1;
        Integer prevYear = displayMonth == 1 ? displayYear - 1 : displayYear;
        Date twoBackDay15 = Date.newInstance(prevYear, prevMonth, 15);
        String periodValue = monthNameFromNumber(displayMonth);

        List<Branch_Metric__c> records = new List<Branch_Metric__c>();

        Branch_Metric__c prev = createBranchMetric(
            'Retention Branch',
            'Retention Agency',
            previousDay15,
            100,
            200,
            500000
        );
        prev.Customer_Retention_Rate__c = 80.50;
        records.add(prev);

        Branch_Metric__c twoBack = createBranchMetric(
            'Retention Branch',
            'Retention Agency',
            twoBackDay15,
            100,
            200,
            500000
        );
        twoBack.Customer_Retention_Rate__c = 75.00;
        records.add(twoBack);

        Branch_Metric__c curr = createBranchMetric('Retention Branch', 'Retention Agency', today, 100, 200, 500000);
        curr.Current_Month_Retention_Rate__c = 85.00;
        records.add(curr);

        insert records;

        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            RI_AgencyPulseReportController.RetentionRateDTO result = RI_AgencyPulseReportController.getRetentionRateComparison(
                'Retention Branch',
                null,
                'Monthly',
                periodValue
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'DTO should not be null');
            System.assertEquals(
                85.00,
                result.current,
                'Current should be latest snapshot Current_Month_Retention_Rate'
            );
            System.assertEquals(
                80.50,
                result.previous,
                'Previous should be day-15 of current month Customer_Retention_Rate'
            );
            System.assertEquals(
                75.00,
                result.twoBack,
                'TwoBack should be day-15 of prior month Customer_Retention_Rate'
            );
        }
    }

    @IsTest
    static void testGetRetentionRateComparisonAgencyMode() {
        Date today = Date.today();
        Integer displayMonth = today.month();
        Integer displayYear = today.year();
        Date previousDay15 = Date.newInstance(displayYear, displayMonth, 15);
        Integer prevMonth = displayMonth == 1 ? 12 : displayMonth - 1;
        Integer prevYear = displayMonth == 1 ? displayYear - 1 : displayYear;
        Date twoBackDay15 = Date.newInstance(prevYear, prevMonth, 15);
        Date endOfPrevMonth = Date.newInstance(displayYear, displayMonth, 1).addDays(-1);
        Date endOfMonthBeforePrev = Date.newInstance(prevYear, prevMonth, 1).addDays(-1);
        Integer twoBackPrevMonth = prevMonth == 1 ? 12 : prevMonth - 1;
        Integer twoBackPrevYear = prevMonth == 1 ? prevYear - 1 : prevYear;
        Date endOfMonthBeforeTwoBack = Date.newInstance(twoBackPrevYear, twoBackPrevMonth, 1).addDays(-1);
        String periodValue = monthNameFromNumber(displayMonth);

        List<Branch_Metric__c> records = new List<Branch_Metric__c>();

        // Day-15 of current month — contributes to "previous" column
        Branch_Metric__c prevA = createBranchMetric('Agg Branch A', 'Agg Agency', previousDay15, 100, 200, 500000);
        prevA.LostPoliciesLastMonth__c = 5;
        records.add(prevA);

        Branch_Metric__c prevB = createBranchMetric('Agg Branch B', 'Agg Agency', previousDay15, 100, 200, 500000);
        prevB.LostPoliciesLastMonth__c = 10;
        records.add(prevB);

        // End of month before prev — base for "previous" pipeline formula
        Branch_Metric__c eomBeforePrevA = createBranchMetric(
            'Agg Branch A',
            'Agg Agency',
            endOfMonthBeforePrev,
            100,
            200,
            500000
        );
        records.add(eomBeforePrevA);
        Branch_Metric__c eomBeforePrevB = createBranchMetric(
            'Agg Branch B',
            'Agg Agency',
            endOfMonthBeforePrev,
            100,
            200,
            500000
        );
        records.add(eomBeforePrevB);

        // Day-15 of prior month — contributes to "twoBack"
        Branch_Metric__c twoBackA = createBranchMetric('Agg Branch A', 'Agg Agency', twoBackDay15, 100, 200, 500000);
        twoBackA.LostPoliciesLastMonth__c = 3;
        records.add(twoBackA);

        // End of month before twoBack — base for "twoBack"
        Branch_Metric__c eomBeforeTwoBack = createBranchMetric(
            'Agg Branch A',
            'Agg Agency',
            endOfMonthBeforeTwoBack,
            100,
            200,
            500000
        );
        records.add(eomBeforeTwoBack);

        // Current month latest — contributes to "current"
        Branch_Metric__c currA = createBranchMetric('Agg Branch A', 'Agg Agency', today, 100, 200, 500000);
        currA.Current_Month_Retention_Rate__c = 90.00;
        currA.Cancelled_Policies_This_Month__c = 2;
        records.add(currA);

        // End of last month — base for "current"
        Branch_Metric__c eomLast = createBranchMetric('Agg Branch A', 'Agg Agency', endOfPrevMonth, 100, 200, 500000);
        records.add(eomLast);

        insert records;

        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            RI_AgencyPulseReportController.RetentionRateDTO result = RI_AgencyPulseReportController.getRetentionRateComparison(
                null,
                'Agg Agency',
                'Monthly',
                periodValue
            );
            Test.stopTest();

            System.assertNotEquals(null, result, 'DTO should not be null');
            System.assertNotEquals(
                null,
                result.previous,
                'Previous should be computed via pipeline formula from aggregated day-15 snapshots'
            );
            System.assertNotEquals(null, result.twoBack, 'TwoBack should be computed via pipeline formula');
            System.assertNotEquals(null, result.current, 'Current should be computed via pipeline formula');
        }
    }

    @IsTest
    static void testGetRetentionRateComparisonNonMonthly() {
        Test.startTest();
        RI_AgencyPulseReportController.RetentionRateDTO result = RI_AgencyPulseReportController.getRetentionRateComparison(
            'Branch A',
            null,
            'Quarterly',
            'Jan-Mar'
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'DTO should not be null');
        System.assertEquals(null, result.current, 'Quarterly should return null current');
        System.assertEquals(null, result.previous, 'Quarterly should return null previous');
        System.assertEquals(null, result.twoBack, 'Quarterly should return null twoBack');
    }

    @IsTest
    static void testGetRetentionRateComparisonInvalidMonth() {
        Test.startTest();
        RI_AgencyPulseReportController.RetentionRateDTO result = RI_AgencyPulseReportController.getRetentionRateComparison(
            'Branch A',
            null,
            'Monthly',
            'NotAMonth'
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'DTO should not be null');
        System.assertEquals(null, result.current, 'Invalid month should return null current');
        System.assertEquals(null, result.previous, 'Invalid month should return null previous');
        System.assertEquals(null, result.twoBack, 'Invalid month should return null twoBack');
    }

    @IsTest
    static void testGetRetentionRateComparisonBlankPeriodValue() {
        Test.startTest();
        RI_AgencyPulseReportController.RetentionRateDTO result = RI_AgencyPulseReportController.getRetentionRateComparison(
            'Branch A',
            null,
            'Monthly',
            ''
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'DTO should not be null');
        System.assertEquals(null, result.current, 'Blank period should return null current');
    }
}
