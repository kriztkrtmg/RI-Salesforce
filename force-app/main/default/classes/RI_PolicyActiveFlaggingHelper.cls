/**
 * @description Helper class for managing the Active_Policy__c field on VRNA__Policy__c object.
 * This class provides methods to update the Active_Policy__c field based on various policy conditions
 * such as status, effective dates, and CCV status.
 *
 * @author Sandeep Sigdel
 * @date 2025-06-16
 */
public with sharing class RI_PolicyActiveFlaggingHelper {
    private static final Set<String> VALID_STATUSES = new Set<String>{
        'New',
        'Renewal',
        'Pending Cancellation',
        'Non-Renewed'
    };

    /**
     * @description Evaluates and updates the Active_Policy__c field based on the following conditions:
     * 1. VRNA__Status__c is New, Renewal, Pending Cancellation, or Non-Renewed
     * 2. Current date is between Effective Date and Expiration Date
     * 3. CCV_Policy__c is False
     *
     * @param newList List of new or updated policies to evaluate
     */
    public static void evaluateActivePolicy(List<VRNA__Policy__c> newList) {
        if (newList == null || newList.isEmpty()) {
            return;
        }

        Map<Id, VRNA__Policy__c> oldMap = getOldPolicyMap();
        Date today = Date.today();

        for (VRNA__Policy__c policy : newList) {
            if (shouldSkipEvaluation(policy, oldMap)) {
                continue;
            }
            policy.Active_Policy__c = evaluatePolicyStatus(policy, today);
        }
    }

    /**
     * @description Gets the map of old policies based on trigger context
     * @return Map<Id, VRNA__Policy__c> Map of old policies
     */
    private static Map<Id, VRNA__Policy__c> getOldPolicyMap() {
        return Trigger.isInsert ? new Map<Id, VRNA__Policy__c>() : (Map<Id, VRNA__Policy__c>) Trigger.oldMap;
    }

    /**
     * @description Determines if the policy evaluation should be skipped
     * @param policy Current policy record
     * @param oldMap Map of old policy records
     * @return Boolean True if evaluation should be skipped
     */
    private static Boolean shouldSkipEvaluation(VRNA__Policy__c policy, Map<Id, VRNA__Policy__c> oldMap) {
        if (Trigger.isInsert) {
            return false;
        }

        VRNA__Policy__c oldPolicy = oldMap.get(policy.Id);
        if (oldPolicy == null) {
            return false;
        }

        return policy.VRNA__Status__c == oldPolicy.VRNA__Status__c &&
            policy.VRNA__Effective_Date__c == oldPolicy.VRNA__Effective_Date__c &&
            policy.VRNA__Expiration_Date__c == oldPolicy.VRNA__Expiration_Date__c &&
            policy.CCV_Policy__c == oldPolicy.CCV_Policy__c;
    }

    /**
     * @description Evaluates if a policy should be marked as active based on all conditions
     * @param policy Policy record to evaluate
     * @param today Current date
     * @return Boolean True if policy should be active
     */
    private static Boolean evaluatePolicyStatus(VRNA__Policy__c policy, Date today) {
        return isValidStatus(policy.VRNA__Status__c) && isInDateRange(policy, today) && isNotCCV(policy);
    }

    /**
     * @description Checks if the policy status is valid
     * @param status Policy status to check
     * @return Boolean True if status is valid
     */
    private static Boolean isValidStatus(String status) {
        return VALID_STATUSES.contains(status);
    }

    /**
     * @description Checks if the current date is within the policy's effective and expiration dates
     * @param policy Policy record to check
     * @param today Current date
     * @return Boolean True if current date is within range
     */
    private static Boolean isInDateRange(VRNA__Policy__c policy, Date today) {
        return policy.VRNA__Effective_Date__c != null &&
            policy.VRNA__Expiration_Date__c != null &&
            policy.VRNA__Effective_Date__c <= today &&
            today <= policy.VRNA__Expiration_Date__c;
    }

    /**
     * @description Checks if the policy is not a CCV policy
     * @param policy Policy record to check
     * @return Boolean True if policy is not CCV
     */
    private static Boolean isNotCCV(VRNA__Policy__c policy) {
        return !policy.CCV_Policy__c;
    }
}
