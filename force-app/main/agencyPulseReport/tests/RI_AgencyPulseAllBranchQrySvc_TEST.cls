/**
 * @description Test class for RI_AgencyPulseAllBranchQueryService.
 * Tests department-chunked live policy queries for the All Branches agency view
 * and org-wide benchmark queries.
 * @author System
 * @date 2026
 */
@IsTest
private class RI_AgencyPulseAllBranchQrySvc_TEST {

    // ─── Live Policy Metrics ───────────────────────────────────────────────

    @IsTest
    static void testGetNewPoliciesCount() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Integer result = RI_AgencyPulseAllBranchQueryService.getNewPoliciesCount('TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return integer');
            System.assert(result >= 0, 'Count should be non-negative');
        }
    }

    @IsTest
    static void testGetNewPoliciesCountNullAgency() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Integer result = RI_AgencyPulseAllBranchQueryService.getNewPoliciesCount(null);
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return integer');
        }
    }

    @IsTest
    static void testGetLostPoliciesCount() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Integer result = RI_AgencyPulseAllBranchQueryService.getLostPoliciesCount('TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return integer');
            System.assert(result >= 0, 'Count should be non-negative');
        }
    }

    @IsTest
    static void testGetActivePoliciesMetrics() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, Object> result = RI_AgencyPulseAllBranchQueryService.getActivePoliciesMetrics('TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return map');
            System.assert(result.containsKey('totalActivePolicies'), 'Should have totalActivePolicies key');
            System.assert(result.containsKey('totalCustomers'), 'Should have totalCustomers key');
            System.assert(result.containsKey('totalActivePremium'), 'Should have totalActivePremium key');
        }
    }

    @IsTest
    static void testGetLobBreakdown() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseAllBranchQueryService.getLobBreakdown('TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    @IsTest
    static void testGetCarrierBreakdown() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            List<AggregateResult> results = RI_AgencyPulseAllBranchQueryService.getCarrierBreakdown('TestAgency');
            Test.stopTest();

            System.assertNotEquals(null, results, 'Should return list');
        }
    }

    // ─── Org-Wide Benchmarks ───────────────────────────────────────────────

    @IsTest
    static void testGetOrgWideBenchmarksPrimary() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, Object> result = RI_AgencyPulseAllBranchQueryService.getOrgWideBenchmarksPrimary();
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return map');
            System.assert(result.containsKey('personalPolicies'), 'Should have personalPolicies key');
            System.assert(result.containsKey('personalCustomers'), 'Should have personalCustomers key');
            System.assert(result.containsKey('personalPremium'), 'Should have personalPremium key');
        }
    }

    @IsTest
    static void testGetOrgWideBenchmarksSecondary() {
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        System.runAs(currentUser) {
            Test.startTest();
            Map<String, Object> result = RI_AgencyPulseAllBranchQueryService.getOrgWideBenchmarksSecondary();
            Test.stopTest();

            System.assertNotEquals(null, result, 'Should return map');
            System.assert(result.containsKey('otherPolicies'), 'Should have otherPolicies key');
            System.assert(result.containsKey('otherCustomers'), 'Should have otherCustomers key');
            System.assert(result.containsKey('otherPremium'), 'Should have otherPremium key');
            System.assert(result.containsKey('commercialPremium'), 'Should have commercialPremium key');
        }
    }
}
