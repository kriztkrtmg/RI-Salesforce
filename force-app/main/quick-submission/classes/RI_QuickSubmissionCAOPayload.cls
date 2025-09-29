/**
 * @description Payload structure to create Contact, Account and Policy
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields')
public class RI_QuickSubmissionCAOPayload {
    /**
     * @description Account details
     */
    @AuraEnabled
    public AccountDetails accountDetails { get; set; }

    /**
     * @description Policy details
     */
    @AuraEnabled
    public PolicyDetails policyDetails { get; set; }

    /**
     * @description Line of Business
     */
    @AuraEnabled
    public String lob { get; set; }

    /**
     * @description Department
     */
    @AuraEnabled
    public String department { get; set; }

    /**
     * @description Account details
     */
    public class AccountDetails {
        /**
         * @description Account ID (for updates)
         */
        @AuraEnabled
        public String accountId { get; set; }

        /**
         * @description First name
         */
        @AuraEnabled
        public String firstName { get; set; }

        /**
         * @description Last name
         */
        @AuraEnabled
        public String lastName { get; set; }

        /**
         * @description Email
         */
        @AuraEnabled
        public String email { get; set; }

        /**
         * @description Home phone
         */
        @AuraEnabled
        public String homePhone { get; set; }

        /**
         * @description Mobile phone
         */
        @AuraEnabled
        public String mobilePhone { get; set; }

        /**
         * @description Lead source
         */
        @AuraEnabled
        public String leadSource { get; set; }

        /**
         * @description Selected partner ID
         */
        @AuraEnabled
        public String selectedPartnerId { get; set; }

        /**
         * @description Selected customer ID
         */
        @AuraEnabled
        public String selectedCustomerId { get; set; }

        /**
         * @description Address details
         */
        @AuraEnabled
        public AddressDetails address { get; set; }

        /**
         * @description Company name
         */
        @AuraEnabled
        public String companyName { get; set; }

        /**
         * @description DBA name
         */
        @AuraEnabled
        public String dbaName { get; set; }

        /**
         * @description Date business started
         */
        @AuraEnabled
        public String dateBusinessStarted { get; set; }

        /**
         * @description Business phone
         */
        @AuraEnabled
        public String businessPhone { get; set; }

        /**
         * @description NAICS details
         */
        @AuraEnabled
        public NaicsDetails naics { get; set; }
    }

    /**
     * @description Address details
     */
    public class AddressDetails {
        /**
         * @description Street
         */
        @AuraEnabled
        public String street { get; set; }

        /**
         * @description City
         */
        @AuraEnabled
        public String city { get; set; }

        /**
         * @description State
         */
        @AuraEnabled
        public String state { get; set; }

        /**
         * @description Postal code
         */
        @AuraEnabled
        public String postalCode { get; set; }

        /**
         * @description Country
         */
        @AuraEnabled
        public String country { get; set; }
    }

    /**
     * @description NAICS
     */
    public class NaicsDetails {
        /**
         * @description NAICS code
         */
        @AuraEnabled
        public String naicsCode { get; set; }

        /**
         * @description Description
         */
        @AuraEnabled
        public String description { get; set; }

        /**
         * @description SIC code
         */
        @AuraEnabled
        public String sicCode { get; set; }

        /**
         * @description National industry title
         */
        @AuraEnabled
        public String nationalIndustryTitle { get; set; }
    }

    /**
     * @description Policy details
     */
    public class PolicyDetails {
        /**
         * @description Policy ID (for updates)
         */
        @AuraEnabled
        public String policyId { get; set; }

        /**
         * @description Policy coverage type
         */
        @AuraEnabled
        public String policyCoverageType { get; set; }

        /**
         * @description Policy number
         */
        @AuraEnabled
        public String policyNumber { get; set; }

        /**
         * @description Carrier
         */
        @AuraEnabled
        public String carrier { get; set; }

        /**
         * @description Effective date
         */
        @AuraEnabled
        public String effectiveDate { get; set; }

        /**
         * @description Expiration date
         */
        @AuraEnabled
        public String expirationDate { get; set; }

        /**
         * @description Policy bound date
         */
        @AuraEnabled
        public String policyBoundDate { get; set; }

        /**
         * @description Premium
         */
        @AuraEnabled
        public String premium { get; set; }

        /**
         * @description House policy indicator
         */
        @AuraEnabled
        public Boolean house { get; set; }

        /**
         * @description Agency Code
         */
        @AuraEnabled
        public String agencyCode { get; set; }
    }
}
