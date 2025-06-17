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
     * @throws AuraHandledException if user lacks required permissions
     */
    public static void evaluateActivePolicy(List<VRNA__Policy__c> newList) {
        if (newList == null || newList.isEmpty()) {
            return;
        }

        validatePermissions();
        Map<Id, String> recordTypeNames = getRecordTypeNames(newList);
        evaluatePolicies(newList, recordTypeNames);
    }

    /**
     * @description Validates all required permissions for the operation
     * @throws AuraHandledException if user lacks required permissions
     */
    private static void validatePermissions() {
        // Check object-level permissions
        Schema.DescribeSObjectResult policyDescribe = VRNA__Policy__c.SObjectType.getDescribe();
        if (!policyDescribe.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update policies');
        }

        // Check field-level permissions
        validatePolicyFieldPermissions(policyDescribe);
        validateRecordTypePermissions();
    }

    /**
     * @description Validates field-level permissions for Policy object
     * @param policyDescribe Describe result for Policy object
     * @throws AuraHandledException if user lacks required field permissions
     */
    private static void validatePolicyFieldPermissions(Schema.DescribeSObjectResult policyDescribe) {
        Map<String, Schema.SObjectField> fieldMap = policyDescribe.fields.getMap();
        if (
            !fieldMap.get('Active_Policy__c').getDescribe().isUpdateable() ||
            !fieldMap.get('VRNA__Status__c').getDescribe().isAccessible() ||
            !fieldMap.get('VRNA__Effective_Date__c').getDescribe().isAccessible() ||
            !fieldMap.get('VRNA__Expiration_Date__c').getDescribe().isAccessible() ||
            !fieldMap.get('CCV_Policy__c').getDescribe().isAccessible() ||
            !fieldMap.get('RecordTypeId').getDescribe().isAccessible()
        ) {
            throw new AuraHandledException('Insufficient field-level permissions');
        }
    }

    /**
     * @description Validates permissions for RecordType object
     * @throws AuraHandledException if user lacks required permissions
     */
    private static void validateRecordTypePermissions() {
        Schema.DescribeSObjectResult recordTypeDescribe = RecordType.SObjectType.getDescribe();
        if (!recordTypeDescribe.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to read record types');
        }

        Map<String, Schema.SObjectField> recordTypeFieldMap = recordTypeDescribe.fields.getMap();
        if (!recordTypeFieldMap.get('Name').getDescribe().isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to read record type names');
        }
    }

    /**
     * @description Gets record type names for the given policies
     * @param policies List of policies to get record types for
     * @return Map<Id, String> Map of record type IDs to names
     * @throws AuraHandledException if error occurs while querying record types
     */
    private static Map<Id, String> getRecordTypeNames(List<VRNA__Policy__c> policies) {
        Map<Id, String> recordTypeNames = new Map<Id, String>();
        Set<Id> recordTypeIds = new Set<Id>();

        // Collect record type IDs
        for (VRNA__Policy__c policy : policies) {
            if (policy.RecordTypeId != null) {
                recordTypeIds.add(policy.RecordTypeId);
            }
        }

        // Query record types if needed
        if (!recordTypeIds.isEmpty()) {
            try {
                for (RecordType rt : [
                    SELECT Id, Name
                    FROM RecordType
                    WHERE Id IN :recordTypeIds
                    WITH SECURITY_ENFORCED
                ]) {
                    recordTypeNames.put(rt.Id, rt.Name);
                }
            } catch (QueryException e) {
                throw new AuraHandledException('Error querying record types: ' + e.getMessage());
            }
        }

        return recordTypeNames;
    }

    /**
     * @description Evaluates and updates the active status for each policy
     * @param policies List of policies to evaluate
     * @param recordTypeNames Map of record type IDs to names
     */
    private static void evaluatePolicies(List<VRNA__Policy__c> policies, Map<Id, String> recordTypeNames) {
        Map<Id, VRNA__Policy__c> oldMap = getOldPolicyMap();

        for (VRNA__Policy__c policy : policies) {
            if (shouldSkipEvaluation(policy, oldMap)) {
                continue;
            }

            String recordTypeName = recordTypeNames.get(policy.RecordTypeId);
            policy.Active_Policy__c = isPolicyEligibleForActive(policy, recordTypeName);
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
     * @description Checks if a policy is eligible to be marked as active
     * @param policy The policy to check
     * @param recordTypeName The record type name of the policy
     * @return Boolean True if the policy is eligible to be active
     */
    private static Boolean isPolicyEligibleForActive(VRNA__Policy__c policy, String recordTypeName) {
        // Check if record type name starts with 'Written'
        if (recordTypeName == null || !recordTypeName.startsWith('Written')) {
            return false;
        }

        // Check if policy is a CCV policy
        if (policy.CCV_Policy__c) {
            return false;
        }

        // Check if policy status is valid
        if (!isValidPolicyStatus(policy.VRNA__Status__c)) {
            return false;
        }

        // Check if current date is within policy period
        Date currentDate = Date.today();
        if (
            policy.VRNA__Effective_Date__c == null ||
            policy.VRNA__Expiration_Date__c == null ||
            currentDate < policy.VRNA__Effective_Date__c ||
            currentDate > policy.VRNA__Expiration_Date__c
        ) {
            return false;
        }

        return true;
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
