/**
 * @description Batch and Schedulable class to automatically set Active_Policy__c = true for VRNA__Policy__c records
 * that meet specific criteria, and set Active_Policy__c = false for policies that are expired, CCV, or have invalid status.
 * This class processes policies that are currently effective and not expired (activates them),
 * and deactivates policies that are expired, CCV, or have invalid status but still marked as active.
 *
 * @author Sandeep Sigdel
 * @since 2025-01-27
 */
public class RI_PolicyActiveFlagScheduler implements Database.Batchable<sObject>, Schedulable {
    /**
     * The set of valid statuses for which a policy can be activated.
     */
    private static final Set<String> VALID_STATUSES = new Set<String>{
        'New',
        'Renewal',
        'Pending Cancellation',
        'Non-Renewed'
    };

    /**
     * @description Starts the batch process by creating a QueryLocator for policies that meet the activation or deactivation criteria.
     * The query finds:
     *   - Policies that are currently effective (not expired), not CCV, have specific statuses, and are not already active (to activate)
     *   - Policies that are currently active and (expired, CCV, or invalid status) (to deactivate)
     *
     * @param batchableContext The batch context provided by the platform
     * @return Database.QueryLocator The query locator for policies to be processed
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        // Log batch start for monitoring
        Logger.info('RI_PolicyActiveFlagScheduler batch started', batchableContext?.getJobId());

        Date today = System.today();
        String query =
            'SELECT Id, VRNA__Status__c, Active_Policy__c, CCV_Policy__c, ' +
            'VRNA__Effective_Date__c, VRNA__Expiration_Date__c, VRNA__Package_Type__c, ' +
            'VRNA__Account_Manager__r.Is_Test_User__c, Customer_Service_Representative__r.Is_Test_User__c, ' +
            'VRNA__Primary_Producer__r.Is_Test_User__c, CreatedBy.Is_Test_User__c ' +
            'FROM VRNA__Policy__c ' +
            'WHERE ' +
            '(' +
            '  (VRNA__Effective_Date__c <= :today ' +
            '   AND VRNA__Expiration_Date__c >= :today ' +
            '   AND CCV_Policy__c = false ' +
            '   AND VRNA__Status__c IN (\'New\', \'Renewal\', \'Pending Cancellation\', \'Non-Renewed\') ' +
            '   AND VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\') ' +
            '   AND VRNA__Account_Manager__r.Is_Test_User__c = false ' +
            '   AND Customer_Service_Representative__r.Is_Test_User__c = false ' +
            '   AND VRNA__Primary_Producer__r.Is_Test_User__c = false ' +
            '   AND CreatedBy.Is_Test_User__c = false ' +
            '   AND Active_Policy__c = false)' +
            ' OR ' +
            '  (Active_Policy__c = true AND (' +
            '    ((VRNA__Effective_Date__c < :today AND VRNA__Expiration_Date__c < :today) ' +
            '     OR CCV_Policy__c = true ' +
            '     OR (NOT (VRNA__Status__c IN (\'New\', \'Renewal\', \'Pending Cancellation\', \'Non-Renewed\')))' +
            '     OR (NOT (VRNA__Package_Type__c IN (\'Monoline\', \'Package Parent\')))' +
            '     OR VRNA__Account_Manager__r.Is_Test_User__c = true ' +
            '     OR Customer_Service_Representative__r.Is_Test_User__c = true ' +
            '     OR VRNA__Primary_Producer__r.Is_Test_User__c = true ' +
            '     OR CreatedBy.Is_Test_User__c = true)' +
            '  ))' +
            ')';
        return Database.getQueryLocator(query);
    }

    /**
     * @description Executes the batch processing for a chunk of policies. Sets Active_Policy__c = true for all policies
     * that are currently effective and not expired, and sets Active_Policy__c = false for policies that are expired, CCV, or have invalid status but still active.
     * Includes logging for monitoring purposes.
     *
     * @param batchableContext The batch context provided by the platform
     * @param policies List of VRNA__Policy__c records to be processed
     */
    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        if (policies != null && !policies.isEmpty()) {
            // Log batch execution progress
            Logger.info(
                'RI_PolicyActiveFlagScheduler processing ' + policies.size() + ' policies',
                batchableContext?.getJobId()
            );

            Date today = System.today();
            for (VRNA__Policy__c policy : policies) {
                processPolicy(policy, today);
            }
            Database.SaveResult[] results = Database.update(policies, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    Logger.error(
                        'Failed to update policy: ' + policies[i].Id + ' - ' + results[i].getErrors()[0].getMessage()
                    );
                }
            }
        }
    }

    /**
     * @description Processes a single policy to determine if it should be activated or deactivated.
     *
     * @param policy The policy record to process
     * @param today The current date for comparison
     */
    private void processPolicy(VRNA__Policy__c policy, Date today) {
        if (shouldDeactivatePolicy(policy, today)) {
            policy.Active_Policy__c = false;
            Logger.info('Deactivating policy: ' + policy.Id);
        } else if (shouldActivatePolicy(policy, today)) {
            policy.Active_Policy__c = true;
            Logger.info('Activating policy: ' + policy.Id);
        }
    }

    /**
     * @description Determines if a policy should be deactivated based on business rules.
     *
     * @param policy The policy record to evaluate
     * @param today The current date for comparison
     * @return Boolean True if the policy should be deactivated
     */
    private Boolean shouldDeactivatePolicy(VRNA__Policy__c policy, Date today) {
        return policy.Active_Policy__c == true &&
            (isPolicyExpired(policy, today) ||
            policy.CCV_Policy__c == true ||
            !VALID_STATUSES.contains(policy.VRNA__Status__c) ||
            !isValidPackageType(policy) ||
            isTestUserPolicy(policy));
    }

    /**
     * @description Determines if a policy should be activated based on business rules.
     *
     * @param policy The policy record to evaluate
     * @param today The current date for comparison
     * @return Boolean True if the policy should be activated
     */
    private Boolean shouldActivatePolicy(VRNA__Policy__c policy, Date today) {
        return policy.Active_Policy__c == false &&
            policy.CCV_Policy__c == false &&
            isPolicyEffective(policy, today) &&
            VALID_STATUSES.contains(policy.VRNA__Status__c) &&
            isValidPackageType(policy) &&
            !isTestUserPolicy(policy);
    }

    /**
     * @description Checks if a policy is currently effective (not expired).
     *
     * @param policy The policy record to evaluate
     * @param today The current date for comparison
     * @return Boolean True if the policy is effective
     */
    private Boolean isPolicyEffective(VRNA__Policy__c policy, Date today) {
        return policy.VRNA__Effective_Date__c <= today && policy.VRNA__Expiration_Date__c >= today;
    }

    /**
     * @description Checks if the policy has a valid package type (Monoline or Package Parent).
     *
     * @param policy The policy record to evaluate
     * @return Boolean True if the policy has a valid package type
     */
    private static final Set<String> VALID_PACKAGE_TYPES = new Set<String>{ 'Monoline', 'Package Parent' };

    private Boolean isValidPackageType(VRNA__Policy__c policy) {
        return VALID_PACKAGE_TYPES.contains(policy.VRNA__Package_Type__c);
    }

    /**
     * @description Checks if any user associated with the policy is a test user.
     *
     * @param policy The policy record to evaluate
     * @return Boolean True if any associated user is a test user
     */
    private Boolean isTestUserPolicy(VRNA__Policy__c policy) {
        return (policy.VRNA__Account_Manager__r?.Is_Test_User__c == true) ||
            (policy.Customer_Service_Representative__r?.Is_Test_User__c == true) ||
            (policy.VRNA__Primary_Producer__r?.Is_Test_User__c == true) ||
            (policy.CreatedBy?.Is_Test_User__c == true);
    }

    /**
     * @description Checks if a policy is expired.
     *
     * @param policy The policy record to evaluate
     * @param today The current date for comparison
     * @return Boolean True if the policy is expired
     */
    private Boolean isPolicyExpired(VRNA__Policy__c policy, Date today) {
        return policy.VRNA__Effective_Date__c < today && policy.VRNA__Expiration_Date__c < today;
    }

    /**
     * @description Called when the batch job completes. Logs the successful completion for monitoring purposes.
     *
     * @param batchableContext The batch context provided by the platform
     */
    public void finish(Database.BatchableContext batchableContext) {
        // Log batch completion for monitoring
        Logger.info('RI_PolicyActiveFlagScheduler batch completed successfully', batchableContext?.getJobId());
        Logger.saveLog();
    }

    /**
     * @description Schedulable execute method that starts the batch job. This method is called when the scheduler
     * runs the job, either manually or on a scheduled basis.
     *
     * @param schedulableContext The schedulable context provided by the platform
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this, 50);
    }
}
