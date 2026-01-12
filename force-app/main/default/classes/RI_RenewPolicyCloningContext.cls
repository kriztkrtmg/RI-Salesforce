/**
 * @description Context class to hold policy cloning data and relationships
 */
public class RI_RenewPolicyCloningContext {
    private List<VRNA__Policy__c> standardPoliciesToClone;
    private Map<VRNA__Policy__c, VRNA__Policy__c> standardOriginalVsCloned;
    private List<VRNA__Policy__c> lobPoliciesToClone;
    private Map<VRNA__Policy__c, VRNA__Policy__c> lobOriginalVsCloned;

    /**
     * @description Constructor for RI_RenewPolicyCloningContext
     */
    public RI_RenewPolicyCloningContext() {
        this.standardPoliciesToClone = new List<VRNA__Policy__c>();
        this.standardOriginalVsCloned = new Map<VRNA__Policy__c, VRNA__Policy__c>();
        this.lobPoliciesToClone = new List<VRNA__Policy__c>();
        this.lobOriginalVsCloned = new Map<VRNA__Policy__c, VRNA__Policy__c>();
    }

    /**
     * @description Adds a standard policy for cloning
     * @param original The original policy
     * @param cloned The cloned policy
     */
    public void addStandardPolicy(VRNA__Policy__c original, VRNA__Policy__c cloned) {
        standardPoliciesToClone.add(cloned);
        standardOriginalVsCloned.put(original, cloned);
    }

    /**
     * @description Adds a LOB policy for cloning
     * @param original The original LOB policy
     * @param cloned The cloned LOB policy
     */
    public void addLOBPolicy(VRNA__Policy__c original, VRNA__Policy__c cloned) {
        lobPoliciesToClone.add(cloned);
        lobOriginalVsCloned.put(original, cloned);
    }

    /**
     * @description Checks if there are standard policies to clone
     * @return Boolean true if there are standard policies to clone
     */
    public Boolean hasStandardPoliciesToClone() {
        return !standardPoliciesToClone.isEmpty();
    }

    /**
     * @description Checks if there are LOB policies to clone
     * @return Boolean true if there are LOB policies to clone
     */
    public Boolean hasLOBPoliciesToClone() {
        return !lobPoliciesToClone.isEmpty();
    }

    /**
     * @description Gets the list of standard policies to clone
     * @return List<VRNA__Policy__c> standard policies to clone
     */
    public List<VRNA__Policy__c> getStandardPoliciesToClone() {
        return standardPoliciesToClone;
    }

    /**
     * @description Gets the standard original vs cloned mapping
     * @return Map<VRNA__Policy__c, VRNA__Policy__c> original to cloned mapping
     */
    public Map<VRNA__Policy__c, VRNA__Policy__c> getStandardOriginalVsCloned() {
        return standardOriginalVsCloned;
    }

    /**
     * @description Gets the list of LOB policies to clone
     * @return List<VRNA__Policy__c> LOB policies to clone
     */
    public List<VRNA__Policy__c> getLOBPoliciesToClone() {
        return lobPoliciesToClone;
    }

    /**
     * @description Gets the LOB original vs cloned mapping
     * @return Map<VRNA__Policy__c, VRNA__Policy__c> original to cloned mapping
     */
    public Map<VRNA__Policy__c, VRNA__Policy__c> getLOBOriginalVsCloned() {
        return lobOriginalVsCloned;
    }

    /**
     * @description Gets all original policy IDs that were processed (both standard and LOB)
     * @return Set<Id> all original policy IDs
     */
    public Set<Id> getAllOriginalPolicyIds() {
        Set<Id> allIds = new Set<Id>();
        for (VRNA__Policy__c policy : standardOriginalVsCloned.keySet()) {
            allIds.add(policy.Id);
        }
        for (VRNA__Policy__c policy : lobOriginalVsCloned.keySet()) {
            allIds.add(policy.Id);
        }
        return allIds;
    }
}
