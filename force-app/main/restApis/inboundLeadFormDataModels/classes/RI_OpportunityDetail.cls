@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields')
/**
 * @description Wrapper class for the Opportunity Detail object on the Incoming Inbound Lead Request
 * @author
 * @last modified on  : 06-30-2025
 * @last modified by  : Ranjan Koirala
 * @version 1.0
 */
public with sharing class RI_OpportunityDetail {
    public String productType;
    public String productTypeDesc;
    public String effectiveDate;
    /** External fact transaction identifier; used in response map factTransactionId -> opportunityId (policy Id). */
    public String factTransactionId;
    /** Salesforce Policy (Opportunity) Id; when present, update this policy; when blank, create new policy. */
    public String opportunityId;
    public PriorPolicy priorPolicy;
    public RI_AutoOpportunity auto;
    public RI_HomeOpportunity home;
    public RI_TruckingOpportunity trucking;
    public List<Property> properties;

    /** @description Documents */
    public List<Document> documents;

    /** @description Agent acquisition */
    public AgentAcquisition agentAcquisition;

    /** @description Renewal preparation */
    public RenewalPreparation renewalPreparation;

    /**
     * @description Wrapper class for the Agent Acquisition object on the Incoming Inbound Lead Request
     */
    public class AgentAcquisition {
        public String firstName;
        public String middleName;
        public String lastName;
        public String dob;
        public String gender;
        /** @description Npm number */
        public String npmNumber;
        /** @description Ssn */
        public String ssn;
        /** @description Citizenship */
        public String citizenship;
        /** @description Other citizenship */
        public String otherCitizenship;
        /** @description Any other license */
        public String anyOtherLicense;
        /** @description Residence address */
        public RI_Address residenceAddress;
        /** @description Business address */
        public RI_Address businessAddress;
        /** @description Mailing address */
        public RI_Address mailingAddress;
        /** @description Business phone number */
        public String businessPhoneNumber;
        /** @description Home phone number */
        public String homePhoneNumber;
        /** @description Fax number */
        public String faxNumber;
        /** @description Personal email address */
        public String personalEmailAddress;
        /** @description Business email address */
        public String businessEmailAddress;
        /** @description Mailing address indicator */
        public Boolean mailingAddressIndicator;
        /** @description Misdemeanor indicator */
        public Boolean misdemeanorIndicator;
        /** @description Felony indicator */
        public Boolean felonyIndicator;
        /** @description Military offense indicator */
        public Boolean militaryOffenseIndicator;
        /** @description Administrative proceeding indicator */
        public Boolean administrativeProceedingIndicator;
        /** @description Bankruptcy indicator */
        public Boolean bankruptcyIndicator;
        /** @description Unpaid taxes indicator */
        public Boolean unpaidTaxesIndicator;
        /** @description Fraud indicator */
        public Boolean fraudIndicator;
        /** @description Relationship terminated indicator */
        public Boolean relationshipTerminatedIndicator;
        /** @description Work experience */
        public List<WorkExperience> workExperience;
    }

    /**
     * @description Wrapper class for the Work Experience object on the Incoming Inbound Lead Request
     */
    public class WorkExperience {
        public Boolean selectionIndicator;
        public String fromDate;
        public String tillDate;
        public String employersName;
        public String position;
        /** @description Employers address */
        public RI_Address employersAddress;
        /** @description Total years of experience */
        public String totalYearsOfExperience;
    }

    /**
     * @description Wrapper class for the Prior Policy object on the Incoming Inbound Lead Request
     */
    public class PriorPolicy {
        public Boolean priorPolicyIndicator;
        public String carrierCode;
        public String expirationDate;
        public String totalPremium;
        public String policyTermCode;
    }

    /**
     * @description Wrapper class for the Document object on the Incoming Inbound Lead Request
     */
    public class Document {
        public String dmsId;
        public String name;
        public String type;
        public String subType;
        public String label;
        /** @description Extension */
        public String extension;
        /** @description Download uri */
        public String downloadUri;
        /** @description Size */
        public Integer size;
    }

    /**
     * @description Wrapper class for the Property object on the Incoming Inbound Lead Request
     */
    public class Property {
        public RI_Address address;
    }

    /**
     * @description Wrapper class for the Renewal Preparation object on the Incoming Inbound Lead Request
     */
    public class RenewalPreparation {
        public Boolean recentClaim;
        public Boolean changeInUser;
        public Boolean changeInContact;
        public Boolean changeInVehicle;
        public Boolean changeInPrice;
        /** @description Drive more or less */
        public String driveMoreOrLess;
        /** @description Recent traffic violation */
        public Boolean recentTrafficViolation;
        /** @description Roadside rental reimbursement */
        public Boolean roadsideRentalReimbursement;
        /** @description Vehicle for delivery */
        public Boolean vehicleForDelivery;
        /** @description Youthful driver */
        public Boolean youthfulDriver;
        /** @description Usage based insurance */
        public Boolean usageBasedInsurance;
        /** @description Renovations in last12 months */
        public Boolean renovationsInLast12Months;
        /** @description New valuables added */
        public Boolean newValuablesAdded;
        /** @description Updated safety features */
        public Boolean updatedSafetyFeatures;
        /** @description Rented property */
        public Boolean rentedProperty;
        /** @description Smart home devices */
        public Boolean smartHomeDevices;
        /** @description Interested in flood earthquake service line */
        public Boolean interestedInFloodEarthquakeServiceLine;
        /** @description Is agent submitted */
        public Boolean isAgentSubmitted;
    }
}
