/**
 * @description Payload structure to create Contact, Account and Policy
 */
public class RI_QuickSubmissionCAOPayload {
    @AuraEnabled
    public AccountDetails accountDetails { get; set; }
    @AuraEnabled
    public PolicyDetails policyDetails { get; set; }
    @AuraEnabled
    public String lob { get; set; }
    @AuraEnabled
    public String department { get; set; }

    /**
     * @description Account details
     */
    public class AccountDetails {
        @AuraEnabled
        public String firstName { get; set; }
        @AuraEnabled
        public String lastName { get; set; }
        @AuraEnabled
        public String email { get; set; }
        @AuraEnabled
        public String homePhone { get; set; }
        @AuraEnabled
        public String mobilePhone { get; set; }
        @AuraEnabled
        public String leadSource { get; set; }
        @AuraEnabled
        public String selectedPartnerId { get; set; }
        @AuraEnabled
        public String selectedCustomerId { get; set; }
        @AuraEnabled
        public AddressDetails address { get; set; }

        @AuraEnabled
        public String companyName { get; set; }
        @AuraEnabled
        public String dateBusinessStarted { get; set; }
        @AuraEnabled
        public String businessPhone { get; set; }
        @AuraEnabled
        public NaicsDetails naics { get; set; }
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

    /**
     * @description NAICS
     */
    public class NaicsDetails {
        @AuraEnabled
        public String naicsCode { get; set; }
        @AuraEnabled
        public String description { get; set; }
        @AuraEnabled
        public String sicCode { get; set; }
        @AuraEnabled
        public String nationalIndustryTitle { get; set; }
    }

    /**
     * @description Policy details
     */
    public class PolicyDetails {
        @AuraEnabled
        public String policyCoverageType { get; set; }
        @AuraEnabled
        public String carrier { get; set; }
        @AuraEnabled
        public String effectiveDate { get; set; }
        @AuraEnabled
        public String expirationDate { get; set; }
        @AuraEnabled
        public String premium { get; set; }
        @AuraEnabled
        public String wonQuoteOtherDetails { get; set; }
        @AuraEnabled
        public String policyTerm { get; set; }
    }
}
