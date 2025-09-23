/**
 * @description Validation class to prevent policies from being written under Test Carriers
 *              when transitioning to "Written (Sold)" status. This validation ensures that
 *              only legitimate carriers can be used for sold policies, preventing accidental
 *              use of test carriers in production scenarios.
 * 
 * @author Prakash Kafle
 * @group Policy Validation
 * @last modified on 09-23-2025
 */
public with sharing class RI_PolicyTestCarrierValidation {
    
    /** Error message displayed when attempting to write a policy under a test carrier */
    public static final String ERROR_MESSAGE = 'Policy cannot be written under a Test Carrier. Please update the Issuing/Billing Company.';
    
    /** Status value that triggers the validation check */
    private static final String SOLD_STATUS = 'Written (Sold)';
    
    /** Record type developer name for valid carrier accounts */
    private static final String VALID_CARRIER_RT = 'Carrier_Broker_Billing_Company';
    
    /**
     * @description Entry point for validating policies that are transitioning to "Written (Sold)" status.
     *              This method prevents policies from being written under test carriers by checking
     *              both the billing company and issuing carrier fields.
     * 
     * @param policies List of Policy__c records being processed (typically from Trigger.new)
     * @param oldPoliciesMap Map of old Policy__c records (typically from Trigger.oldMap)
     */
    public static void validateTestCarrierForSoldStatus(
        List<VRNA__Policy__c> policies, 
        Map<Id, VRNA__Policy__c> oldPoliciesMap
    ) {
        if (policies == null || policies.isEmpty() || canBypassValidation()) {
            return;
        }

        List<VRNA__Policy__c> soldPolicies = getSoldStatusPolicies(policies, oldPoliciesMap);
        if (soldPolicies.isEmpty()) {
            return;
        }

        Set<Id> carrierIds = collectCarrierIds(soldPolicies);
        if (carrierIds.isEmpty()) {
            return;
        }

        Set<Id> testCarrierIds = getTestCarrierIds(carrierIds);
        if (testCarrierIds.isEmpty()) {
            return;
        }

        applyTestCarrierErrors(soldPolicies, testCarrierIds);
    }

    /**
     * @description Filters and returns policies that have transitioned to "Written (Sold)" status.
     *              This method compares the current status with the previous status to identify
     *              policies that are being moved to the sold state.
     * @param policies List of current Policy__c records
     * @param oldPoliciesMap Map of previous Policy__c records for comparison
     * @return List of policies that transitioned to "Written (Sold)" status
     */
    private static List<VRNA__Policy__c> getSoldStatusPolicies(
        List<VRNA__Policy__c> policies, 
        Map<Id, VRNA__Policy__c> oldPoliciesMap
    ) {
        List<VRNA__Policy__c> results = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c policy : policies) {
            VRNA__Policy__c oldPolicy = oldPoliciesMap.get(policy.Id);
            if (oldPolicy != null 
                && oldPolicy.VRNA__Status__c != policy.VRNA__Status__c 
                && policy.VRNA__Status__c == SOLD_STATUS) {
                results.add(policy);
            }
        }
        return results;
    }

    /**
     * @description Collects all unique carrier IDs from the billing company and issuing carrier
     *              fields of the provided policies. This method extracts both billing and issuing
     *              carrier references for validation.
     * @param policies List of Policy__c records to extract carrier IDs from
     * @return Set of unique carrier IDs found in the policies
     */
    private static Set<Id> collectCarrierIds(List<VRNA__Policy__c> policies) {
        Set<Id> carrierIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Billing_Company__c != null) {
                carrierIds.add(policy.VRNA__Billing_Company__c);
            }
            if (policy.VRNA__Issuing_Carrier__c != null) {
                carrierIds.add(policy.VRNA__Issuing_Carrier__c);
            }
        }
        return carrierIds;
    }

    /**
     * @description Applies validation errors to policies that are associated with test carriers.
     *              This method checks both billing company and issuing carrier fields against
     *              the provided set of test carrier IDs and adds errors to matching policies.
     * @param soldPolicies List of policies that transitioned to "Written (Sold)" status
     * @param testCarrierIds Set of carrier IDs that are flagged as test carriers
     */
    private static void applyTestCarrierErrors(
        List<VRNA__Policy__c> soldPolicies, 
        Set<Id> testCarrierIds
    ) {
        for (VRNA__Policy__c policy : soldPolicies) {
            // Check if either billing company or issuing carrier is a test carrier
            if (testCarrierIds.contains(policy.VRNA__Billing_Company__c) 
            || testCarrierIds.contains(policy.VRNA__Issuing_Carrier__c)) {
                policy.addError(ERROR_MESSAGE);
            }
        }
    }

    /**
     * @description Checks if the current user has permission to bypass this validation rule.
     *              This allows administrators or users with specific permissions to override
     *              the test carrier validation when necessary.
     * @return Boolean indicating whether the validation can be bypassed
     */
    public static Boolean canBypassValidation() {
        // During tests, always disable bypass to ensure validation is tested
        if (Test.isRunningTest()) {
            return false;
        }
        
        try {
            // Check if user has the RNG_Bypass_Validations permission set
            if (!Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
                return false;
            }
            
            List<PermissionSetAssignment> permissionSets = [
                SELECT Id 
                FROM PermissionSetAssignment 
                WHERE AssigneeId = :UserInfo.getUserId() 
                AND PermissionSet.Name = 'RNG_Bypass_Validations'
                LIMIT 1
            ];
            return !permissionSets.isEmpty();
        } catch (Exception e) {
            // Return false if permission check fails
            return false;
        }
    }

    /**
     * @description Queries the Account object to identify which carriers are flagged as test carriers.
     *              This method filters carriers by the Is_test_Carrier__c field and ensures they
     *              have the correct record type for carrier accounts.
     * @param carrierIds Set of carrier IDs to check for test carrier status
     * @return Set of carrier IDs that are flagged as test carriers
     */
    private static Set<Id> getTestCarrierIds(Set<Id> carrierIds) {
        // Early exit if no carriers to check or Account object is not accessible
        if (carrierIds.isEmpty() || !Schema.sObjectType.Account.isAccessible()) {
            return new Set<Id>();
        }
        
        // Query for carriers that are flagged as test carriers with correct record type
        return new Map<Id, Account>([
            SELECT Id
            FROM Account
            WHERE Id IN :carrierIds
            AND Is_test_Carrier__c = true
            AND RecordType.DeveloperName = :VALID_CARRIER_RT
        ]).keySet();
    }
}