/**
 * @description Query service for org-wide benchmark metrics used in the Agency Pulse Report
 * Peer Benchmarks section. Calculates organisation-wide values from live VRNA__Policy__c
 * records so that branch performance can be compared against the whole book of business.
 * No branch filter is ever applied — these are intentionally org-wide figures.
 * All queries use bind-safe dynamic SOQL; suppression is justified.
 * @author System
 * @date 2026
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public without sharing class RI_AgencyPulseBenchmarkService {
    // ─────────────────────────────────────────────────────────────────────────
    // Access guard
    // ─────────────────────────────────────────────────────────────────────────

    private static void checkPolicyAccess() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Policy records.');
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Shared org-wide WHERE clause — active policies, no branch filter
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Builds the org-wide active-policy WHERE clause.
     * Identical conditions to RI_AgencyPulseReportQueryService.buildBaseWhereClause(null, true)
     * but intentionally never accepts a branch argument.
     * @return Assembled WHERE clause string (no leading "WHERE")
     */
    private static String buildOrgWideWhereClause() {
        return String.join(
            new List<String>{
                'CCV_Policy__c = false',
                'VRNA__Branch__c != null',
                'VRNA__Account_Manager__r.Is_Test_User__c = false',
                'Customer_Service_Representative__r.Is_Test_User__c = false',
                'VRNA__Primary_Producer__r.Is_Test_User__c = false',
                'CreatedBy.Is_Test_User__c = false',
                'VRNA__Effective_Date__c < TODAY',
                'VRNA__Expiration_Date__c >= TODAY',
                '(VRNA__Cancellation_Date__c >= TODAY OR VRNA__Cancellation_Date__c = null)',
                'RecordType.DeveloperName LIKE \'Written%\'',
                'VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\')',
                'VRNA__Status__c IN (' +
                '\'Pending Cancellation\', \'Written (Sold)\', \'Renewal\', ' +
                '\'New\', \'Cancelled\', \'Non-Renewed\', \'Pending\', \'Rewritten\', \'\')'
            },
            ' AND '
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Public query methods
    // ─────────────────────────────────────────────────────────────────────────

    /**
     * @description Org-wide active policy count, distinct customer count, and total
     * annualized premium — used to derive Policies Per Customer and Premium Per Customer.
     * Alias keys: policyCount, customerCount, totalPremium
     * @return Single-row AggregateResult list
     */
    public static List<AggregateResult> getOrgWidePoliciesAndPremium() {
        checkPolicyAccess();
        String q =
            'SELECT COUNT(Id) policyCount,' +
            ' COUNT_DISTINCT(VRNA__Account__c) customerCount,' +
            ' SUM(Calculated_Annualized_Premium__c) totalPremium' +
            ' FROM VRNA__Policy__c' +
            ' WHERE ' +
            buildOrgWideWhereClause();
        return Database.query(q);
    }

    /**
     * @description Org-wide annualized premium grouped by department — used to derive
     * Personal / Commercial split percentages.
     * Alias keys: dept, deptPremium
     * @return AggregateResult list with one row per VRNA__Department__c value
     */
    public static List<AggregateResult> getOrgWideDepartmentPremium() {
        checkPolicyAccess();
        String q =
            'SELECT VRNA__Department__c dept,' +
            ' SUM(Calculated_Annualized_Premium__c) deptPremium' +
            ' FROM VRNA__Policy__c' +
            ' WHERE ' +
            buildOrgWideWhereClause() +
            ' AND VRNA__Department__c != null' +
            ' GROUP BY VRNA__Department__c';
        return Database.query(q);
    }
}
