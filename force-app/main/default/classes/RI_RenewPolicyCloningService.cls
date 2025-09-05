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
     */
    public void processEligiblePolicies(List<VRNA__Policy__c> policies) {
        RI_RenewPolicyCloningContext context = categorizeEligiblePolicies(policies);

        if (context.hasStandardPoliciesToClone()) {
            processStandardPolicies(context);
        }

        if (context.hasLOBPoliciesToClone()) {
            processLOBPolicies(context);
        }
    }

    /**
     * @description Categorizes policies into cloning contexts
     * @param policies List of policies to categorize
     * @return RI_PolicyCloningContext containing categorized policies
     */
    private RI_RenewPolicyCloningContext categorizeEligiblePolicies(List<VRNA__Policy__c> policies) {
        RI_RenewPolicyCloningContext context = new RI_RenewPolicyCloningContext();
        Map<Id, List<VRNA__Policy__c>> parentToLOBMap = getParentToLOBPoliciesMap(getPackageParentPolicyIds(policies));

        for (VRNA__Policy__c policy : policies) {
            if (eligibilityService.isEligibleForRenewal(policy)) {
                categorizeSinglePolicy(policy, parentToLOBMap, context);
            }
        }

        return context;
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
        VRNA__Policy__c clonedPolicy = RI_PolicyHelper.getPolicyClonedForRemarket(policy);
        context.addStandardPolicy(policy, clonedPolicy);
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
        String uniqueId = generateUniqueId();

        VRNA__Policy__c clonedParent = RI_PolicyHelper.getPolicyClonedForRemarket(parentPolicy);
        clonedParent.Parent_Child_Relation_Id__c = uniqueId;
        context.addStandardPolicy(parentPolicy, clonedParent);

        for (VRNA__Policy__c lobPolicy : lobPolicies) {
            VRNA__Policy__c clonedLOB = RI_PolicyHelper.getPolicyClonedForRemarket(lobPolicy);
            clonedLOB.Parent_Child_Relation_Id__c = uniqueId;
            context.addLOBPolicy(lobPolicy, clonedLOB);
        }
    }

    /**
     * @description Processes standard policies for cloning
     * @param context The cloning context
     */
    private void processStandardPolicies(RI_RenewPolicyCloningContext context) {
        dbService.clonePoliciesAndUpdateOriginals(
            context.getStandardPoliciesToClone(),
            context.getStandardOriginalVsCloned()
        );
    }

    /**
     * @description Processes LOB policies for cloning
     * @param context The cloning context
     */
    private void processLOBPolicies(RI_RenewPolicyCloningContext context) {
        dbService.clonePoliciesAndUpdateOriginals(context.getLOBPoliciesToClone(), context.getLOBOriginalVsCloned());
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
        if (policyIds.isEmpty()) {
            return new Map<Id, List<VRNA__Policy__c>>();
        }

        Map<Id, List<VRNA__Policy__c>> parentPoliciesByPolicyId = new Map<Id, List<VRNA__Policy__c>>();
        String query = queryBuilder.buildLOBPoliciesQuery(policyIds);
        List<VRNA__Policy__c> policies = Database.query(query);

        for (VRNA__Policy__c policy : policies) {
            Id parentId = policy.VRNA__LOBs_Parent_Policy__c;
            if (!parentPoliciesByPolicyId.containsKey(parentId)) {
                parentPoliciesByPolicyId.put(parentId, new List<VRNA__Policy__c>());
            }
            parentPoliciesByPolicyId.get(parentId).add(policy);
        }

        return parentPoliciesByPolicyId;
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
