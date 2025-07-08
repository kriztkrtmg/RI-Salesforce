/**
 * @description Batch and Schedulable class for remarketing policies that are approaching expiration.
 * This class handles the cloning of policies for remarketing purposes based on specific criteria
 * such as days until expiration and department type.
 * @author Suman
 * @LastModifiedBy: Sandeep
 * @date 2025-06-02
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public class RI_PolicyRemarketScheduler implements Database.Batchable<sObject>, Schedulable {
    private static final List<String> EXCLUDED_STATUSES = new List<String>{
        'Not Written (Not Sold)',
        'Non-Renewed',
        'Cancelled',
        'Flat Cancelled'
    };

    /**
     * @description Starts the batch process by querying eligible policies for remarketing
     * @param batchableContext The batch context
     * @return Database.QueryLocator containing the query for eligible policies
     * @throws AuraHandledException if user doesn't have access to the Policy object
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        if (!Schema.SObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Policy object');
        }

        String query =
            'SELECT ' +
            getFields() +
            ' FROM VRNA__Policy__c ' +
            'WHERE VRNA__LOBs_Parent_Policy__c = NULL ' +
            'AND VRNA__Superseded_By__c = NULL ' +
            'AND VRNA__Record_Type_Code__c = \'W\' ' +
            'AND VRNA__Status__c NOT IN :EXCLUDED_STATUSES ' +
            'AND VRNA__Days_Until_Expired__c IN (90, 120) ' +
            'AND CCV_Policy__c = false';

        return Database.getQueryLocator(query);
    }

    /**
     * @description Executes the batch process for the given policies
     * @param batchableContext The batch context
     * @param policies List of policies to process
     */
    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies) {
        List<VRNA__Policy__c> policiesToClone = new List<VRNA__Policy__c>();
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned = new Map<VRNA__Policy__c, VRNA__Policy__c>();
        List<VRNA__Policy__c> policiesToCloneLOB = new List<VRNA__Policy__c>();
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsClonedLOB = new Map<VRNA__Policy__c, VRNA__Policy__c>();
        Map<Id, List<VRNA__Policy__c>> parentIdToLOBPolicies = getParentToLOBPoliciesMap(
            getPackageParentPolicyIds(policies)
        );

        for (VRNA__Policy__c originalPolicy : policies) {
            if (eligibleForRenewal(originalPolicy)) {
                if (!parentIdToLOBPolicies.containsKey(originalPolicy.Id)) {
                    VRNA__Policy__c clonedPolicy = RI_PolicyHelper.getPolicyClonedForRemarket(originalPolicy);
                    policiesToClone.add(clonedPolicy);
                    originalVsCloned.put(originalPolicy, clonedPolicy);
                } else {
                    VRNA__Policy__c clonedParentPolicy = RI_PolicyHelper.getPolicyClonedForRemarket(originalPolicy);
                    String uniqueId = getUniqueRandomId();
                    clonedParentPolicy.Parent_Child_Relation_Id__c = uniqueId;
                    policiesToClone.add(clonedParentPolicy);
                    originalVsCloned.put(originalPolicy, clonedParentPolicy);

                    for (VRNA__Policy__c lobPolicy : parentIdToLOBPolicies.get(originalPolicy.Id)) {
                        VRNA__Policy__c clonedLOBPolicy = RI_PolicyHelper.getPolicyClonedForRemarket(lobPolicy);
                        // clonedLOBPolicy.VRNA__LOBs_Parent_Policy__c = clonedParentPolicy.Id;
                        clonedLOBPolicy.Parent_Child_Relation_Id__c = uniqueId;
                        policiesToCloneLOB.add(clonedLOBPolicy);
                        originalVsClonedLOB.put(lobPolicy, clonedLOBPolicy);
                    }
                }
            }
        }

        if (!policiesToClone.isEmpty()) {
            // Clone policies and update originals
            clonePoliciesAndUpdateOriginals(policiesToClone, originalVsCloned);
        }

        if (!policiesToCloneLOB.isEmpty()) {
            // Clone LOB policies and update originals
            clonePoliciesAndUpdateOriginals(policiesToCloneLOB, originalVsClonedLOB);
        }
    }

    /**
     * @description Called when the batch job is finished
     * @param batchableContext The batch context
     */
    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('PolicyRenewScheduler Completed');
        Logger.saveLog();
    }

    /**
     * @description Executes the schedulable job by starting the batch process
     * @param schedulableContext The schedulable context
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }

    /**
     * @description Clones policies and updates the original records with references to the cloned versions
     * @param policiesToClone List of policies to be cloned
     * @param originalVsCloned Map of original policies to their cloned versions
     */
    private void clonePoliciesAndUpdateOriginals(
        List<VRNA__Policy__c> policiesToClone,
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned
    ) {
        clonePolicies(policiesToClone);
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        for (VRNA__Policy__c original : originalVsCloned.keySet()) {
            VRNA__Policy__c cloned = originalVsCloned.get(original);
            if (cloned.Id != null) {
                original.VRNA__Superseded_By__c = cloned.Id;
                original.Cloned_for_remarketing__c = true;
                policiesToUpdate.add(original);
            }
        }
        if (!policiesToUpdate.isEmpty()) {
            updatePolicies(policiesToUpdate);
        }
    }

    /**
     * @description Inserts cloned policies into the database
     * @param policiesToClone List of policies to be cloned
     */
    private void clonePolicies(List<VRNA__Policy__c> policiesToClone) {
        List<Database.SaveResult> results = Database.insert(policiesToClone, false);
        logSaveResults(results);
    }

    /**
     * @description Updates the original policies with references to their cloned versions
     * @param policiesToUpdate List of policies to be updated
     */
    private void updatePolicies(List<VRNA__Policy__c> policiesToUpdate) {
        List<Database.SaveResult> results = Database.update(policiesToUpdate, false);
        logSaveResults(results);
    }

    /**
     * @description Logs the results of database operations, handling errors in bulk
     * @param results List of Database.SaveResult objects to process
     */
    private void logSaveResults(List<Database.SaveResult> results) {
        List<String> errorMessages = new List<String>();
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                errorMessages.add('Failed to save record. Errors: ' + result.getErrors());
            }
        }
        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }
    }

    /**
     * @description Gets the IDs of package parent policies from the given list
     * @param policies List of policies to process
     * @return List<Id> containing the IDs of package parent policies
     */
    private List<Id> getPackageParentPolicyIds(List<VRNA__Policy__c> policies) {
        List<Id> packageParentPolicyIds = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Package_Type__c == 'Package Parent') {
                packageParentPolicyIds.add(policy.Id);
            }
        }
        return packageParentPolicyIds;
    }

    /**
     * @description Creates a map of parent policy IDs to their associated LOB policies
     * @param policyIds List of parent policy IDs
     * @return Map<Id, List<VRNA__Policy__c>> mapping parent policy IDs to their LOB policies
     * @throws AuraHandledException if user doesn't have access to the Policy object
     */
    private Map<Id, List<VRNA__Policy__c>> getParentToLOBPoliciesMap(List<Id> policyIds) {
        if (!Schema.SObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient access to Policy object');
        }

        Map<Id, List<VRNA__Policy__c>> parentPoliciesByPolicyId = new Map<Id, List<VRNA__Policy__c>>();
        String query =
            'SELECT ' +
            getFields() +
            ' FROM VRNA__Policy__c ' +
            'WHERE VRNA__LOBs_Parent_Policy__c IN :policyIds';

        List<VRNA__Policy__c> policies = Database.query(query);
        for (VRNA__Policy__c policy : policies) {
            if (!parentPoliciesByPolicyId.containsKey(policy.VRNA__LOBs_Parent_Policy__c)) {
                parentPoliciesByPolicyId.put(policy.VRNA__LOBs_Parent_Policy__c, new List<VRNA__Policy__c>());
            }
            parentPoliciesByPolicyId.get(policy.VRNA__LOBs_Parent_Policy__c).add(policy);
        }
        return parentPoliciesByPolicyId;
    }

    /**
     * @description Returns a comma-separated string of all fields needed for policy queries
     * @return String containing all required field names
     * @throws AuraHandledException if user doesn't have access to required fields
     */
    private String getFields() {
        List<String> fields = new List<String>{
            'AOR_Date__c',
            'Bookroll_Policy__c',
            'Cloned_for_remarketing__c',
            'Name',
            'OwnerId',
            'Policy_Term__c',
            'Primary_Contact__c',
            'RecordTypeId',
            'VRNA__Account__c',
            'VRNA__Account_Manager__c',
            'VRNA__Address_1__c',
            'VRNA__Address_2__c',
            'VRNA__Agency__c',
            'VRNA__Agency_Business_Type__c',
            'VRNA__Agency_Code__c',
            'VRNA__Agency_Percent__c',
            'VRNA__Annualized_Commission__c',
            'VRNA__Annualized_Premium__c',
            'VRNA__Billing_Company__c',
            'VRNA__Billing_Frequency__c',
            'VRNA__Billing_Type__c',
            'VRNA__Branch__c',
            'VRNA__Broker__c',
            'VRNA__Business_Phone__c',
            'VRNA__Carrier_Business_Type__c',
            'VRNA__City__c',
            'VRNA__Commission_Basis__c',
            'VRNA__Country_Insured__c',
            'VRNA__Date_First_Written__c',
            'VRNA__Date_Sold__c',
            'VRNA__Department__c',
            'VRNA__Effective_Date__c',
            'VRNA__Expiration_Date__c',
            'VRNA__FEIN_or_SSN__c',
            'VRNA__First_Named_Insured__c',
            'VRNA__Homeowner_Policy_Type__c',
            'VRNA__House__c',
            'VRNA__Individual__c',
            'VRNA__Is_Managed_Policy__c',
            'VRNA__Issuing_Carrier__c',
            'VRNA__LOBs_Parent_Policy__c',
            'VRNA__Package_Type__c',
            'VRNA__Policy_Description__c',
            'VRNA__Policy_Issuing_State__c',
            'VRNA__Policy_Issuing_State_picklist__c',
            'VRNA__Policy_Number__c',
            'VRNA__Policy_Type__c',
            'VRNA__Postal_Code__c',
            'VRNA__Primary_Producer__c',
            'VRNA__Prior_Expired_Policy__c',
            'VRNA__Prior_Policy_Expiration_Date__c',
            'VRNA__Prior_Policy_Status__c',
            'VRNA__State_txt__c',
            'VRNA__Status__c',
            'VRNA__Superseded_By__c',
            'Parent_Child_Relation_Id__c',
            'VRNA__Days_Until_Expired__c'
        };

        // Check field-level access
        List<String> accessibleFields = new List<String>();
        for (String field : fields) {
            if (
                Schema.SObjectType.VRNA__Policy__c.fields.getMap().containsKey(field) &&
                Schema.SObjectType.VRNA__Policy__c.fields.getMap().get(field).getDescribe().isAccessible()
            ) {
                accessibleFields.add(field);
            }
        }

        if (accessibleFields.isEmpty()) {
            throw new AuraHandledException('Insufficient access to required Policy fields');
        }

        return String.join(accessibleFields, ', ');
    }

    /**
     * @description Generates a unique random ID using SHA-256 hashing
     * @return String containing the generated unique ID
     */
    public static String getUniqueRandomId() {
        // Generate a random UUID using Crypto class
        Blob randomBlob = Crypto.generateDigest(
            'SHA-256',
            Blob.valueOf(String.valueOf(DateTime.now().getTime()) + Math.random())
        );
        String randomId = EncodingUtil.convertToHex(randomBlob);
        return randomId;
    }

    /**
     * @description Determines if a policy is eligible for renewal based on department and days until expiration
     * @param policy The policy to check
     * @return Boolean true if the policy is eligible for renewal, false otherwise
     */
    private static Boolean eligibleForRenewal(VRNA__Policy__c policy) {
        Integer daysUntilExpired = policy.VRNA__Days_Until_Expired__c != null
            ? (Integer) policy.VRNA__Days_Until_Expired__c
            : 0;

        if (policy.VRNA__Department__c == 'Personal' || policy.VRNA__Department__c == 'Benefits') {
            if (daysUntilExpired == 90) {
                return true;
            }
        }
        if (policy.VRNA__Department__c == 'Commercial' || policy.VRNA__Department__c == 'Trucking') {
            if (daysUntilExpired == 120) {
                return true;
            }
        }
        return false;
    }
}
