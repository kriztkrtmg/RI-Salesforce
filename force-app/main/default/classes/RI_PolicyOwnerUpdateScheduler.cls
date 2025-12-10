/**
 * @description Scheduler and Batch class to update Policy ownership from inactive owners to active Primary Producer, Account Manager, or CSR.
 * This class processes policies where the owner is inactive:
 * - House policies: AM (if active) → CSR (if active) → List as inactive
 * - Non-house policies: Primary Producer (if active) → AM (if active) → List as inactive
 *
 * @author Rashu Shrestha
 * @created 2025
 */

public with sharing class RI_PolicyOwnerUpdateScheduler implements Schedulable, Database.Batchable<SObject>, Database.Stateful {
    private static final Integer DEFAULT_BATCH_SIZE = 20;
    private Integer batchSize;
    private Integer inactivePolicyCount = 0;
    private Integer updatedPolicyCount = 0;
    private static final OwnerResult OWNER_RESULT_EMPTY = new OwnerResult(null, null);

    /**
     * @description Default constructor that initializes the batch size to the default value
     */
    public RI_PolicyOwnerUpdateScheduler() {
        this.batchSize = DEFAULT_BATCH_SIZE;
    }

    /**
     * @description Constructor that allows setting a custom batch size
     * @param batchSize Custom batch size for processing policies (defaults to 200 if null or invalid)
     */
    public RI_PolicyOwnerUpdateScheduler(Integer batchSize) {
        this.batchSize = (batchSize != null && batchSize > 0) ? batchSize : DEFAULT_BATCH_SIZE;
    }

    /**
     * @description Schedulable execute method that starts the batch job
     * @param sc The schedulable context
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new RI_PolicyOwnerUpdateScheduler(this.batchSize), this.batchSize);
    }

    /**
     * @description Batch start method that returns a query locator for policies needing owner update
     * @param bc The batchable context
     * @return Database.QueryLocator Query locator for all policies with inactive owners and active policy status
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(buildPolicyQuery());
    }

    /**
     * @description Batch execute method that processes a chunk of policies and updates their owners
     * @param bc The batchable context
     * @param scope List of Policy records to process in this batch chunk
     */
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope) {
        if (scope == null || scope.isEmpty()) {
            return;
        }

        ProcessingResult result = buildPoliciesForUpdate(scope);
        inactivePolicyCount += result.inactivePolicies.size();
        updatedPolicyCount += result.policiesToUpdate.size();
        
        if (!result.policiesToUpdate.isEmpty()) {
            updatePolicyOwners(result.policiesToUpdate);
        }
    }

    /**
     * @description Inner class to hold processing results
     */
    private class ProcessingResult {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        List<VRNA__Policy__c> inactivePolicies = new List<VRNA__Policy__c>();
    }
    
    /**
     * @description Builds list of Policy records with updated owners following the flowchart logic
     * Uses Strategy Pattern with inner handler classes to determine new owners with fallback logic
     * @param policies List of policies from the batch scope
     * @return ProcessingResult containing policies to update and inactive policies
     */
     private ProcessingResult buildPoliciesForUpdate(List<VRNA__Policy__c> policies) {
         ProcessingResult result = new ProcessingResult();

        // Lazy handler instantiation per batch chunk (reuse within chunk)
        PolicyOwnerHandler houseHandler = new HousePolicyOwnerHandler();
        PolicyOwnerHandler nonHouseHandler = new NonHousePolicyOwnerHandler();
         
         for (VRNA__Policy__c policy : policies) {
             PolicyOwnerHandler handler = policy.VRNA__House__c == true
                ? houseHandler
                : nonHouseHandler;
             
             processSinglePolicy(policy, handler, result);
         }
         
         return result;
     }
     
    
    /**
     * @description Processes a single policy to determine if owner should be updated
     * Determines new owner using handler and updates the ProcessingResult accordingly
     * @param policy The policy to process
     * @param handler The policy owner handler for this policy type
     * @param result The ProcessingResult to update with this policy's outcome
     */
    private void processSinglePolicy(VRNA__Policy__c policy, PolicyOwnerHandler handler, ProcessingResult result) {
        // Defensive: ensure owner is inactive per current data
        if (policy == null || policy.Owner == null || policy.Owner.IsActive == true) {
            return;
        }

        // Determine new owner using handler (with fallback logic)
        OwnerResult ownerResult = handler.determineNewOwner(policy);
        
        if (ownerResult.shouldUpdate()) {
            // Add to update list
            VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(
                Id = policy.Id,
                OwnerId = ownerResult.newOwnerId
            );
            result.policiesToUpdate.add(policyToUpdate);
            
        } else {
            // All fallbacks failed - add to inactive list
            result.inactivePolicies.add(policy);
        }
    }
    
    /**
     * @description Updates policy owners with error handling
     * @param policies List of policies to update
     */
    private void updatePolicyOwners(List<VRNA__Policy__c> policies) {
        try {
            // Use Database.update with false parameter to allow partial success
            List<Database.SaveResult> updateResults = Database.update(policies, false);

            List<String> errors = collectErrors(updateResults, policies);
            if (!errors.isEmpty()) {
                // Errors are already logged inside collectErrors
                throw new PolicyOwnerUpdateException('Failed to update some policies: ' + String.join(errors, ' | '));
            }
        } catch (Exception e) {
            // Ensure unexpected failures are persisted
            Logger.error('Policy owner update failed: ' + e.getMessage(), e);
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Collects error messages from save results, mapped to the original policy list
     */
    private List<String> collectErrors(List<Database.SaveResult> results, List<VRNA__Policy__c> policies) {
        List<String> errors = new List<String>();
        if (results == null || policies == null) {
            return errors;
        }

        Integer maxIndex = results.size() < policies.size()
            ? results.size()
            : policies.size();
        for (Integer i = 0; i < maxIndex; i++) {
            Database.SaveResult sr = results[i];
            if (sr == null || sr.isSuccess()) {
                continue;
            }

            VRNA__Policy__c policy = policies[i];
            String policyId = policy != null ? String.valueOf(policy.Id) : 'unknown';

            for (Database.Error err : sr.getErrors()) {
                errors.add('Policy ' + policyId + ': ' + err.getMessage());
            }
        }

        // Persist collected errors to the shared Logger for visibility
        if (!errors.isEmpty()) {
            Logger.error('Policy owner update errors: ' + String.join(errors, ' | '));
            Logger.saveLog();
        }

        return errors;
    }

    /**
     * @description Batch finish method that logs the completion status and results
     * @param bc The batchable context containing job execution details
     */
    public void finish(Database.BatchableContext bc) {
        try {
            AsyncApexJob job = [
                SELECT Id, Status, NumberOfErrors, JobItemsProcessed, TotalJobItems, CreatedDate, CompletedDate
                FROM AsyncApexJob
                WHERE Id = :bc.getJobId()
                LIMIT 1
            ];

            Logger.info(
                'PolicyOwnerUpdate batch finish - Status=' + job.Status +
                ', Errors=' + job.NumberOfErrors +
                ', Processed=' + job.JobItemsProcessed +
                ', Total=' + job.TotalJobItems +
                ', InactivePolicies=' + inactivePolicyCount +
                ', UpdatedPolicies=' + updatedPolicyCount
            );
            Logger.saveLog();
        } catch (Exception e) {
            // Best-effort logging of finish failures
            Logger.error('PolicyOwnerUpdate batch finish logging failed: ' + e.getMessage(), e);
            Logger.saveLog();
        }
    }
    
    // ============================================================================
    // INNER CLASSES - Policy Owner Handlers
    // ============================================================================
    
    /**
     * @description Custom exception for policy owner update failures
     */
    public class PolicyOwnerUpdateException extends Exception {}

    /**
     * @description Inner class to hold owner determination result
     * Moved to top level to avoid nested inner class restriction
     */
    public class OwnerResult {
        public Id newOwnerId { get; set; }
        public String newOwnerName { get; set; }

        public OwnerResult() {}
        
        public OwnerResult(Id ownerId, String ownerName) {
            this.newOwnerId = ownerId;
            this.newOwnerName = ownerName;
        }
        
        public Boolean shouldUpdate() {
            return newOwnerId != null;
        }

    }

    /**
     * @description Simple value object representing a candidate owner
     */
    public class OwnerCandidate {
        public final Id id;
        public final String name;
        public final Boolean isActive;

        public OwnerCandidate(Id id, String name, Boolean isActive) {
            this.id = id;
            this.name = name;
            this.isActive = isActive == true;
        }
    }
    
    /**
     * @description Virtual handler class for determining new policy owners
     * Uses Strategy Pattern to handle different policy types (House vs Non-House)
     */
    public virtual class PolicyOwnerHandler {
        
        /**
         * @description Determines the new owner for a policy based on policy type
         * @param policy The policy to evaluate
         * @return OwnerResult containing new owner ID and name, or skip reason if no update needed
         */
        public virtual OwnerResult determineNewOwner(VRNA__Policy__c policy) {
            return OWNER_RESULT_EMPTY;
        }

        /**
         * @description Helper to pick first eligible candidate from ordered list
         * @param candidates Ordered list of potential owners
         * @param currentOwnerId Current owner to avoid no-op
         * @return OwnerResult with chosen owner or empty if none
         */
        protected OwnerResult pickFirstEligibleOwner(List<OwnerCandidate> candidates, Id currentOwnerId) {
            if (candidates == null || candidates.isEmpty()) {
                return OWNER_RESULT_EMPTY;
            }
            
            for (OwnerCandidate c : candidates) {
                if (c != null && c.id != null && c.isActive == true && c.id != currentOwnerId) {
                    return new OwnerResult(c.id, c.name);
                }
            }
            return OWNER_RESULT_EMPTY;
        }


        /**
         * @description Helper to build an OwnerCandidate
         */
        protected OwnerCandidate candidate(Id id, String name, Boolean isActive) {
            return new OwnerCandidate(id, name, isActive);
        }

        protected OwnerCandidate candidateForAccountManager(VRNA__Policy__c policy) {
            return candidate(
                policy.VRNA__Account_Manager__c,
                policy.VRNA__Account_Manager__r != null ? policy.VRNA__Account_Manager__r.Name : null,
                policy.VRNA__Account_Manager__r != null ? policy.VRNA__Account_Manager__r.IsActive : false
            );
        }

        protected OwnerCandidate candidateForCSR(VRNA__Policy__c policy) {
            return candidate(
                policy.Customer_Service_Representative__c,
                policy.Customer_Service_Representative__r != null ? policy.Customer_Service_Representative__r.Name : null,
                policy.Customer_Service_Representative__r != null ? policy.Customer_Service_Representative__r.IsActive : false
            );
        }

        protected OwnerCandidate candidateForPrimaryProducer(VRNA__Policy__c policy) {
            return candidate(
                policy.VRNA__Primary_Producer__c,
                policy.VRNA__Primary_Producer__r != null ? policy.VRNA__Primary_Producer__r.Name : null,
                policy.VRNA__Primary_Producer__r != null ? policy.VRNA__Primary_Producer__r.IsActive : false
            );
        }
    }
    
    /**
     * @description Handler for House policies - determines owner with fallback logic:
     * 1. Try Account Manager (if active)
     * 2. Fallback to CSR (if active)
     * 3. If both fail, no change
     */
    public class HousePolicyOwnerHandler extends PolicyOwnerHandler {
        
        /**
         * @description Determines if house policy owner should be updated following flowchart:
         * AM (if active) → CSR (if active) → List as inactive
         * @param policy The house policy to evaluate
         * @return OwnerResult with new owner if eligible, or skip reason if all fallbacks fail
         */
        public override OwnerResult determineNewOwner(VRNA__Policy__c policy) {
            List<OwnerCandidate> candidates = new List<OwnerCandidate>{
                candidateForAccountManager(policy),
                candidateForCSR(policy)
            };

            return pickFirstEligibleOwner(candidates, policy.OwnerId);
        }
    }
    
    /**
     * @description Handler for Non-House policies - determines owner with fallback logic:
     * 1. Try Primary Producer (if active)
     * 2. Fallback to Account Manager (if active)
     * 3. Fallback to CSR (if active)
     * 4. If all fail, no change
     */
    public class NonHousePolicyOwnerHandler extends PolicyOwnerHandler {
        
        /**
         * @description Determines if non-house policy owner should be updated following flowchart:
         * Primary Producer (if active) → AM (if active) → CSR (if active) → List as inactive
         * @param policy The non-house policy to evaluate
         * @return OwnerResult with new owner if eligible, or skip reason if all fallbacks fail
         */
        public override OwnerResult determineNewOwner(VRNA__Policy__c policy) {
            List<OwnerCandidate> candidates = new List<OwnerCandidate>{
                candidateForPrimaryProducer(policy),
                candidateForAccountManager(policy),
                candidateForCSR(policy)
            };

            return pickFirstEligibleOwner(candidates, policy.OwnerId);
        }
    }
    
    // Query builder constants and helper

    private static final String POLICY_QUERY_FIELDS =
    'Id, OwnerId, VRNA__House__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c,' +
    'Customer_Service_Representative__c, Name, Owner.Name, Owner.IsActive,' +
    'VRNA__Account_Manager__r.Name, VRNA__Account_Manager__r.IsActive,' +
    'VRNA__Primary_Producer__r.Name, VRNA__Primary_Producer__r.IsActive,' +
    'Customer_Service_Representative__r.Name, Customer_Service_Representative__r.IsActive,' +
    'Active_Policy__c, VRNA__Status__c';
    
    private static final String POLICY_QUERY_WHERE = 
    'Owner.IsActive = false AND Active_Policy__c = true AND (CCV_Policy__c = false OR CCV_Policy__c = null)';

    private static final String POLICY_OBJECT = 'VRNA__Policy__c';

    private static String buildPolicyQuery() {
        return 'SELECT ' + POLICY_QUERY_FIELDS +
                ' FROM ' + POLICY_OBJECT +
                ' WHERE ' + POLICY_QUERY_WHERE;
    }
        
}

