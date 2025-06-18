/**
 * @description Helper class for policy short link update
 */
public with sharing class RI_PolicyShortLinkUpdateHelper {
    private static final String BASE_URL = Label.Insured_App_Base_URL;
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

        retrieveAndUpdateShortLinksForPolicies(policyIds);
    }

    /**
     * @description Updates the policy with the renewal summary short link.
     * @param recordIds List of policy IDs
     */
    @Future(callout=true)
    private static void retrieveAndUpdateShortLinksForPolicies(List<Id> recordIds) {
        List<VRNA__Policy__c> recordsToUpdate = new List<VRNA__Policy__c>();

        for (Id recordId : recordIds) {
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

        if (!recordsToUpdate.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            update recordsToUpdate;
        }
    }
}
