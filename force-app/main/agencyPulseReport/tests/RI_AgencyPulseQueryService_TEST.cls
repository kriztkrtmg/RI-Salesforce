/**
 * @description Test class for RI_AgencyPulseReportQueryService and RI_AgencyPulseBenchmarkService.
 * Tests live policy queries with branch and agency filtering.
 * Note: Policy data depends on org-specific record types, validation rules, and
 * dependent picklists. Tests verify method execution without errors and correct return types.
 * @author System
 * @date 2026
 */
@IsTest
private class RI_AgencyPulseQueryService_TEST {
    // ─── RI_AgencyPulseReportQueryService ───────────────────────────────────

    @IsTest
    static void testGetNewPoliciesBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getNewPolicies('TestBranch', null);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetNewPoliciesAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getNewPolicies(null, 'TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetNewPoliciesNoFilter() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getNewPolicies(null, null);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetLostPoliciesBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getLostPolicies('TestBranch', null);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetLostPoliciesAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getLostPolicies(null, 'TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetActivePoliciesMetricsBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getActivePoliciesMetrics(
                'TestBranch',
                null
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetActivePoliciesMetricsAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getActivePoliciesMetrics(
                null,
                'TestAgency'
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetLobBreakdownBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getLobBreakdown('TestBranch', null);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetLobBreakdownAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getLobBreakdown(null, 'TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetCarrierBreakdownBranchMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getCarrierBreakdown('TestBranch', null);
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetCarrierBreakdownAgencyMode() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseReportQueryService.getCarrierBreakdown(null, 'TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    // ─── RI_AgencyPulseBenchmarkService ─────────────────────────────────────

    @IsTest
    static void testGetOrgWidePoliciesAndPremium() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseBenchmarkService.getOrgWidePoliciesAndPremium();
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
            System.assert(results.size() > 0, 'Should return at least 1 aggregate row');
        }
    }

    @IsTest
    static void testGetOrgWideDepartmentPremium() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseBenchmarkService.getOrgWideDepartmentPremium();
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }
}
