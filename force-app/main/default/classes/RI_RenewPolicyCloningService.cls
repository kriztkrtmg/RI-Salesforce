/**
 * @description Service class responsible for cloning policies and managing relationships
 */
public with sharing class RI_RenewPolicyCloningService {
    private RI_RenewPolicyQueryBuilder queryBuilder;
    private RI_RenewPolicyEligibilityService eligibilityService;
    private RI_RenewPolicyDatabaseService dbService;

    /**
     * @description Constructor for RI_RenewPolicyCloningService
     */
    public RI_RenewPolicyCloningService() {
        this.queryBuilder = new RI_RenewPolicyQueryBuilder();
        this.eligibilityService = new RI_RenewPolicyEligibilityService();
        this.dbService = new RI_RenewPolicyDatabaseService();
    }

    /**
     * @description Processes a list of policies for remarketing cloning
     * @param policies List of policies to process
     * @return Map<Id, String> Map of policy IDs to error messages for failed operations
     */
    public Map<Id, String> processEligiblePolicies(List<VRNA__Policy__c> policies) {
        Map<Id, String> allFailures = new Map<Id, String>();
        try {
            Logger.info(
                'RI_RenewPolicyCloningService.processEligiblePolicies() - Starting to process ' +
                    (policies != null ? policies.size() : 0) +
                    ' policies'
            );

            if (policies == null || policies.isEmpty()) {
                Logger.info('RI_RenewPolicyCloningService.processEligiblePolicies() - No policies to process');
                return allFailures;
            }

            RI_RenewPolicyCloningContext context = categorizeEligiblePolicies(policies);

            if (context.hasStandardPoliciesToClone()) {
                try {
                    Map<Id, String> standardFailures = processStandardPolicies(context);
                    if (standardFailures != null) {
                        allFailures.putAll(standardFailures);
                    }
                } catch (Exception e) {
                    Logger.error(
                        'RI_RenewPolicyCloningService.processEligiblePolicies() - Failed to process standard policies. Error: ' +
                            e.getMessage() +
                            ', Stack Trace: ' +
                            e.getStackTraceString()
                    );
                    // Add general error for all standard policies that don't already have specific failures
                    for (VRNA__Policy__c original : context.getStandardOriginalVsCloned().keySet()) {
                        if (!allFailures.containsKey(original.Id)) {
                            allFailures.put(
                                original.Id,
                                'Exception during standard policy processing: ' + e.getMessage()
                            );
                        }
                    }
                }
            }

            if (context.hasLOBPoliciesToClone()) {
                try {
                    Map<Id, String> lobFailures = processLOBPolicies(context);
                    if (lobFailures != null) {
                        allFailures.putAll(lobFailures);
                    }
                } catch (Exception e) {
                    Logger.error(
                        'RI_RenewPolicyCloningService.processEligiblePolicies() - Failed to process LOB policies. Error: ' +
                            e.getMessage() +
                            ', Stack Trace: ' +
                            e.getStackTraceString()
                    );
                    // Add general error for all LOB policies that don't already have specific failures
                    for (VRNA__Policy__c original : context.getLOBOriginalVsCloned().keySet()) {
                        if (!allFailures.containsKey(original.Id)) {
                            allFailures.put(original.Id, 'Exception during LOB policy processing: ' + e.getMessage());
                        }
                    }
                }
            }

            return allFailures;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyCloningService.processEligiblePolicies() - Failed to process policies. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            // Return any failures collected before the exception
            return allFailures;
        }
    }

    /**
     * @description Categorizes policies into cloning contexts
     * @param policies List of policies to categorize
     * @return RI_PolicyCloningContext containing categorized policies
     */
    private RI_RenewPolicyCloningContext categorizeEligiblePolicies(List<VRNA__Policy__c> policies) {
        try {
            RI_RenewPolicyCloningContext context = new RI_RenewPolicyCloningContext();

            List<Id> packageParentIds = getPackageParentPolicyIds(policies);
            Logger.info(
                'RI_RenewPolicyCloningService.categorizeEligiblePolicies() - Found ' +
                    packageParentIds.size() +
                    ' package parent policies'
            );

            Map<Id, List<VRNA__Policy__c>> parentToLOBMap = getParentToLOBPoliciesMap(packageParentIds);

            Integer eligibleCount = 0;
            Integer ineligibleCount = 0;
            for (VRNA__Policy__c policy : policies) {
                if (eligibilityService.isEligibleForRenewal(policy)) {
                    eligibleCount++;
                    categorizeSinglePolicy(policy, parentToLOBMap, context);
                } else {
                    ineligibleCount++;
                }
            }

            Logger.info(
                'RI_RenewPolicyCloningService.categorizeEligiblePolicies() - Categorization complete. Eligible: ' +
                    eligibleCount +
                    ', Ineligible: ' +
                    ineligibleCount +
                    '. Standard: ' +
                    context.getStandardPoliciesToClone().size() +
                    ', LOB: ' +
                    context.getLOBPoliciesToClone().size()
            );
            return context;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyCloningService.categorizeEligiblePolicies() - Failed to categorize policies. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Categorizes a single policy for cloning
     * @param policy The policy to categorize
     * @param parentToLOBMap Map of parent to LOB policies
     * @param context The cloning context to populate
     */
    private void categorizeSinglePolicy(
        VRNA__Policy__c policy,
        Map<Id, List<VRNA__Policy__c>> parentToLOBMap,
        RI_RenewPolicyCloningContext context
    ) {
        if (!parentToLOBMap.containsKey(policy.Id)) {
            processStandardPolicy(policy, context);
        } else {
            processPackagePolicy(policy, parentToLOBMap.get(policy.Id), context);
        }
    }

    /**
     * @description Processes a standard (non-package) policy
     * @param policy The policy to process
     * @param context The cloning context
     */
    private void processStandardPolicy(VRNA__Policy__c policy, RI_RenewPolicyCloningContext context) {
        try {
            VRNA__Policy__c clonedPolicy = RI_PolicyHelper.getPolicyClonedForRemarket(policy);
            context.addStandardPolicy(policy, clonedPolicy);
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyCloningService.processStandardPolicy() - Failed to process standard policy ' +
                    policy.Id +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Processes a package policy with its LOB policies
     * @param parentPolicy The parent policy
     * @param lobPolicies List of LOB policies
     * @param context The cloning context
     */
    private void processPackagePolicy(
        VRNA__Policy__c parentPolicy,
        List<VRNA__Policy__c> lobPolicies,
        RI_RenewPolicyCloningContext context
    ) {
        try {
            Logger.info(
                'RI_RenewPolicyCloningService.processPackagePolicy() - Processing package policy: ' +
                    parentPolicy.Id +
                    ' with ' +
                    lobPolicies.size() +
                    ' LOB policies'
            );
            String uniqueId = generateUniqueId();

            VRNA__Policy__c clonedParent = RI_PolicyHelper.getPolicyClonedForRemarket(parentPolicy);
            clonedParent.Parent_Child_Relation_Id__c = uniqueId;
            context.addStandardPolicy(parentPolicy, clonedParent);

            for (VRNA__Policy__c lobPolicy : lobPolicies) {
                VRNA__Policy__c clonedLOB = RI_PolicyHelper.getPolicyClonedForRemarket(lobPolicy);
                clonedLOB.Parent_Child_Relation_Id__c = uniqueId;
                context.addLOBPolicy(lobPolicy, clonedLOB);
            }
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyCloningService.processPackagePolicy() - Failed to process package policy ' +
                    parentPolicy.Id +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Processes standard policies for cloning
     * @param context The cloning context
     * @return Map<Id, String> Map of policy IDs to error messages for failed operations
     */
    private Map<Id, String> processStandardPolicies(RI_RenewPolicyCloningContext context) {
        try {
            Logger.info(
                'RI_RenewPolicyCloningService.processStandardPolicies() - Processing ' +
                    context.getStandardPoliciesToClone().size() +
                    ' standard policies'
            );
            Map<Id, String> failures = dbService.clonePoliciesAndUpdateOriginals(
                context.getStandardPoliciesToClone(),
                context.getStandardOriginalVsCloned()
            );
            return failures != null ? failures : new Map<Id, String>();
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyCloningService.processStandardPolicies() - Failed to process standard policies. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Processes LOB policies for cloning
     * @param context The cloning context
     * @return Map<Id, String> Map of policy IDs to error messages for failed operations
     */
    private Map<Id, String> processLOBPolicies(RI_RenewPolicyCloningContext context) {
        try {
            Logger.info(
                'RI_RenewPolicyCloningService.processLOBPolicies() - Processing ' +
                    context.getLOBPoliciesToClone().size() +
                    ' LOB policies'
            );
            Map<Id, String> failures = dbService.clonePoliciesAndUpdateOriginals(
                context.getLOBPoliciesToClone(),
                context.getLOBOriginalVsCloned()
            );
            return failures != null ? failures : new Map<Id, String>();
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyCloningService.processLOBPolicies() - Failed to process LOB policies. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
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
     */
    private Map<Id, List<VRNA__Policy__c>> getParentToLOBPoliciesMap(List<Id> policyIds) {
        try {
            if (policyIds.isEmpty()) {
                return new Map<Id, List<VRNA__Policy__c>>();
            }

            Map<Id, List<VRNA__Policy__c>> parentPoliciesByPolicyId = new Map<Id, List<VRNA__Policy__c>>();
            String query = queryBuilder.buildLOBPoliciesQuery(policyIds);
            List<VRNA__Policy__c> policies = Database.query(query);
            Logger.info(
                'RI_RenewPolicyCloningService.getParentToLOBPoliciesMap() - Retrieved ' +
                    policies.size() +
                    ' LOB policies for ' +
                    policyIds.size() +
                    ' parent policies'
            );

            for (VRNA__Policy__c policy : policies) {
                Id parentId = policy.VRNA__LOBs_Parent_Policy__c;
                if (!parentPoliciesByPolicyId.containsKey(parentId)) {
                    parentPoliciesByPolicyId.put(parentId, new List<VRNA__Policy__c>());
                }
                parentPoliciesByPolicyId.get(parentId).add(policy);
            }

            return parentPoliciesByPolicyId;
        } catch (Exception e) {
            Logger.error(
                'RI_RenewPolicyCloningService.getParentToLOBPoliciesMap() - Failed to get parent to LOB policies map. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Generates a unique random ID using utility class
     * @return String containing the generated unique ID
     */
    private String generateUniqueId() {
        // Generate a random UUID using Crypto class
        Blob randomBlob = Crypto.generateDigest(
            'SHA-256',
            Blob.valueOf(String.valueOf(DateTime.now().getTime()) + Math.random())
        );
        String randomId = EncodingUtil.convertToHex(randomBlob);
        return randomId;
    }
}
