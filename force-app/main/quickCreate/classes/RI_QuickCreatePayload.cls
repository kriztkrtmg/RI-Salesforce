/**
 * @description Payload structure for Quick Create account creation.
 *              Mirrors the data structure from the LWC forms.
 *
 * @author Renegade Insurance
 * @since 2026-03
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields')
public with sharing class RI_QuickCreatePayload {
    @AuraEnabled
    public AccountDetails accountDetails { get; set; }

    @AuraEnabled
    public String department { get; set; }

    @AuraEnabled
    public Boolean allowDuplicates { get; set; }

    /**
     * @description Account details from the form
     */
    public class AccountDetails {
        @AuraEnabled
        public String firstName { get; set; }

        @AuraEnabled
        public String lastName { get; set; }

        @AuraEnabled
        public String insuredName { get; set; }

        @AuraEnabled
        public String email { get; set; }

        @AuraEnabled
        public String phone { get; set; }

        @AuraEnabled
        public String leadSource { get; set; }

        @AuraEnabled
        public String selectedPartnerId { get; set; }

        @AuraEnabled
        public String selectedCustomerId { get; set; }

        @AuraEnabled
        public String newPartnerName { get; set; }

        @AuraEnabled
        public AddressDetails address { get; set; }

        @AuraEnabled
        public String businessName { get; set; }

        @AuraEnabled
        public String dateBusinessStarted { get; set; }

        @AuraEnabled
        public String businessPhone { get; set; }

        @AuraEnabled
        public String naicsCode { get; set; }

        @AuraEnabled
        public String fein { get; set; }
    }

    /**
     * @description Address details
     */
    public class AddressDetails {
        @AuraEnabled
        public String street { get; set; }

        @AuraEnabled
        public String city { get; set; }

        @AuraEnabled
        public String state { get; set; }

        @AuraEnabled
        public String postalCode { get; set; }

        @AuraEnabled
        public String country { get; set; }
    }
}
