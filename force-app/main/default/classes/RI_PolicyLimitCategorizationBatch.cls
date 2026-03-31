/**
 * @description Batch implementation for Insurance Policy Limit Categorization
 * Processes policy categorization in batches to handle large volumes efficiently
 */
public without sharing class RI_PolicyLimitCategorizationBatch implements Database.Batchable<SObject>, Schedulable {
    private final String policyType;

    /**
     * Constructor that accepts the policy type to be processed
     * @param policyType The type of policies to process ('Personal Auto' or 'Homeowners')
     */
    public RI_PolicyLimitCategorizationBatch(String policyType) {
        this.policyType = policyType;
    }

    /**
     * Query method to retrieve the appropriate policies for processing
     * @param bc The batch context
     * @return Database.QueryLocator with policies to be processed
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query for policies without category and of the specified type
        return Database.getQueryLocator(
            [
                SELECT Id, Name, VRNA__Date_First_Written__c, Limit_Category__c, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Limit_Category__c = NULL AND VRNA__Policy_Type__c = :policyType AND CCV_Policy__c = FALSE
            ]
        );
    }

    /**
     * Process each batch of policies
     * @param bc The batch context
     * @param scope The list of policies to process in this batch
     */
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
        // If there are no policies to process, exit early
        if (scope.isEmpty()) {
            return;
        }

        // Call the appropriate categorization method based on policy type
        if (policyType == 'Personal Auto') {
            // For Auto policies, call the auto categorization utility
            RI_PolicyLimitCategorization.categorizeAutoPolicies(scope);
        } else if (policyType == 'Homeowners') {
            // For Home policies, call the home categorization utility
            RI_PolicyLimitCategorization.categorizeHomePolicies(scope);
        }
    }

    /**
     * Finish method called when all batches are processed
     * @param bc The batch context
     */
    public void finish(Database.BatchableContext bc) {
        // Log completion information
        Logger.info('Completed processing ' + policyType + ' policies.');
        Logger.saveLog();
    }

    /**
     * Schedulable execute method to run the batch job via Apex Scheduler
     * @param sc The schedulable context
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this);
    }
}
