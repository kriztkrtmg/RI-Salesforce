/**
 * @description Payload structure to create Contact, Account and Policy
 */
public with sharing class RI_QuickSubmissionCAOPayload {
    public AccountDetails accountDetails;
    public PolicyDetails policyDetails;
    public String lob;
    public String department;

    /**
     * @description Account details
     */
    public class AccountDetails {
        public String firstName;
        public String lastName;
        public String email;
        public String homePhone;
        public String mobilePhone;
        public String leadSource;
        public AddressDetails address;

        public String companyName;
        public String dateBusinessStarted;
        public String businessPhone;
        public NaicsDetails naics;
    }

    /**
     * @description Address details
     */
    public class AddressDetails {
        public String street;
        public String city;
        public String state;
        public String postalCode;
        public String country;
    }

    /**
     * @description NAICS
     */
    public class NaicsDetails {
        public String naicsCode;
        public String description;
        public String sicCode;
        public String nationalIndustryTitle;
    }

    /**
     * @description Policy details
     */
    public class PolicyDetails {
        public String policyCoverageType;
        public String carrier;
        public String effectiveDate;
        public String expirationDate;
        public String premium;
        public String wonQuoteOtherDetails;
        public String policyTerm;
    }
}
