/**
 * @description Data Transfer Object (DTO) classes for Salesforce objects
 */
public class RI_SFObjectDTO {
    /**
     * @description Container class that holds object data
     */
    public class DataContainer {
        public AccountDTO account;
        public List<PolicyDTO> policyList;
        public PLCoverageDTO plCoverage;
        public PropertyDTO property;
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
    }
}
