/**
 * @description Polymorphic Policy DTO shared across all lines of business for the Submission API.
 *              A single flat PolicyDTO holds every possible field; untouched fields stay null
 *              after JSON.deserialize. LOB-specific sub-trees that have no SF object today
 *              (life insured, beneficiaries, WC classification, trucking ops, umbrella
 *              underlying, mortgagee) are staged on VRNA__Policy__c.Policy_Details_JSON__c.
 */
@SuppressWarnings('PMD.TooManyFields, PMD.ExcessivePublicCount, PMD.FieldNamingConventions, PMD.CyclomaticComplexity')
public class RI_SubmissionPolicyDTO {
    public class PolicyDTO {
        public String policyId;
        public String lineOfBusiness;
        public String department;
        public String effectiveDate;
        public String expirationDate;
        public RI_SubmissionDTO.Address riskAddress;
        public Carrier carrier;
        public Premium premium;
        public Billing billing;
        public String policyNumber;
        public String status;
        public String term;
        public String boundDate;
        public String remarks;
        public Flags flags;
        public String cancellationDate;
        // Submitter identity. Free-form text — not a User lookup. Server stores
        // verbatim and echoes it back on read.
        public String submittedBy;
        // Column-backed metadata
        public String agency;
        public String branch;
        public String paymentType;
        public String policyIssuingState;
        public String limitCategory;
        public String oldProducer;
        // Lookup-backed external ids — callers send the external key (Username for User lookups,
        // accountId for Account lookups); the server resolves and writes the SF Id.
        public String primaryProducer; // Username → VRNA__Primary_Producer__c
        public String subProducer; // accountId → VRNA__Sub_Producer__c
        public String customerServiceRep; // Username → Customer_Service_Representative__c
        public String billingCompany; // accountId → VRNA__Billing_Company__c
        // JSON-only fields — no dedicated SF column. Stashed in Policy_Details_JSON__c
        // and round-tripped on read.
        public String issuingCarrier;
        public String accountManager;
        public String priorExpiredPolicy;
        public String supersededBy;
        public String agencyCode;
        // Optional: caller may explicitly mark the policy as a House placeholder.
        // The legacy flags.isHouse boolean still works; this string-style allows
        // callers to send 'true'/'false' for symmetry with the other JSON-stashed
        // identity fields.
        public String house;

        // Personal auto / commercial auto / trucking
        public List<Driver> drivers;
        public List<Vehicle> vehicles;

        // Homeowners
        public Property property;
        public Mortgagee mortgagee;

        // BOP / Commercial Property
        public List<Location> locations;

        // Life
        public LifeInsured lifeInsured;
        public List<Beneficiary> beneficiaries;

        // Workers Compensation
        public WorkersComp workersComp;

        // Umbrella
        public Umbrella umbrella;

        // General Liability
        public GeneralLiability generalLiability;

        // Trucking
        public TruckingOperations truckingOperations;

        // Shared
        public List<Coverage> coverages;
        public List<QuotedCarrier> quotedCarriers;

        /**
         * @description Returns a Map of the LOB-specific sub-trees that don't have dedicated SF
         *              objects, to be serialized into Policy_Details_JSON__c.
         */
        public Map<String, Object> toPolicyDetailJson() {
            Map<String, Object> out = new Map<String, Object>();
            if (lifeInsured != null) {
                out.put('lifeInsured', lifeInsured);
            }
            if (beneficiaries != null && !beneficiaries.isEmpty()) {
                out.put('beneficiaries', beneficiaries);
            }
            if (workersComp != null) {
                out.put('workersComp', workersComp);
            }
            if (umbrella != null) {
                out.put('umbrella', umbrella);
            }
            if (truckingOperations != null) {
                out.put('truckingOperations', truckingOperations);
            }
            if (mortgagee != null) {
                out.put('mortgagee', mortgagee);
            }
            if (generalLiability != null) {
                out.put('generalLiability', generalLiability);
            }
            // JSON-stashed identity / metadata fields with no dedicated SF column
            if (String.isNotBlank(submittedBy)) {
                out.put('submittedBy', submittedBy);
            }
            if (String.isNotBlank(issuingCarrier)) {
                out.put('issuingCarrier', issuingCarrier);
            }
            if (String.isNotBlank(accountManager)) {
                out.put('accountManager', accountManager);
            }
            if (String.isNotBlank(priorExpiredPolicy)) {
                out.put('priorExpiredPolicy', priorExpiredPolicy);
            }
            if (String.isNotBlank(supersededBy)) {
                out.put('supersededBy', supersededBy);
            }
            if (String.isNotBlank(agencyCode)) {
                out.put('agencyCode', agencyCode);
            }
            if (String.isNotBlank(house)) {
                out.put('house', house);
            }
            return out;
        }
    }

    public class Carrier {
        public String name;
        public String code;
        public String quoteNumber;
    }

    public class Premium {
        public Decimal annual;
        public String currencyIso;
        public Decimal target;
        public Decimal initialAmountCollected;
    }

    public class Billing {
        public String frequency;
        public String type;
        public String payMode;
        public String paymentMethod;
    }

    public class Flags {
        public Boolean isNewBusiness;
        public Boolean isCCV;
        public Boolean billedViaBroker;
        public Boolean isHouse;
        public Boolean postBindInspectionRequired;
        public Boolean offered300kPersonalLiability;
        public Boolean insuredPreferredLowerLiabilityLimit;
    }

    public class Driver {
        public String driverId;
        public String firstName;
        public String middleName;
        public String lastName;
        public String dateOfBirth;
        public String licenseNumber;
        public String licenseState;
        public String licenseClass;
        public Boolean isPrimary;
        public String relationship;
        public String gender;
        public String maritalStatus;
        public String licenseStatus;
        public String firstLicensedDate;
        public Integer yearsExperience;
        public String occupation;
        public String industry;
        public String mvrStatus;
    }

