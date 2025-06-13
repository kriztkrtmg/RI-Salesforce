/**
 * @description Helper class for policy short link update
 */
public with sharing class RI_PolicyShortLinkUpdateHelper {
    /**
     * @description Updates the policy with the renewal summary short link.
     * @param recordIds List of policy IDs
     */
    @Future(callout=true)
    public static void updatePoliciesWithRenewalSummaryShortLink(List<Id> recordIds) {
        System.debug('recordIds: ' + recordIds);
        if (recordIds == null || recordIds.isEmpty()) {
            return;
        }

        String baseUrl = 'https://customer.renegadeinsurance.com/app/renewal-summary/';
        String domain = 'rngds.info';
        String tag = 'RenewalSummary';

        List<VRNA__Policy__c> recordsToUpdate = new List<VRNA__Policy__c>();

        for (Id recordId : recordIds) {
            String longUrl = baseUrl + recordId;
            System.debug('longUrl: ' + longUrl);

            if (String.isBlank(longUrl)) {
                continue;
            }

            try {
                RI_TinyUrlService.TinyUrlResponse response = RI_TinyUrlService.createShortUrl(longUrl, domain, tag);
                System.debug('response: ' + response);

                if (response != null && !String.isBlank(response.tiny_url)) {
                    System.debug('response.tiny_url: ' + response.tiny_url);
                    recordsToUpdate.add(
                        new VRNA__Policy__c(Id = recordId, Customer_Renewal_Short_Url__c = response.tiny_url)
                    );
                }
            } catch (RI_TinyUrlService.TinyUrlException ex) {
                System.debug('ex: ' + ex);
                continue;
            }
        }

        if (!recordsToUpdate.isEmpty() && Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            System.debug('recordsToUpdate: ' + recordsToUpdate);
            update recordsToUpdate;
        }
    }
}
