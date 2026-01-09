/**
 * @description Data Transfer Object (DTO) classes for Salesforce objects
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields')
public class RI_SFObjectDTO {
    /**
     * @description Container class that holds object data
     */
    public class DataContainer {
        public AccountDTO account;
        public PolicyDTO policy;
        public PLCoverageDTO plCoverage;
        public PropertyDTO property;
        public List<ProposedCarrierDTO> proposedCarriers;
        public List<QuoteResponseDTO> quoteResponses;

        public List<PolicyDTO> policies;
        // public List<ContactDTO> contacts;
        // public List<DriverDTO> drivers;
        // public List<VehicleDTO> vehicles;
    }

    /**
     * @description Policy data transfer object containing policy-specific information
     */
    public class PolicyDTO {
        public String legacyPolicyId;
        public Date effectiveDate;
        public Date expirationDate;
        public String policyNumber;
        public String policyType;
        public String policyDepartment;
        public String policyTerm;
        public String policyRiskState;
        public Decimal initialPremium;
        public String status;
        public String issuingCarrier;
        public String billingCompany;
        public Date dateSold;
        public String paymentMethod;
        public String payMode;
        public String billingType;
        public String billingFrequency;
        public String riskAddressStreet;
        public String riskAddressStateCode;
        public String riskAddressCity;
        public String riskAddressPostalCode;
        public String riskAddressCountryCode;
        public String agencyName;
        public String branchName;
    }

    /**
     * @description Account data transfer object containing account-specific information
     */
    public class AccountDTO {
        public String firstName;
        public String lastName;
        public String gender;
        public Date dateOfBirth;
        public String cellPhone;
        public String agencyName;
        public String branchName;
        public String legacyAccountId;
        public String email;
    }

    /**
     * @description PL Coverage data transfer object containing PL Coverage specific information
     */
    public class PLCoverageDTO {
        public Boolean autoCoverage;
        public Boolean homeownersCoverage;
        public Decimal dwellingLimit; // Coverage A
        public Decimal otherStructureLimit; // Coverage B
        public Decimal personalPropertyLimit; // Coverage C
        public Decimal lossOfUseLimit; // Coverage D
        public Decimal personalLiability; // Coverage E
        public Decimal medicalPayment; // Coverage F
        public Decimal windHailDeductible;
        public Decimal annualHurricaneDeductible;
    }

    /**
     * @description Property data transfer object containing property-specific information
     */
    public class PropertyDTO {
        public String propertyStateCode;
        public String propertyStreet;
        public String propertyPostalCode;
        public String propertyCity;
        public String propertyCounty;
        public Boolean basement;
        public Boolean burglarAlarm;
        public String buildingQualityCode;
        public Boolean businessOnPremises;
        public String constructionStyle;
        public Integer distanceToFireStation;
        public Integer distanceToFireHydrant;
        public String dwellingUsage;
        public Boolean electricalUpdate;
        public String electricalUpdateType;
        public String electricalUpdateYear;
        public String exteriorWallMaterial;
        public Boolean fireExtinguisher;
        public String fireProtectionClass;
        public String floodZone;
        public String foundationType;
        public Integer fullBathCount;
        public String gatedCommunityCode;
        public Integer halfBathCount;
        public Boolean heatingUpdate;
        public String heatingUpdateType;
        public String heatingUpdateYear;
        public Boolean plumbingUpdate;
        public String plumbingUpdateType;
        public String plumbingUpdateYear;
        public String primaryHeatSource;
        public String protectionClass;
        public Date purchaseDate;
        public Decimal purchasePrice;
        public String roofMaterial;
        public String roofShape;
        public Boolean roofUpdate;
        public String roofUpdateType;
        public String roofUpdateYear;
        public String secondaryHeatSourceCode;
        public Boolean sprinklerProtectionDevice;
        public Integer squareFeet;
        public String stories;
        public Boolean swimmingPool;
        public Boolean swimmingPoolDivingBoard;
        public Boolean swimmingPoolFence;
        public String swimmingPoolType;
        public Boolean trampolineOnPremises;
        public Boolean underConstruction;
        public Boolean withinCityLimits;
        public Boolean woodBurningStove;
        public String yearBuilt;
    }

    /**
     * @description Proposed Carrier data transfer object containing quote-specific information
     */
    public class ProposedCarrierDTO {
        public Id policyId;
        public Id carrierAccountId;
        public Id billingCompanyId;
        public String policyTerm;
        public Decimal premium;
        public String source;
        public String status;
    }

    /**
     * @description Quote Response data transfer object containing quote-specific information
     */
    public class QuoteResponseDTO {
        public Id policyId;
        public String transactionId;
        public Boolean success;
        public String source;
        public String name;
        public String failedReason;
        public String carrierName;
        public String carrierCode;
        public String status;
    }
}