    public class Vehicle {
        public String vehicleId;
        public String vin;
        public Integer year;
        public String make;
        public String model;
        public String usage;
        public String ownershipType;
        public String primaryDriverRef;
        public String bodyType;
        public String color;
        public String vehicleType;
        public String fuelType;
        public String driveSystem;
        public Integer annualMileage;
        public Integer commuteOneWayMiles;
        public String registeredState;
        public String purchaseDate;
        public Decimal costNew;
        public Decimal insuredValue;
        public Integer gvwr;
        public String vehicleClass;
        public String radiusOfOperation;
        public VehicleFeatures features;
        public RI_SubmissionDTO.Address garageAddress;
    }

    public class VehicleFeatures {
        public Boolean antiLockBrakes;
        public Boolean antiTheft;
        public Boolean multiVehicleDiscount;
    }

    public class Property {
        public RI_SubmissionDTO.Address address;
        public String dwellingType;
        public String occupancy;
        public String use_x;
        public Integer yearBuilt;
        public Integer squareFeet;
        public PropertyValuation valuation;
        public String constructionType;
        public String constructionStyle;
        public String buildingQuality;
        public String condition;
        public Integer bedrooms;
        public Integer fullBaths;
        public Integer halfBaths;
        public String roofMaterial;
        public String exteriorWall;
        public PropertyBasement basement;
        public PropertyHvac hvac;
        public PropertyElectrical electrical;
        public PropertySecurity security;
        public PropertyFireProtection fireProtection;
        public PropertyExposures exposures;
    }

    public class PropertyBasement {
        public Boolean present;
        public String type;
    }

    public class PropertyHvac {
        public String airConditioning;
    }

    public class PropertyElectrical {
        public Boolean updated;
        public Integer updateYear;
    }

    public class PropertySecurity {
        public Boolean burglarAlarm;
        public String doorLocks;
    }

    public class PropertyFireProtection {
        public Integer distanceToHydrantFt;
        public Decimal distanceToStationMiles;
    }

    public class PropertyExposures {
        public Boolean businessOnPremises;
        public String animals;
    }

    public class PropertyValuation {
        public Decimal replacementCost;
        public Decimal purchasePrice;
        public String purchaseDate;
        public Decimal assessedMarketValue;
    }

    public class Mortgagee {
        public String name;
        public String loanNumber;
        public RI_SubmissionDTO.Address address;
    }

    public class Location {
        public String locationId;
        public RI_SubmissionDTO.Address address;
        public Boolean isPrimary;
        public String buildingOwnership;
        public Integer yearBuilt;
        public Integer squareFeet;
        public String constructionType;
        public String occupancyType;
        public Decimal buildingLimit;
        public Decimal businessPersonalPropertyLimit;
        public Integer roofYear;
        public Boolean sprinklerSystem;
        public Boolean alarmSystem;
    }

    public class LifeInsured {
        public String firstName;
        public String middleName;
        public String lastName;
        public String dateOfBirth;
        public String gender;
        public String maritalStatus;
        public String occupation;
        public Boolean tobaccoUse;
        public String healthClass;
        public Integer heightInches;
        public Integer weightLbs;
        public Decimal annualIncome;
        public Decimal existingCoverage;
    }

    public class Beneficiary {
        public String beneficiaryId;
        public String firstName;
        public String middleName;
        public String lastName;
        public String relationship;
        public Decimal percentage;
        public String type;
        public String dateOfBirth;
        // Per ADR-006 D3: ssn is accepted by the schema but rejected by the validator.
        // Never persisted; field exists only so the API surface matches the spec.
        public String ssn;
    }

    public class WorkersComp {
        public Decimal totalAnnualPayroll;
        public Decimal experienceModifier;
        public List<ClassificationCode> classificationCodes;
    }

    public class ClassificationCode {
        public String code;
        public String description;
        public Decimal payroll;
        public Decimal rate;
    }

    public class Umbrella {
        public List<UnderlyingPolicy> underlyingPolicies;
    }

    public class UnderlyingPolicy {
        public String policyNumber;
        public String lineOfBusiness;
    }

    public class GeneralLiability {
        public Decimal annualRevenue;
        public Integer squareFootage;
        public Integer numEmployees;
        public Integer yearsInBusiness;
        public Integer priorLosses;
        public String operationsDescription;
        public List<AdditionalInsured> additionalInsureds;
    }

    public class AdditionalInsured {
        public String name;
        public RI_SubmissionDTO.Address address;
    }

    public class TruckingOperations {
        public String dotNumber;
        public String mcNumber;
        public String operationType;
        public String radiusOfOperation;
        public List<String> commoditiesHauled;
        public Integer annualMileage;
        // CAP-canonical spelling per ADR-006 D4. Treated as the contract name even though
        // it looks like a typo; the API surface mirrors CAP exactly.
        public Boolean hazmtCertified;
        public Integer numPowerUnits;
        public Integer numTrailers;
    }

    public class Coverage {
        public String coverageId;
        public String type;
        public String coverageCode;
        public Decimal perPersonLimit;
        public Decimal perOccurrenceLimit;
        public Decimal aggregateLimit;
        public Decimal limit_x;
        public Decimal deductible;
        public String deductibleType;
        public Decimal faceAmount;
        public Decimal dailyLimit;
        public Decimal perDisablementLimit;
        public Integer maxDays;
        public String appliesTo;
        public Integer waitingPeriodDays;
        public Decimal percentOfA;
    }

    public class QuotedCarrier {
        public String name;
        public String code;
        public String quoteNumber;
        public Decimal premium;
        public String status;
        public String term;
        public String failureReason;
    }
}
