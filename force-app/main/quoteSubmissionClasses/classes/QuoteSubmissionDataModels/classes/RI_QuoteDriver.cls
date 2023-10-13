@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields')
public with sharing class RI_QuoteDriver {
    public String id,
        givenName,
        otherGivenName,
        surname,
        driverType;
    public Long birthdate; //Assuming this is a long
    public String gender,
        maritalStatus,
        taxId,
        occupationClass;
    public Boolean defensiveDriverIndicator,
            goodDriverIndicator,
            matureDriverIndicator;
    public String driverRelationshipToApplicant;
    public Boolean financialResponsibilityFilingIndicator;
    public Long defensiveDriverDate;
    public List<FinancialResponsibilityFiling> financialResponsibilityFilings;
    public String educationLevelCode;
    public Boolean inAccidentIndicator;
    public List<AccidentViolation> accidentViolations;
    public List<License> licenses;
    public DriverViolationInfo driverViolationInfo;
    public Map<String, RI_QuoteAddress> questionAnswers; //Key here is Question Code
    public class FinancialResponsibilityFiling {
        public Long filingOriginalDate;
        public Integer sr22FilingCaseNumber;
        public String stateOrProvinceCode,
            reasonForFilingDesc;
        public Integer fr44Indicator;
    }

    public class AccidentViolation {
        public String accidentViolationDesc;
        public Long accidentViolationDate;
        public Double damageTotalAmount,
            collisionAmount,
            medicalPaymentAmount,
            bodilyInjuryAmount,
            propertyDamageAmount;
        public String vehicleInvolved;
    }

    public class License {
        public String licenseStatus,
            licenseState;
        public Long licensedDate;
        public String licenseSuspendedRevokedIndicator;
    }

    public class DriverViolationInfo {
        public String stateOrProvinceCode;
    }
}