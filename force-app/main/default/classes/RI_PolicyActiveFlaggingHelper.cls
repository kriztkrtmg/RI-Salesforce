/**
 * @description Helper class for managing the Active_Policy__c field on VRNA__Policy__c object.
 * This class provides methods to update the Active_Policy__c field based on various policy conditions
 * such as status, effective dates, and CCV status. Uses optimized static caching for record type lookups.
 *
 * @author Sandeep Sigdel
 * @last modified by Sandeep
 * @group Policy Management
 * @last modified on 2025-01-27
 */
public with sharing class RI_PolicyActiveFlaggingHelper {
    private static final Set<String> VALID_STATUSES = new Set<String>{
        'New',
        'Renewal',
        'Pending Cancellation',
        'Non-Renewed'
    };

    // Cache all record type developer names for Policy object
    private static final Map<Id, String> POLICY_RECORD_TYPE_DEVELOPER_NAMES = RI_ObjectUtils.getAllRecordTypeDeveloperNames(
        'VRNA__Policy__c'
    );

    /**
     * @description Evaluates and updates the Active_Policy__c field based on the following conditions:
     * 1. VRNA__Status__c is New, Renewal, Pending Cancellation, or Non-Renewed
     * 2. Current date is between Effective Date and Expiration Date
     * 3. CCV_Policy__c is False
     *
     * @param newList List of new or updated policies to evaluate
     * @param historyMap Map of old policy records (null for insert operations)
     * @throws AuraHandledException if user lacks required permissions
     */
    public static void evaluateActivePolicy(List<VRNA__Policy__c> newList, Map<Id, VRNA__Policy__c> historyMap) {
        if (newList == null || newList.isEmpty()) {
            return;
        }

        validatePermissions();
        evaluatePolicies(newList, historyMap);
    }

    /**
     * @description Gets the describe result for VRNA__Policy__c object
     * @return DescribeSObjectResult The describe result
     */
    private static DescribeSObjectResult getPolicyDescribe() {
        return Schema.getGlobalDescribe().get('VRNA__Policy__c').getDescribe();
    }

    /**
     * @description Gets the describe result for Active_Policy__c field
     * @return DescribeFieldResult The describe result
     */
    private static DescribeFieldResult getActivePolicyFieldDescribe() {
        return Schema.getGlobalDescribe()
            .get('VRNA__Policy__c')
            .getDescribe()
            .fields
            .getMap()
            .get('Active_Policy__c')
            .getDescribe();
    }

    /**
     * @description Validates if the current user has sufficient permissions to update policies
     * @throws AuraHandledException If the user lacks required permissions
     */
    private static void validatePermissions() {
        DescribeSObjectResult policyDescribe = getPolicyDescribe();
        DescribeFieldResult activePolicyFieldDescribe = getActivePolicyFieldDescribe();

        if (!policyDescribe.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update policies');
        }

        if (!activePolicyFieldDescribe.isUpdateable()) {
            throw new AuraHandledException('Insufficient field-level permissions');
        }
    }

    /**
     * @description Evaluates and updates the active status for each policy
     * @param policies List of policies to evaluate
     * @param historyMap Map of old policy records
     */
    private static void evaluatePolicies(List<VRNA__Policy__c> policies, Map<Id, VRNA__Policy__c> historyMap) {
        for (VRNA__Policy__c policy : policies) {
            if (shouldSkipEvaluation(policy, historyMap)) {
                continue;
            }

            policy.Active_Policy__c = isPolicyEligibleForActive(policy);
        }
    }

    /**
     * @description Determines if the policy evaluation should be skipped
     * @param policy Current policy record
     * @param historyMap Map of old policy records
     * @return Boolean True if evaluation should be skipped
     */
    private static Boolean shouldSkipEvaluation(VRNA__Policy__c policy, Map<Id, VRNA__Policy__c> historyMap) {
        if (historyMap == null) {
            return false;
        }

        VRNA__Policy__c oldPolicy = historyMap.get(policy.Id);
        if (oldPolicy == null) {
            return false;
        }

        return policy.VRNA__Status__c == oldPolicy.VRNA__Status__c &&
            policy.VRNA__Effective_Date__c == oldPolicy.VRNA__Effective_Date__c &&
            policy.VRNA__Expiration_Date__c == oldPolicy.VRNA__Expiration_Date__c &&
            policy.CCV_Policy__c == oldPolicy.CCV_Policy__c;
    }

    /**
     * @description Determines if a policy is eligible to be marked as active
     * @param policy The policy to evaluate
     * @return Boolean True if the policy is eligible to be active
     */
    private static Boolean isPolicyEligibleForActive(VRNA__Policy__c policy) {
        return isWrittenRecordType(policy.RecordTypeId) &&
            !isCCVPolicy(policy) &&
            isValidPolicyStatus(policy.VRNA__Status__c) &&
            isWithinPolicyPeriod(policy);
    }

    /**
     * @description Checks if the record type is a Written record type
     * @param recordTypeId The record type ID to check
     * @return Boolean True if the record type starts with 'Written'
     */
    private static Boolean isWrittenRecordType(Id recordTypeId) {
        if (recordTypeId == null) {
            return false;
        }
        String developerName = POLICY_RECORD_TYPE_DEVELOPER_NAMES.get(recordTypeId);
        return developerName != null && developerName.startsWith('Written');
    }

    /**
     * @description Checks if the policy is a CCV policy
     * @param policy The policy to check
     * @return Boolean True if the policy is a CCV policy
     */
    private static Boolean isCCVPolicy(VRNA__Policy__c policy) {
        return policy.CCV_Policy__c;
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

    /**
     * @description Checks if the policy status is valid
     * @param status Policy status to check
     * @return Boolean True if status is valid
     */
    private static Boolean isValidPolicyStatus(String status) {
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
