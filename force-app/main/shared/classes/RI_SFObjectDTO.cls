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
    }

    /**
     * @description Policy data transfer object containing policy-specific information
     */
    public class PolicyDTO {
        public Date effectiveDate;
        public Date expirationDate;
    }

    /**
     * @description Account data transfer object containing account-specific information
     */
    public class AccountDTO {
        public Date dateOfBirth;
        public String gender;
        public String cellPhone;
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
        public String dwellingUsage;
        public Boolean electricalUpdate;
        public String electricalUpdateType;
        public String electricalUpdateYear;
        public String exteriorWallMaterial;
        public Boolean fireExtinguisher;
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
