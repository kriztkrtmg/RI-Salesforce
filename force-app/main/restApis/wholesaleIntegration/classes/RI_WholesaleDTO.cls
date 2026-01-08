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

    public class PersonalDTO {
        public String submissionId;
        public PrimaryInsured insured;
        public PriorPolicy priorPolicyInfo;
        public List<Policy> policies;
        public List<Driver> drivers;
        public List<Vehicle> vehicles;
        public Dwelling dwelling;
        public HomeCoverage homeCoverages;
        public AutoCoverage autoCoverages;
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

    public class PrimaryInsured {
        public String insuredId;
        public String type;
        public String firstName;
        public String lastName;
        public String dateOfBirth;
        public String maritalStatus;
        public String ssn;
        public String relation;
        public String industry;
        public String occupation;
        public String yearsWithEmployer;
        public String yearsWithPreviousEmployer;
        public String education;
        public List<Contact> contacts;
        public String referralSource;
        public Address physicalAddress;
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
        public String middleName;
        public String lastName;
        public String email;
        public String phone;
        public String preferredContactMethod;
        public String preferredContactTime;
        public Boolean primaryContact;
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

    public class PriorPolicy {
        public String policyId;
        public String priorCarrier;
        public String priorExpirationDate;
        public String priorLiabilityLimits;
        public String priorPolicyTerm;
        public String reasonNoPrior;
        public String priorPolicyPremium;
        public String yearsWithPriorCarrier;
        public String monthsWithPriorCarrier;
        public String yearsWithContinuousCoverage;
        public String monthsWithContinuousCoverage;
    }

    /**
     * @description Policy DTO
     */
    @SuppressWarnings('PMD.TooManyFields, Design.TooManyFields, PMD.ExcessivePublicCount')
    public class Policy {
        public String policyId;
        public String policyNumber;
        public String policyType;
        public String policyDepartment;
        public String effectiveDate;
        public String expirationDate;
        public String policyTerm;
        public String primaryRiskState;
        public String premium;
        public String status;
        public String writingCompany;
        public String billingCompany;
        public String dateSold;
        public String paymentMethod;
        public String payMode;
        public String billingType;
        public String billingFrequency;
        public String firstNamedInsured;
        public String targetPremium;
        public Address riskAddress;
        public Agency agency;
        public CreditsInfo creditsInfo;
        public String underwritingNotes;
    }

    public class CreditsInfo {
        public String policyId;
        public String multiPolicyDiscount;
        public String loyaltyDiscount;
        public String priorInsurance;
        public String claimFreeDiscount;
        public String newBusinessDiscount;
        public String paidInFull;
        public String autopay;
        public String paperless;
        public String eftDiscount;
        public String matureDiscount;
        public String retireesCredit;
        public String nonSmoker;
        public String marriedDiscount;
        public String aaaMember;
        public String associationMember;
        public String employerGroup;
        public String militaryDiscount;
        public String multiCar;
        public String homeownership;
        public String retirementCommunity;
        public String limitedAccessCommunity;
        public String gatedCommunity;
        public String visibleToNeighbor;
        public String mannedSecurity;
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

    public class Driver {
        public String driverId;
        public String firstName;
        public String middleName;
        public String lastName;
        public String dateOfBirth;
        public String gender;
        public String maritalStatus;
        public String relationship;
        public String ssn;
        public String industry;
        public String occupation;
        public String licenseStatus;
        public String dateFirstLicensed;
        public String licenseNumber;
        public String licenseState;
        public String ratedDriver;
        public String defensiveDriverCourseDate;
        public String licenseSuspended;
        public String sr22Required;
        public String fr44Required;
        public String goodStudent;
        public String distantStudent;
        public String driverEducation;
        public String matureDriver;
        public String goodDriver;
        public String primaryDriver;
    }

    public class Vehicle {
        public String vehicleId;
        public String vin;
        public String year;
        public String make;
        public String model;
        public String subModel;
        public String purchaseDate;
        public String passiveRestraints;
        public String antiLockBrakes;
        public String daytimeRunningLights;
        public String costNewValue;
        public String antiTheft;
        public String vehicleUse;
        public String milesOneWay;
        public String daysPerWeek;
        public String weeksPerMonth;
        public String annualMiles;
        public String currentOdometer;
        public String performance;
        public String modificationValue;
        public String newCar;
        public String ownershipType;
        public String carpool;
        public String telematics;
        public String transportationNetworkCompany;
        public Address garagingAddress;
        public String primaryVehicle;
        public VehicleCoverage vehicleCoverages;
    }

    public class VehicleCoverage {
        public String collisionDeductible;
        public String otherCollisionDeductible;
        public String rentalDeductible;
        public String towingDeductible;
    }

    public class AutoCoverage {
        public String policyId;
        public String bodilyInjury;
        public String propertyDamage;
        public String medicalPayments;
        public String uninsuredMotoristBodilyInjury;
        public String uninsuredMotoristPropertyDamage;
        public String underinsuredMotoristBodilyInjury;
        public String underinsuredMotoristPropertyDamage;
        public String personalInjuryProtection;
        public String tortOption;
    }

    public class HomeCoverage {
        public String policyId;
        public String dwelling;
        public String replacementCost;
        public String otherStructures;
        public String personalProperty;
        public String lossOfUse;
        public String personalLiability;
        public String medicalPayments;
        public String allPerilsDeductible;
        public String theftDeductible;
        public String windDeductible;
        public String hurricaneDeductible;
    }

    public class Dwelling {
        public Underwriting underwriting;
        public HomeInfo homeInfo;
        public OccupancyAndUsage occupanyAndUsage;
        public Protection protection;
        public GeographicalInfo geographicalInfo;
        public Roof roof;
        public Interior interior;
        public Construction construction;
        public Utilities utilities;
        public Updates updates;
    }

    public class Underwriting {
        public String propertyInsCancelledLapsed;
        public String underConstruction;
        public String businessOnPremises;
        public String trampoline;
        public Dogs dogs;
        public SwimmingPool swimmingPool;
    }

    public class Dogs {
        public String dogOnPremises;
        public String breeds;
        public String numberOfDogs;
        public String dogBiteHistory;
    }

    public class SwimmingPool {
        public String hasSwimmingPool;
        public String swimmingPoolFenced;
        public String swimmingPoolType;
    }

    public class HomeInfo {
        public String numberOfStories;
        public String squareFootage;
        public String yearBuilt;
        public String numberOfApartments;
        public String purchaseDate;
        public String purchasePrice;
    }

    public class OccupancyAndUsage {
        public String dwellingUse;
        public String occupancyType;
        public String dwellingType;
        public String numberOfOccupants;
    }

    public class Protection {
        public String burglarAlarm;
        public String deadBolt;
        public String fireProtection;
        public String smokeDetector;
        public String fireExtinguishers;
        public String numberOfFireExtinguishers;
        public String electricCircuitBreaker;
        public String numberOfUnitsInFireDivision;
    }

    public class GeographicalInfo {
        public String distanceToFireStation;
        public String distanceToFireHydrant;
        public String distanceToTidalWater;
        public String distanceToCoastMiles;
        public String protectionClass;
        public String distanceToBrush;
        public String withinCityLimits;
        public String withinProtectedSuburb;
        public String floodZone;
        public String withinFireDistrict;
        public String windSpeed;
    }

    public class Roof {
        public String roofCovering;
        public String roofULClass;
        public String roofShape;
        public String roofDesign;
        public String roofAgeYears;
        public String roofDeckAttachment;
        public String roofToWallAttachment;
        public String secondaryWaterResistance;
    }

    public class Interior {
        public String numberOfFullBaths;
        public String numberOfHalfBaths;
    }

    public class Construction {
        public String constructionType;
        public String foundationType;
        public String exteriorWalls;
    }

    public class Utilities {
        public Heating heating;
        public String numberOfWoodBurningStoves;
    }

    public class Heating {
        public String heatingType;
        public String secondaryHeatingSourceType;
    }

    public class Updates {
        public String roofingUpdate;
        public String roofingUpdateYear;
        public String electricalUpdate;
        public String electricalUpdateYear;
        public String plumbingUpdate;
        public String plumbingUpdateYear;
        public String heatingUpdate;
        public String heatingUpdateYear;
    }
}
