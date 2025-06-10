/**
 * @description Helper class for policy risk flagging
 */
public with sharing class RI_PolicyRiskFlagging {
    /**
     * @description Evaluates and flags payment-related risks for policies
     * @param currentPolicies List of policies to evaluate
     */
    public static void evaluateAndFlagPaymentRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
        Map<Id, Id> currentToPriorPolicyIds = new Map<Id, Id>();

        // Filter policies that have prior expired policies and initial premium amounts
        for (VRNA__Policy__c policy : currentPolicies) {
            if (policy.VRNA__Prior_Expired_Policy__c != null && policy.VRNA__Initial_Premium_Amount__c != null) {
                currentToPriorPolicyIds.put(policy.Id, policy.VRNA__Prior_Expired_Policy__c);
            }
        }

        if (currentToPriorPolicyIds.isEmpty()) {
            return;
        }

        // Fetch necessary data
        Map<Id, VRNA__Policy__c> priorPoliciesMap = RI_PaymentRelatedRiskFlaggingHelper.fetchPriorPolicies(
            currentToPriorPolicyIds.values()
        );
        Map<Id, Boolean> priorPolicyHasPCH = RI_PaymentRelatedRiskFlaggingHelper.fetchPCHRecords(
            priorPoliciesMap.keySet()
        );

        // Process and update risk flags
        RI_PaymentRelatedRiskFlaggingHelper.updatePaymentRelatedRiskFlags(
            currentPolicies,
            priorPoliciesMap,
            priorPolicyHasPCH
        );
    }

    /**
     * @description Evaluates and flags engagement-related risks for policies
     * @param currentPolicies List of policies to evaluate
     */
    public static void evaluateAndFlagEngagementRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
        Set<Id> accountIds = new Set<Id>();

        // Extract account IDs from policies
        for (VRNA__Policy__c policy : currentPolicies) {
            accountIds.add(policy.VRNA__Account__c);
        }

        // Return early if no account IDs found
        if (accountIds.isEmpty()) {
            return;
        }

        Map<Id, Account> accountsMap = RI_EngagementRelatedRiskFlaggingHelper.fetchPoliciesRelatedAccounts(accountIds);
        Map<Id, List<Contact>> accountContactsMap = RI_EngagementRelatedRiskFlaggingHelper.fetchAccountContactsMap(
            accountIds
        );
        RI_EngagementRelatedRiskFlaggingHelper.updateEngagementRelatedRiskFlags(
            currentPolicies,
            accountsMap,
            accountContactsMap
        );
    }

    /**
     * @description Evaluates and flags claims-related risks
     * @param currentClaims List of claims to evaluate
     */
    public static void evaluateAndFlagClaimsRelatedRisk(List<VRNA__Claims__c> currentClaims) {
        Set<Id> policyIds = new Set<Id>();

        // Extract policy IDs from claims
        for (VRNA__Claims__c claim : currentClaims) {
            if (claim.VRNA__Policy__c != null) {
                policyIds.add(claim.VRNA__Policy__c);
            }
        }

        if (policyIds.isEmpty()) {
            return;
        }

        // Fetch and process claims data
        Map<Id, List<VRNA__Claims__c>> policiesToAllRelatedClaims = RI_ClaimsRelatedRiskFlaggingHelper.fetchPoliciesToAllRelatedClaims(
            policyIds
        );
        Map<Id, VRNA__Policy__c> policiesMap = RI_ClaimsRelatedRiskFlaggingHelper.fetchClaimsRelatedPolicies(
            policiesToAllRelatedClaims.keySet()
        );
        RI_ClaimsRelatedRiskFlaggingHelper.updateClaimsRelatedRiskFlags(policiesToAllRelatedClaims, policiesMap);
    }

    /**
     * @description Evaluates and flags coverage-related risks
     * @param currentPolicies List of policies to evaluate
     */
    public static void evaluateAndFlagCoverageRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
        RI_CoverageRelatedRiskFlaggingHelper.updateCoverageRelatedRiskFlags(currentPolicies);
    }

    /**
     * @description Evaluates and flags carrier-related risks
     * @param currentPolicies List of policies to evaluate
     */
    public static void evaluateAndFlagCarrierRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
        RI_CarrierRelatedRiskFlaggingHelper.updateCarrierRelatedRiskFlags(currentPolicies);
    }

    /**
     * @description Evaluates and flags people-related risks
     * @param currentPolicies List of policies to evaluate
     */
    public static void evaluateAndFlagPeopleRelatedRisk(List<VRNA__Policy__c> currentPolicies) {
        RI_PeopleRelatedRiskFlaggingHelper.updatePeopleRelatedRiskFlags(currentPolicies);
    }
}
