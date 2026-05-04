/**
 * @description Helper class for payment-related risk flagging.
 *
 * Currently a no-op invoked from RI_PolicyRiskFlaggingScheduler so the
 * orchestration chain remains intact for future Payment-related automated flags.
 *
 * Non_Payment_History is populated in real-time by the
 * Policy_Change_Request_Non_Payment record-triggered flow (on
 * VRNA__Change_Request_Endorsement__c). The scheduler-side implementation
 * is preserved below as a comment block — re-enable it as a backup sweep
 * if the flow is ever deactivated or its real-time guarantees fail.
 *
 * Premium increase flag computation (Premium_Increase_0_to_14, _15_to_24,
 * _Greater_Than_25, _Without_Endorsement) was disabled when those picklist values
 * were retired. The categorical brackets are being replaced by the continuous
 * Renewal_Price_Increase__c formula plus Branch_Settings__mdt threshold under
 * VRNA-11534. The original implementation is also preserved at the bottom of
 * this file as a comment block.
 */
public with sharing class RI_PaymentRelatedRiskFlaggingHelper {
    /**
     * @description Processes payment-related risk flags for a list of policies.
     * Currently a no-op — see class header for context.
     *
     * @param scope List of policies to evaluate
     * @param policiesToUpdate Map of policies to update
     * @return Map of policies to update (unchanged)
     */
    public static Map<Id, VRNA__Policy__c> processPaymentRelatedRiskFlags(
        List<VRNA__Policy__c> scope,
        Map<Id, VRNA__Policy__c> policiesToUpdate
    ) {
        // Non_Payment_History is now flow-driven (Policy_Change_Request_Non_Payment).
        // Re-enable the implementation in the comment block below as a sweep if needed.
        return policiesToUpdate;
    }

    /*
     * --------------------------------------------------------------------------
     * Non_Payment_History scheduler-side implementation. Re-enable as a backup
     * sweep if the flow Policy_Change_Request_Non_Payment is deactivated or
     * fails to populate the flag in real time.
     * --------------------------------------------------------------------------
     *
     * private static final String FLAG_NON_PAYMENT_HISTORY = 'Non_Payment_History';
     *
     * public static Map<Id, VRNA__Policy__c> processPaymentRelatedRiskFlagsSchedulerSweep(
     *     List<VRNA__Policy__c> scope,
     *     Map<Id, VRNA__Policy__c> policiesToUpdate
     * ) {
     *     if (scope == null || scope.isEmpty()) {
     *         return policiesToUpdate;
     *     }
     *
     *     Set<Id> policyIdsWithNonPaymentCancellation = getPoliciesWithNonPaymentCancellation(scope);
     *
     *     for (VRNA__Policy__c policy : scope) {
     *         Set<String> existingFlags = new Set<String>();
     *         if (!String.isBlank(policy.Payment_Related_Risk__c)) {
     *             existingFlags.addAll(policy.Payment_Related_Risk__c.split(';'));
     *         }
     *
     *         Boolean shouldAdd =
     *             policyIdsWithNonPaymentCancellation.contains(policy.Id) &&
     *             !existingFlags.contains(FLAG_NON_PAYMENT_HISTORY);
     *
     *         if (shouldAdd) {
     *             Set<String> newFlags = new Set<String>(existingFlags);
     *             newFlags.add(FLAG_NON_PAYMENT_HISTORY);
     *             List<String> sorted = new List<String>(newFlags);
     *             sorted.sort();
     *             VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
     *                 policy.Id, policiesToUpdate
     *             );
     *             updatedPolicy.Payment_Related_Risk__c = String.join(sorted, ';');
     *         }
     *     }
     *     return policiesToUpdate;
     * }
     *
     * private static Set<Id> getPoliciesWithNonPaymentCancellation(List<VRNA__Policy__c> scope) {
     *     Set<Id> result = new Set<Id>();
     *     Set<Id> policyIds = new Set<Id>();
     *     for (VRNA__Policy__c policy : scope) {
     *         policyIds.add(policy.Id);
     *     }
     *     if (policyIds.isEmpty()) return result;
     *     if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) return result;
     *
     *     for (VRNA__Change_Request_Endorsement__c pch : [
     *         SELECT VRNA__Policy__c
     *         FROM VRNA__Change_Request_Endorsement__c
     *         WHERE VRNA__Policy__c IN :policyIds
     *         AND VRNA__Type__c = 'Cancellation'
     *         AND VRNA__Cancellation_Reason__c = 'Non-Payment'
     *     ]) {
     *         result.add(pch.VRNA__Policy__c);
     *     }
     *     return result;
     * }
     */

    /*
     * --------------------------------------------------------------------------
     * Premium-increase implementation preserved below. Re-enable under VRNA-11534
     * once Renewal_Price_Increase__c + Branch_Settings__mdt replacement lands.
     * --------------------------------------------------------------------------
     *
     * public static Map<Id, VRNA__Policy__c> processPaymentRelatedRiskFlagsLegacy(
     *     List<VRNA__Policy__c> scope,
     *     Map<Id, VRNA__Policy__c> policiesToUpdate
     * ) {
     *     if (scope == null || scope.isEmpty()) {
     *         return policiesToUpdate;
     *     }
     *
     *     Map<Id, VRNA__Policy__c> scopeFiltered = filterScope(scope);
     *
     *     if (scopeFiltered.isEmpty()) {
     *         return policiesToUpdate;
     *     }
     *
     *     Map<Id, Boolean> priorExpiredPolicyHasPCH = fetchPCHRecords(scopeFiltered.keySet());
     *
     *     for (Id priorExpiredPolicyId : scopeFiltered.keySet()) {
     *         VRNA__Policy__c currentPolicy = scopeFiltered.get(priorExpiredPolicyId);
     *         Set<String> newFlags = evaluatePaymentRelatedRiskFlags(currentPolicy, priorExpiredPolicyHasPCH);
     *         String existingFlags = currentPolicy.Payment_Related_Risk__c;
     *
     *         if (RI_PolicyRiskFlagging.isNotEqual(newFlags, existingFlags)) {
     *             List<String> newRiskFlags = new List<String>(newFlags);
     *             newRiskFlags.sort();
     *             String newSortedRiskFlags = String.join(newRiskFlags, ';');
     *
     *             VRNA__Policy__c updatedPolicy = RI_PolicyRiskFlagging.getOrCreateUpdatedPolicy(
     *                 currentPolicy.Id,
     *                 policiesToUpdate
     *             );
     *             updatedPolicy.Payment_Related_Risk__c = newSortedRiskFlags;
     *         }
     *     }
     *
     *     return policiesToUpdate;
     * }
     *
     * private static Map<Id, VRNA__Policy__c> filterScope(List<VRNA__Policy__c> scope) {
     *     Map<Id, VRNA__Policy__c> scopeFiltered = new Map<Id, VRNA__Policy__c>();
     *     for (VRNA__Policy__c policy : scope) {
     *         if (
     *             policy.VRNA__Prior_Expired_Policy__c != null &&
     *             policy.VRNA__Initial_Premium_Amount__c != null &&
     *             (policy.VRNA__Prior_Expired_Policy__r.VRNA__Current_Annual_Premium__c != null ||
     *             policy.VRNA__Prior_Expired_Policy__r.VRNA__Annualized_Premium__c != null)
     *         ) {
     *             scopeFiltered.put(policy.VRNA__Prior_Expired_Policy__c, policy);
     *         }
     *     }
     *     return scopeFiltered;
     * }
     *
     * private static Map<Id, Boolean> fetchPCHRecords(Set<Id> policyIds) {
     *     Map<Id, Boolean> policyHasPCH = new Map<Id, Boolean>();
     *
     *     if (Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
     *         for (VRNA__Change_Request_Endorsement__c pch : [
     *             SELECT VRNA__Policy__c
     *             FROM VRNA__Change_Request_Endorsement__c
     *             WHERE
     *                 VRNA__Policy__c IN :policyIds
     *                 AND VRNA__Type__c = 'Endorsement'
     *                 AND VRNA__Status__c = 'Finished'
     *                 AND VRNA__Is_Pushed__c = TRUE
     *         ]) {
     *             if (!policyHasPCH.containsKey(pch.VRNA__Policy__c)) {
     *                 policyHasPCH.put(pch.VRNA__Policy__c, true);
     *             }
     *         }
     *     }
     *
     *     return policyHasPCH;
     * }
     *
     * private static Set<String> evaluatePaymentRelatedRiskFlags(
     *     VRNA__Policy__c currentPolicy,
     *     Map<Id, Boolean> priorExpiredPolicyHasPCH
     * ) {
     *     Set<String> riskFlags = new Set<String>();
     *
     *     if (currentPolicy == null) {
     *         return riskFlags;
     *     }
     *
     *     if (!String.isBlank(currentPolicy.Payment_Related_Risk__c)) {
     *         riskFlags.addAll(currentPolicy.Payment_Related_Risk__c.split(';'));
     *     }
     *
     *     riskFlags.removeAll(
     *         new Set<String>{
     *             'Premium_Increase_0_to_14',
     *             'Premium_Increase_15_to_24',
     *             'Premium_Increase_Greater_Than_25',
     *             'Premium_Increase_Without_Endorsement'
     *         }
     *     );
     *
     *     applyPremiumFlags(riskFlags, currentPolicy, priorExpiredPolicyHasPCH);
     *
     *     return riskFlags;
     * }
     *
     * private static void applyPremiumFlags(
     *     Set<String> riskFlags,
     *     VRNA__Policy__c currentPolicy,
     *     Map<Id, Boolean> priorExpiredPolicyHasPCH
     * ) {
     *     Decimal premiumIncrease = calculatePremiumIncrease(currentPolicy);
     *
     *     if (premiumIncrease > 0 && premiumIncrease < 15) {
     *         riskFlags.add('Premium_Increase_0_to_14');
     *     } else if (premiumIncrease >= 15 && premiumIncrease < 25) {
     *         riskFlags.add('Premium_Increase_15_to_24');
     *         addWithoutEndorsementIfRequired(riskFlags, currentPolicy, priorExpiredPolicyHasPCH);
     *     } else if (premiumIncrease >= 25) {
     *         riskFlags.add('Premium_Increase_Greater_Than_25');
     *         addWithoutEndorsementIfRequired(riskFlags, currentPolicy, priorExpiredPolicyHasPCH);
     *     }
     * }
     *
     * private static Decimal calculatePremiumIncrease(VRNA__Policy__c currentPolicy) {
     *     Decimal priorPremium = currentPolicy.VRNA__Prior_Expired_Policy__r.VRNA__Current_Annual_Premium__c;
     *
     *     if (priorPremium == null || priorPremium == 0) {
     *         priorPremium = currentPolicy.VRNA__Prior_Expired_Policy__r.VRNA__Annualized_Premium__c;
     *     }
     *
     *     if (priorPremium == null || priorPremium == 0) {
     *         return 0;
     *     }
     *
     *     return ((currentPolicy.VRNA__Initial_Premium_Amount__c - priorPremium) / priorPremium) * 100;
     * }
     *
     * private static void addWithoutEndorsementIfRequired(
     *     Set<String> riskFlags,
     *     VRNA__Policy__c currentPolicy,
     *     Map<Id, Boolean> priorExpiredPolicyHasPCH
     * ) {
     *     if (!priorExpiredPolicyHasPCH.containsKey(currentPolicy.VRNA__Prior_Expired_Policy__c)) {
     *         riskFlags.add('Premium_Increase_Without_Endorsement');
     *     }
     * }
     */
}
