/**
 * @description Updates the Outreach_URL__c field on Policy records when Outreach records are modified.
 * This method is typically called from a trigger when Outreach records are updated.
 *
 * @author Binod Mishra
 * @date 2025-06-17
 * @version 1.0
 * @see Outreach__c
 * @see VRNA__Policy__c
 */
public with sharing class RI_OutreachLinkToPolicy {
    /**
     * @description Updates the Outreach_URL__c field on Policy records when Outreach records are modified.
     * This method is typically called from a trigger when Outreach records are updated.
     *
     * @param newOutreaches List of new or updated Outreach__c records
     * @param oldOutreachMap Map of old Outreach__c records, keyed by record Id
     *
     * The method performs the following operations:
     * 1. Collects associated Policy IDs and their corresponding new URLs
     * 2. Updates the Outreach_URL__c field on affected Policy records
     */
    public static void updatePolicyWithLink(List<Outreach__c> newOutreaches, Map<Id, Outreach__c> oldOutreachMap) {
        try {
            // Initialize collections to track policies that need updating
            Map<Id, String> policyIdToOutreachUrl = new Map<Id, String>();

            Set<Id> policyIds = processOutreach(newOutreaches, oldOutreachMap, policyIdToOutreachUrl);

            // Exit early if no policies need updating

            if (
                policyIds.isEmpty() ||
                !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
                !Schema.sObjectType.VRNA__Policy__c.isUpdateable()
            ) {
                return;
            }
            // Query affected policies and prepare for update
            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
            for (VRNA__Policy__c policy : [
                SELECT Id, Outreach_URL__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIds
            ]) {
                // Get the new URL for this policy
                String newUrl = policyIdToOutreachUrl.get(policy.Id);
                // Only update if URL has actually changed
                if (newUrl != null && policy.Outreach_URL__c != newUrl) {
                    policy.Outreach_URL__c = newUrl;
                    policiesToUpdate.add(policy);
                }
            }

            // Perform bulk update if there are changes
            if (!policiesToUpdate.isEmpty()) {
                update policiesToUpdate;
            }
        } catch (Exception ex) {
            // Log any errors that occur during processing
            Logger.error('Error updating Policy URLs: ' + ex.getMessage(), ex);
            Logger.saveLog();
        }
    }

    /**
     * @description Processes the Outreach records and returns the set of policy IDs that need updating.
     * @param newOutreaches The list of new Outreach__c records.
     * @param oldOutreachMap The map of old Outreach__c records, keyed by record Id.
     * @param policyIdToOutreachUrl The map of policy IDs to their corresponding Outreach URLs.
     * @return The set of policy IDs that need updating.
     */
    private static Set<Id> processOutreach(
        List<Outreach__c> newOutreaches,
        Map<Id, Outreach__c> oldOutreachMap,
        Map<Id, String> policyIdToOutreachUrl
    ) {
        Set<Id> policyIds = new Set<Id>();

        // Process each new/updated Outreach record
        for (Outreach__c newOutreach : newOutreaches) {
            // Skip processing if no Policy reference exists
            if (newOutreach.Policy__c == null) {
                continue;
            }

            // Retrieve the old record values for comparison
            Outreach__c oldOutreach = oldOutreachMap.get(newOutreach.Id);

            // Check if URL was added, changed, or Policy reference changed
            if (
                (newOutreach.Outreach_URL__c != null &&
                (oldOutreach.Outreach_URL__c == null ||
                oldOutreach.Outreach_URL__c != newOutreach.Outreach_URL__c ||
                oldOutreach.Policy__c != newOutreach.Policy__c))
            ) {
                // Add Policy ID to set and store new URL in map
                policyIds.add(newOutreach.Policy__c);
                policyIdToOutreachUrl.put(newOutreach.Policy__c, newOutreach.Outreach_URL__c);
            }
        }

        return policyIds;
    }

    /**
     * @description Updates the Renewal_Preparation_Status__c field on Policy records when Outreach records are modified.
     * @param newOutreaches The list of new Outreach__c records.
     */
    public static void updatePolicyWithRenewalPreparationStatus(List<Outreach__c> newOutreaches) {
        List<VRNA__Policy__c> policiesToUpdate = getPoliciesToUpdate(newOutreaches);
        if (Schema.sObjectType.VRNA__Policy__c.isUpdateable() && !policiesToUpdate.isEmpty()) {
            update policiesToUpdate;
        }
    }

    /**
     * @description Gets the policies to update
     * @param newOutreaches The list of new outreach records
     * @return The list of policies to update
     */
    private static List<VRNA__Policy__c> getPoliciesToUpdate(List<Outreach__c> newOutreaches) {
        List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
        for (Outreach__c outreach : newOutreaches) {
            if (outreach.FlowType__c == 'RENEWAL_PREPARATION') {
                policiesToUpdate.add(
                    new VRNA__Policy__c(Id = outreach.Policy__c, Renewal_Preparation_Status__c = 'SENT')
                );
            }
        }
        return policiesToUpdate;
    }
}
