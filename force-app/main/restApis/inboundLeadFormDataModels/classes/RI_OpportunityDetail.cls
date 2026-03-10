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

    public List<Document> documents;

    public AgentAcquisition agentAcquisition;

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
        public String npmNumber;
        public String ssn;
        public String citizenship;
        public String otherCitizenship;
        public String anyOtherLicense;
        public RI_Address residenceAddress;
        public RI_Address businessAddress;
        public RI_Address mailingAddress;
        public String businessPhoneNumber;
        public String homePhoneNumber;
        public String faxNumber;
        public String personalEmailAddress;
        public String businessEmailAddress;
        public Boolean mailingAddressIndicator;
        public Boolean misdemeanorIndicator;
        public Boolean felonyIndicator;
        public Boolean militaryOffenseIndicator;
        public Boolean administrativeProceedingIndicator;
        public Boolean bankruptcyIndicator;
        public Boolean unpaidTaxesIndicator;
        public Boolean fraudIndicator;
        public Boolean relationshipTerminatedIndicator;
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
        public RI_Address employersAddress;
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
        public String extension;
        public String downloadUri;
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
        public String driveMoreOrLess;
        public Boolean recentTrafficViolation;
        public Boolean roadsideRentalReimbursement;
        public Boolean vehicleForDelivery;
        public Boolean youthfulDriver;
        public Boolean usageBasedInsurance;
        public Boolean renovationsInLast12Months;
        public Boolean newValuablesAdded;
        public Boolean updatedSafetyFeatures;
        public Boolean rentedProperty;
        public Boolean smartHomeDevices;
        public Boolean interestedInFloodEarthquakeServiceLine;
        public Boolean isAgentSubmitted;
    }
}
