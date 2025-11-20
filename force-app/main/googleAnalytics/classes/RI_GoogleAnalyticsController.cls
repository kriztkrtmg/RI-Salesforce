/**
 * @description       : Controller for Google Analytics.
 * @author            : Arijeet
 * @group             : Google Analytics
 * @last modified on  : 11-20-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_GoogleAnalyticsController {
    /**
     * @description Retrieves the GA4 Measurement ID from the Google_Analytics__c hierarchy custom setting.
     * @return String GA Measurement ID or null if not configured.
     */
    @AuraEnabled(cacheable=true)
    public static String getMeasurementId() {
        Google_Analytics__c defaults = Google_Analytics__c.getOrgDefaults();
        if (defaults == null) {
            return null;
        }

        return defaults.MeasurementID__c;
    }
}


