/**
 * @description Helper class for policy short link update
 */
public with sharing class RI_PolicyShortLinkUpdateHelper {
    private static final String BASE_URL = Label.Insured_App_Base_URL + 'auth/';
    private static final String DOMAIN = 'rngds.info';
    private static final String TAG = 'RenewalSummary';

    /**
     * @description Updates the renewal summary short link for policies that have a prior expired policy.
     * @param policies List of policies
     */
    public static void updatePoliciesWithRenewalSummaryShortLink(List<VRNA__Policy__c> policies) {
        if (policies == null || policies.isEmpty()) {
            return;
        }

        List<Id> policyIds = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (String.isBlank(policy.Customer_Renewal_Short_Url__c) && policy.VRNA__Prior_Expired_Policy__c != null) {
                policyIds.add(policy.Id);
            }
        }

        if (!policyIds.isEmpty()) {
            // Check if we're in a batch context
            if (System.isBatch() || System.isScheduled()) {
                // Use Queueable for batch/scheduled contexts
                System.enqueueJob(new PolicyShortLinkUpdateQueueable(policyIds));
            } else {
                // Use Future method for normal contexts
                retrieveAndUpdateShortLinksForPolicies(policyIds);
            }
        }
    }

    /**
     * @description Updates the policy with the renewal summary short link.
     * @param recordIds List of policy IDs
     */
    @Future(callout=true)
    private static void retrieveAndUpdateShortLinksForPolicies(List<Id> recordIds) {
        processShortLinkUpdates(recordIds);
    }

    /**
     * @description Processes short link updates for the given policy IDs
     * @param recordIds List of policy IDs
     */
    public static void processShortLinkUpdates(List<Id> recordIds) {
        // Limit to 50 records per transaction to avoid callout limits
        // Salesforce allows up to 100 callouts per transaction, so 50 provides a safe buffer
        final Integer maxRecordsPerBatch = 50;

        List<VRNA__Policy__c> recordsToUpdate = new List<VRNA__Policy__c>();
        List<Id> remainingIds = new List<Id>();

        // Process up to maxRecordsPerBatch records in this transaction
        Integer recordsToProcess = Math.min(recordIds.size(), maxRecordsPerBatch);

        for (Integer i = 0; i < recordsToProcess; i++) {
            Id recordId = recordIds[i];
            String longUrl = BASE_URL + 'login?redirect_url=/app/renewal-summary/' + recordId + '&utm_source=sms';
            try {
                RI_TinyUrlService.TinyUrlResponse response = RI_TinyUrlService.createShortUrl(longUrl, DOMAIN, TAG);

                if (response != null && !String.isBlank(response.tiny_url)) {
                    recordsToUpdate.add(
                        new VRNA__Policy__c(Id = recordId, Customer_Renewal_Short_Url__c = response.tiny_url)
                    );
                }
            } catch (RI_TinyUrlService.TinyUrlException ex) {
                Logger.error('Error retrieving short link for policy: ' + recordId, ex.getMessage());
                Logger.saveLog();
                // Continue to the next policy if there is an error
                continue;
            }
        }

        // If there are more records to process, queue another job
        if (recordIds.size() > maxRecordsPerBatch) {
            for (Integer i = maxRecordsPerBatch; i < recordIds.size(); i++) {
                remainingIds.add(recordIds[i]);
            }
            System.enqueueJob(new PolicyShortLinkUpdateQueueable(remainingIds));
        }

        // Update the processed records
        if (!recordsToUpdate.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            update recordsToUpdate;
        }
    }
}
