// This is a wrapper object for the Opportunity Detail object on the Incoming Inbound Lead Request
@SuppressWarnings('PMD.OneDeclarationPerLine, PMD.ExcessivePublicCount, PMD.TooManyFields')
@isTest
public with sharing class RI_OpportunityDetail {
    public String productType;
    public String productTypeDesc;
    public String effectiveDate;
    public PriorPolicy priorPolicy;
    public RI_AutoOpportunity auto;
    public RI_HomeOpportunity home;
    public RI_TruckingOpportunity trucking;
    public List<Property> properties;

    public List<Document> documents;

    public AgentAcquisition agentAcquisition;

    public RenewalPreparation renewalPreparation;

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

    public class WorkExperience {
        public Boolean selectionIndicator;
        public String fromDate;
        public String tillDate;
        public String employersName;
        public String position;
        public RI_Address employersAddress;
        public String totalYearsOfExperience;
    }

    public class PriorPolicy {
        public Boolean priorPolicyIndicator;
        public String carrierCode, expirationDate, totalPremium, policyTermCode;
    }

    public class Document {
        public String dmsId, name, type, subType, label, extension, downloadUri;
        public Integer size;
    }

    public class Property {
        public RI_Address address;
    }

    public class RenewalPreparation {
        public Boolean recentClaim;
        public Boolean changeInUser;
        public Boolean changeInPrice;
        public Boolean changeInVehicle;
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
    }
}
