/**
 * @description Payload structure for Quick Create account creation.
 *              Mirrors the data structure from the LWC forms.
 *
 * @author Renegade Insurance
 * @since 2026-03
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields')
public with sharing class RI_QuickCreatePayload {
    /** @description Account details from the form */
    @AuraEnabled
    public AccountDetails accountDetails { get; set; }

    /** @description Department type (Personal or Commercial) */
    @AuraEnabled
    public String department { get; set; }

    /** @description Whether to allow duplicate account creation */
    @AuraEnabled
    public Boolean allowDuplicates { get; set; }

    /**
     * @description Account details from the form
     */
    public class AccountDetails {
        /** @description Contact first name */
        @AuraEnabled
        public String firstName { get; set; }

        /** @description Contact last name */
        @AuraEnabled
        public String lastName { get; set; }

        /** @description Insured/account name */
        @AuraEnabled
        public String insuredName { get; set; }

        /** @description Contact email address */
        @AuraEnabled
        public String email { get; set; }

        /** @description Contact phone number */
        @AuraEnabled
        public String phone { get; set; }

        /** @description Lead source for the account */
        @AuraEnabled
        public String leadSource { get; set; }

        /** @description Selected referral partner ID */
        @AuraEnabled
        public String selectedPartnerId { get; set; }

        /** @description Selected referral customer ID */
        @AuraEnabled
        public String selectedCustomerId { get; set; }

        /** @description Name for new partner creation */
        @AuraEnabled
        public String newPartnerName { get; set; }

        /** @description Billing address details */
        @AuraEnabled
        public AddressDetails address { get; set; }

        /** @description Risk/physical address details (when different from billing) */
        @AuraEnabled
        public AddressDetails riskAddress { get; set; }

        /** @description Whether risk address is same as billing address */
        @AuraEnabled
        public Boolean riskAddressSameAsBilling { get; set; }

        /** @description Business/company name */
        @AuraEnabled
        public String businessName { get; set; }

        /** @description Date business started */
        @AuraEnabled
        public String dateBusinessStarted { get; set; }

        /** @description Business phone number */
        @AuraEnabled
        public String businessPhone { get; set; }

        /** @description NAICS industry code */
        @AuraEnabled
        public String naicsCode { get; set; }

        /** @description Federal Employer Identification Number */
        @AuraEnabled
        public String fein { get; set; }

        /** @description Description of business operations */
        @AuraEnabled
        public String descriptionOfOperations { get; set; }
    }

    /**
     * @description Address details
     */
    public class AddressDetails {
        /** @description Street address */
        @AuraEnabled
        public String street { get; set; }

        /** @description City */
        @AuraEnabled
        public String city { get; set; }

        /** @description State code */
        @AuraEnabled
        public String state { get; set; }

        /** @description Postal/ZIP code */
        @AuraEnabled
        public String postalCode { get; set; }

        /** @description Country */
        @AuraEnabled
        public String country { get; set; }
    }
}
