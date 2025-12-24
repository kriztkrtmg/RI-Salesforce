/**
 * @description DTOs for Wholesale integration payload.
 * Contains DTOs for different submission types (Commercial, Personal, etc.)
 */
public class RI_WholesaleDTO {
    /**
     * @description DTO for Commercial wholesale submissions
     */
    public class CommercialDTO {
        public String submissionId;
        public CommercialInsured insured;
        public List<Policy> policies;
    }

    /**
     * @description Commercial Insured DTO
     */
    @SuppressWarnings('PMD.TooManyFields, Design.TooManyFields, PMD.ExcessivePublicCount')
    public class CommercialInsured {
        public String insuredId;
        public String type;
        public List<Contact> contacts;
        public String businessName;
        public String dbaName;
        public String fein;
        public String entityType;
        public String otherEntityType;
        public String referralSource;
        public String website;
        public String businessStartDate;
        public String yearsInIndustry;
        public String naicsCode;
        public String naicsDescription;
        public String naicsSicCode;
        public String naicsIndustryTitle;
        public Address physicalAddress;
        public Operations operations;
    }

    /**
     * @description Operations DTO
     */
    public class Operations {
        public String description;
        public String numberOfEmployees;
        public String fullTimeEmployees;
        public String partTimeEmployees;
        public String annualRevenue;
        public String estimatedPayroll;
        public String numberOfLocations;
    }

    /**
     * @description DTO for Personal wholesale submissions
     * TODO: Implement when Personal submission is supported
     */
    public class PersonalDTO {
        public String submissionId;
        // TODO: Add Personal-specific fields
    }

    /**
     * @description Commercial Contact DTO
     */
    public class Contact {
        public String firstName;
        public String lastName;
        public String email;
        public String phone;
        public String preferredContactMethod;
        public Address mailingAddress;
    }

    /**
     * @description Address DTO
     */
    public class Address {
        public String streetAddress1;
        public String city;
        public String state;
        public String zipCode;
        public String country;
    }

    /**
     * @description Policy DTO
     */
    @SuppressWarnings('PMD.TooManyFields, Design.TooManyFields, PMD.ExcessivePublicCount')
    public class Policy {
        public String policyId;
        public String policyNumber;
        public String policyType;
        public String firstNamedInsured;
        public String policyDepartment;
        public String effectiveDate;
        public String expirationDate;
        public String policyTerm;
        public String targetPremium;
        public String primaryRiskState;
        public String premium;
        public String writingCompany;
        public String billingCompany;
        public String dateSold;
        public String paymentMethod;
        public String payMode;
        public String billingType;
        public String billingFrequency;
        public Address riskAddress;
        public Agency agency;
        public String underwritingNotes;
    }

    /**
     * @description Agency DTO
     */
    public class Agency {
        public String agencyName;
        public String branchName;
        public String agentName;
        public String agentPhone;
        public String agentEmail;
        public String agencyCode;
    }
}
