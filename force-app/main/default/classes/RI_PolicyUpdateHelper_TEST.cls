/**
 * @description Test class for RI_PolicyUpdateHelper
 * @date 2026-01-22
 */
@IsTest
private class RI_PolicyUpdateHelper_TEST {
    /**
     * @description Test that populateConsentDetails populates the field with default HTML when blank
     */
    @IsTest
    static void testPopulateConsentDetailsWithBlankField() {
        // Create policy in memory with blank Consent_Details__c
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.Consent_Details__c = null;

        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        System.assertEquals(
            RI_PolicyUpdateHelper.DEFAULT_CONSENT_DETAILS,
            policy.Consent_Details__c,
            'Consent_Details__c should be populated with default HTML content when blank'
        );
    }

    /**
     * @description Test that populateConsentDetails does not overwrite existing value
     */
    @IsTest
    static void testPopulateConsentDetailsDoesNotOverwriteExistingValue() {
        // Create policy in memory with existing Consent_Details__c value
        VRNA__Policy__c policy = new VRNA__Policy__c();
        String existingValue = '<p>Custom consent details already provided</p>';
        policy.Consent_Details__c = existingValue;

        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        System.assertEquals(
            existingValue,
            policy.Consent_Details__c,
            'Consent_Details__c should not be overwritten if it already has a value'
        );
    }

    /**
     * @description Test that populateConsentDetails handles empty string
     */
    @IsTest
    static void testPopulateConsentDetailsWithEmptyString() {
        // Create policy in memory with empty Consent_Details__c
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.Consent_Details__c = '';

        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(new List<VRNA__Policy__c>{ policy });
        Test.stopTest();

        System.assertEquals(
            RI_PolicyUpdateHelper.DEFAULT_CONSENT_DETAILS,
            policy.Consent_Details__c,
            'Consent_Details__c should be populated with default HTML content when empty string'
        );
    }

    /**
     * @description Test that populateConsentDetails handles null list
     */
    @IsTest
    static void testPopulateConsentDetailsWithNullList() {
        Test.startTest();
        RI_PolicyUpdateHelper.populateConsentDetails(null);
        Test.stopTest();

        // Should not throw an exception when null list is passed
        System.assert(true, 'populateConsentDetails should handle null input without throwing');
    }
}
