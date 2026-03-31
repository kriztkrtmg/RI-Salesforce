/**
 * @description Helper class for managing the Active_Policy__c field on VRNA__Policy__c object.
 * This class provides methods to update the Active_Policy__c field based on various policy conditions
 * such as status, effective dates, and CCV status.
 *
 * @author Sandeep Sigdel
 * @last modified by Sandeep
 * @group Policy Management
 * @last modified on 2025-01-27
 */
public with sharing class RI_PolicyActiveFlaggingHelper {
    public class PolicyAccessException extends Exception {
    }

    @TestVisible
    public static final Set<String> VALID_STATUSES = new Set<String>{
        'New',
        'Renewal',
        'Pending Cancellation',
        'Non-Renewed'
    };

    /**
     * @description Evaluates and updates the Active_Policy__c field for policies.
     * For INSERT operations, pass null as oldPolicies.
     * For UPDATE operations, pass the old policy records for optimization.
     *
     * @param oldPolicies List of old policy records (null for insert operations)
     * @param newPolicies List of new policy records
     */
    public static void evaluateAndUpdateActiveFlag(
        List<VRNA__Policy__c> oldPolicies,
        List<VRNA__Policy__c> newPolicies
    ) {
        if (newPolicies == null || newPolicies.isEmpty()) {
            return;
        }

        // Determine which policies need processing
        List<Id> policyIdsToProcess = getRelevantPolicyIds(oldPolicies, newPolicies);

        if (policyIdsToProcess.isEmpty()) {
            return;
        }

        // Query latest state and update
        updateActiveFlags(policyIdsToProcess);
    }

    /**
     * @description Determines which policies need processing based on field changes
     * @param oldPolicies List of old policy records
     * @param newPolicies List of new policy records
     * @return List<Id> List of policy IDs that need processing
     */
    private static List<Id> getRelevantPolicyIds(List<VRNA__Policy__c> oldPolicies, List<VRNA__Policy__c> newPolicies) {
        List<Id> relevantPolicyIds = new List<Id>();

        // If no old policies (INSERT), process all
        if (oldPolicies == null) {
            for (VRNA__Policy__c policy : newPolicies) {
                relevantPolicyIds.add(policy.Id);
            }
            return relevantPolicyIds;
        }

        // For UPDATE, only process if relevant fields changed
        Map<Id, VRNA__Policy__c> oldPolicyMap = new Map<Id, VRNA__Policy__c>(oldPolicies);

        for (VRNA__Policy__c newPolicy : newPolicies) {
            VRNA__Policy__c oldPolicy = oldPolicyMap.get(newPolicy.Id);

            // Process if relevant fields changed
            if (
                oldPolicy == null ||
                newPolicy.VRNA__Status__c != oldPolicy.VRNA__Status__c ||
                newPolicy.VRNA__Effective_Date__c != oldPolicy.VRNA__Effective_Date__c ||
                newPolicy.VRNA__Expiration_Date__c != oldPolicy.VRNA__Expiration_Date__c ||
                newPolicy.CCV_Policy__c != oldPolicy.CCV_Policy__c
            ) {
                relevantPolicyIds.add(newPolicy.Id);
            }
        }

        return relevantPolicyIds;
    }

    /**
     * @description Queries and updates the Active_Policy__c field for the given policy IDs
     * @param policyIds List of policy IDs to process
     */
    private static void updateActiveFlags(List<Id> policyIds) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new PolicyAccessException('User does not have permission to read policy records.');
        }

        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                CCV_Policy__c,
                Active_Policy__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
        ];

        List<VRNA__Policy__c> toUpdate = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c policy : policies) {
            Boolean isActive = isPolicyEligibleForActive(policy);
            if (policy.Active_Policy__c != isActive) {
                policy.Active_Policy__c = isActive;
                toUpdate.add(policy);
            }
        }

        if (!toUpdate.isEmpty()) {
            if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                throw new PolicyAccessException('User does not have permission to update policy records.');
            }
            update toUpdate;
        }
    }

    /**
     * @description Determines if a policy is eligible to be marked as active
     * @param policy The policy to evaluate
     * @return Boolean True if the policy is eligible to be active
     */
    private static Boolean isPolicyEligibleForActive(VRNA__Policy__c policy) {
        return isValidPolicyStatus(policy.VRNA__Status__c) && !policy.CCV_Policy__c && isWithinPolicyPeriod(policy);
    }

    /**
     * @description Checks if the policy status is valid
     * @param status Policy status to check
     * @return Boolean True if status is valid
     */
    private static Boolean isValidPolicyStatus(String status) {
        return VALID_STATUSES.contains(status);
    }

    /**
     * @description Checks if the policy is within its effective period
     * @param policy The policy to check
     * @return Boolean True if the current date is within the policy period
     */
    private static Boolean isWithinPolicyPeriod(VRNA__Policy__c policy) {
        if (policy.VRNA__Effective_Date__c == null || policy.VRNA__Expiration_Date__c == null) {
            return false;
        }
        Date currentDate = Date.today();
        return currentDate >= policy.VRNA__Effective_Date__c && currentDate <= policy.VRNA__Expiration_Date__c;
    }
}
