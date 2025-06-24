/**
 * @description RI_PolicyMarketShare calculates market share percentages for policies by state, policy type, and carrier.
 * This class processes policy data in batches, calculates market share percentages, and saves the results.
 * It implements both Database.Batchable and Schedulable interfaces to support batch processing and scheduling.
 */
public class RI_PolicyMarketShare implements Database.Batchable<AggregateResult>, Database.Stateful, Schedulable {
    /**
     * @description Stores the total count of policies per state per policy type combination
     */
    private Map<String, Integer> perStatePerPolicyCount;

    /**
     * @description Collection of market share records to be inserted
     */
    private List<Policy_Market_Share__c> marketShareRecords;

    /**
     * @description Maximum number of records to process in a single DML operation
     * Set below Salesforce governor limits to ensure successful processing of large data volumes
     */
    private static final Integer CHUNK_SIZE = 5000;

    /**
     * @description Valid policy statuses
     */
    private static final Set<String> VALID_STATUSES = new Set<String>{
        'New',
        'Renewal',
        'Pending Cancellation',
        'Rewritten'
    };

    /**
     * @description Valid policyrecord types
     */
    private static final Set<String> VALID_RECORD_TYPES = new Set<String>{
        'Written_Benefits',
        'Written_PL',
        'Written_CL'
    };

    /**
     * @description Valid policy package types
     */
    private static final Set<String> VALID_PACKAGE_TYPES = new Set<String>{ 'Package Parent', 'Monoline' };

    /**
     * @description Constructor to initialize the state collections
     */
    public RI_PolicyMarketShare() {
        this.perStatePerPolicyCount = new Map<String, Integer>();
        this.marketShareRecords = new List<Policy_Market_Share__c>();
    }

    /**
     * @description Schedulable execute method that starts the batch process
     * @param sc SchedulableContext
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this);
    }

    /**
     * @description Start method that returns the query locator for policy aggregation
     * Retrieves counts of policies grouped by state, policy type, and carrier
     * @param bc BatchableContext
     * @return Iterable<AggregateResult> The aggregate results to process
     */
    public Iterable<AggregateResult> start(Database.BatchableContext bc) {
        return [
            SELECT COUNT(Id), VRNA__Policy_Issuing_State_picklist__c, VRNA__Policy_Type__c, VRNA__Billing_Company__c
            FROM VRNA__Policy__c
            WHERE
                CCV_Policy__c = FALSE
                AND VRNA__Policy_Type__c != NULL
                AND VRNA__Billing_Company__c != NULL
                AND VRNA__Status__c IN :VALID_STATUSES
                AND VRNA__Effective_Date__c = LAST_N_DAYS:180
                AND VRNA__Package_Type__c IN :VALID_PACKAGE_TYPES
                AND VRNA__Policy_Issuing_State_picklist__c != NULL
                AND RecordType.DeveloperName IN :VALID_RECORD_TYPES
            GROUP BY VRNA__Policy_Issuing_State_picklist__c, VRNA__Policy_Type__c, VRNA__Billing_Company__c
        ];
    }

    /**
     * @description Execute method to process each batch of aggregate results
     * This is a two-pass process:
     * 1. First, calculate total counts per state/policy type
     * 2. Then, calculate market share percentages for each carrier
     *
     * @param bc BatchableContext
     * @param scope List<AggregateResult> The current batch of aggregate results
     */
    public void execute(Database.BatchableContext bc, List<AggregateResult> scope) {
        // First pass: Calculate total policies per state per policy type
        for (AggregateResult policy : scope) {
            String state = (String) policy.get('VRNA__Policy_Issuing_State_picklist__c');
            String policyType = (String) policy.get('VRNA__Policy_Type__c');
            Integer policyPerCarrierCount = (Integer) policy.get('expr0');

            // Create a composite key (for Example: GA-Personal Auto)
            String key = state + '-' + policyType;

            // Accumulate the counts
            Integer currentCount = perStatePerPolicyCount.containsKey(key) ? perStatePerPolicyCount.get(key) : 0;
            perStatePerPolicyCount.put(key, currentCount + policyPerCarrierCount);
        }

        // Second pass: Calculate market share percentages
        for (AggregateResult policy : scope) {
            String state = (String) policy.get('VRNA__Policy_Issuing_State_picklist__c');
            String policyType = (String) policy.get('VRNA__Policy_Type__c');
            Integer policyPerCarrierCount = (Integer) policy.get('expr0');
            Id carrierId = (Id) policy.get('VRNA__Billing_Company__c');

            // Create a composite key (for Example: GA-Personal Auto)
            String key = state + '-' + policyType;

            // Calculate market share percentage with two decimal precision
            Decimal marketShare = ((Decimal) policyPerCarrierCount / (Decimal) perStatePerPolicyCount.get(key)) * 100;
            marketShare = marketShare.setScale(2, RoundingMode.HALF_UP);

            // Create market share record
            Policy_Market_Share__c policyMarketShare = new Policy_Market_Share__c(
                Account__c = carrierId,
                Policy_Type__c = policyType,
                State__c = state,
                Market_Share__c = marketShare
            );

            marketShareRecords.add(policyMarketShare);
        }
    }

    /**
     * @description Finish method to process the collected data and generate market share records
     * This method handles transaction integrity by:
     * 1. Setting up a savepoint to allow rollback
     * 2. Deleting existing records in chunks
     * 3. Inserting new records in chunks
     * 4. Rolling back the entire transaction if any operation fails
     *
     * @param bc BatchableContext
     */
    public void finish(Database.BatchableContext bc) {
        Savepoint sp = Database.setSavepoint();

        try {
            // Delete existing market share records in chunks
            List<Policy_Market_Share__c> recordsToDelete = [SELECT Id FROM Policy_Market_Share__c];
            Integer totalToDelete = recordsToDelete.size();

            if (totalToDelete > 0) {
                // Process deletion in chunks to avoid governor limits
                for (Integer i = 0; i < totalToDelete; i += CHUNK_SIZE) {
                    Integer endIndex = Math.min(i + CHUNK_SIZE, totalToDelete);
                    List<Policy_Market_Share__c> chunk = new List<Policy_Market_Share__c>();

                    for (Integer j = i; j < endIndex; j++) {
                        chunk.add(recordsToDelete[j]);
                    }

                    // This will fail the entire operation if even one record fails
                    Database.DeleteResult[] deleteResults = Database.delete(chunk, true);
                }
            }

            // Insert new market share records in chunks
            if (!marketShareRecords.isEmpty()) {
                Integer totalToInsert = marketShareRecords.size();

                // Process insertion in chunks to avoid governor limits
                for (Integer i = 0; i < totalToInsert; i += CHUNK_SIZE) {
                    Integer endIndex = Math.min(i + CHUNK_SIZE, totalToInsert);
                    List<Policy_Market_Share__c> chunk = new List<Policy_Market_Share__c>();

                    for (Integer j = i; j < endIndex; j++) {
                        chunk.add(marketShareRecords[j]);
                    }

                    // This will fail the entire operation if even one record fails
                    Database.SaveResult[] saveResults = Database.insert(chunk, true);
                }
            }

            System.debug(
                'Batch completed successfully! ' + marketShareRecords.size() + ' market share records processed.'
            );
        } catch (Exception e) {
            // Roll back the entire transaction in case of any failure
            Database.rollback(sp);
            System.debug('Error in finish method: ' + e.getMessage() + '. Rolling back transaction.');
            throw new BatchProcessException('Batch process failed and transaction was rolled back.');
        }
    }

    /**
     * @description Custom exception class for batch processing
     */
    public class BatchProcessException extends Exception {
    }
}
