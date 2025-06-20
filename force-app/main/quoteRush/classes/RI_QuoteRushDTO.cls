/**
 * @description Data Transfer Object class for the Quote Rush system.
 * Contains various DTOs for handling insurance policy data including auto, homeowners,
 * client information, and underwriting criteria.
 * @date Created
 */
@SuppressWarnings(
    'PMD.VariableNamingConventions, PMD.ExcessivePublicCount, PMD.TooManyFields, PMD.FieldNamingConventions'
)
public class RI_QuoteRushDTO {
    /**
     * @description Wrapper class for lead information containing policy and account references.
     * Used to pass essential lead data between components.
     */
    public class LeadInfoWrapper {
        @AuraEnabled
        /** @description Salesforce Account ID associated with the lead */
        public Id accountId { get; set; }
        @AuraEnabled
        /** @description Salesforce Policy ID associated with the lead */
        public Id policyId { get; set; }
        @AuraEnabled
        /** @description Type of insurance policy (e.g., Auto, Homeowners) */
        public String policyType { get; set; }
        @AuraEnabled
        /** @description External lead identifier from third-party system */
        public Integer leadId { get; set; }
        @AuraEnabled
        /** @description State code associated with the lead */
        public String state { get; set; }
    }

    /**
     * @description Main lead information DTO containing all policy and client data.
     * Serves as the primary container for lead processing.
     */
    public class LeadInfoDTO {
        public AutoPolicyDTO AutoPolicy;
        public HomeownersDTO HO;
        public ClientDTO Client;
        public List<QuoteDTO> PropertyQuotes;
        public List<QuoteDTO> AutoQuotes;
        public List<QuoteDTO> FloodQuotes;
    }

    /**
     * @description Data Transfer Object for auto policy information.
     * Contains auto insurance specific fields and coverage details.
     */
    public class AutoPolicyDTO {
        public String AAAMember;
        public String BodilyInjury;
        public Boolean CombatTheft;
        public String CurrentAnnualPremium;
        public String CurrentCarrier;
        public String CurrentExpirationDate;
        public String CurrentPolicyID;
        public String CurrentPolicyTerm;
        public String CurrentlyInsured;
        public Boolean EFT;
        public String EffectiveDate;
        public String GarageState;
        public String MedicalPayments;
        public String Notes;
        public Boolean OBEL;
        public String PIPAddlCoverage;
        public String PIPCoverge;
        public String PIPDeductible;
        public String PIPMedicalCoverage;
        public String PIPMedicalDeductible;
        public String PriorLiabilityLimits;
        public String PropertyDamage;
        public String ResidenceType;
        public Boolean SpousalLiability;
        public Boolean StackedCoverage;
        public String UninsuredMotorist;
        public String UninsuredMotoristsPropertyDamage;
        public String WageLoss;
        public String YearsAtCurrentResidence;
        public String YearsContinuouslyInsured;
        public String YearsWithCurrentCarrier;
    }

    /**
     * @description Data Transfer Object for homeowners insurance policy information.
     * Contains comprehensive property details, coverage information, and risk factors.
     */
    public class HomeownersDTO {
        public String AMSInsQuoteId;
        public String AMSInsured2Id;
        public String AMSInsuredId;
        public Boolean ASIProgressiveAutoDiscount;
        public Boolean AccreditedBuilder;
        public String AccreditedBuilderName;
        public String AdditionalLawOrdinance; // Example "10%"
        public String Address;
        public String Address2;
        public String AllOtherPerilsDeductible; // Example "$1,000"
        public String AllRisksCustomerId;
        public String AllRisksRiskId;
        public String AmericanStrategicPolicyId;
        public String AnyLapses; // Example "No"
        public String BCEG; // Example "04"
        public String BasementPercentFinished; // Example "100%"
        public String BillTo;
        public String BuildingCode; // Example "A"
        public String BuildingCodeDiscount;
        public String BurglarAlarm; // Example "Local Burglar Alarm"
        public String BusinessOnPremises;
        public String Carpet; // Example "0"
        public String CentralHeatAndAir; // Example "Yes"
        public String City;
        public String Claims;
        public String ClaimsInfo;
        public String ComputerCoverage;
        public String Construction;
        public String ConstructionType;
        public String County;
        public Boolean CovAFromClient;
        public String CoverageA; // Example "250000"
        public String CoverageB; // Example "25000"
        public String CoverageBPercent; // Example "10%"
        public String CoverageC; // Example "75000"
        public String CoverageCPercent; // Example "30%"
        public String CoverageD; // Example "25000"
        public String CoverageDPercent; // Example "10%"
        public String CoverageE;
        public String CoverageF;
        public String CurrentAnnualPremium; // Example "3988"
        public String CurrentCarrier;
        public String CurrentPolicyNumber;
        public String CurrentlyInsured;
        public Boolean DogLiability;
        public Boolean Epolicy;
        public String EarthquakeDeductible;
        public String EdisonPolicyId;
        public String ElectricalType;
        public Boolean EquipmentBreakdown;
        public String Families; // Example "3"
        public String FireAlarm;
        public String FireHydrant;
        public String FireStation;
        public String Fireplaces;
        public String FlPenWSPolicyId;
        public Boolean FloodEndorsement;
        public Boolean FloodPolicy;
        public String FloodZone; //Example "A1"
        public String Floor; // Example "0"
        public String FormType;
        public String FoundationShape;
        public String FoundationType;
        public String FrameConstruction;
        public String FullBathCount; // Example "2"
        public String FullBathType;
        public String FungusMold; // Example "$0"
        public List<GarageDTO> GarageList;
        public String GatedCommunity; // Example "Yes"
        public String HalfBathCount; // Example "0"
        public String HalfBathType;
        public String Hardwood; // Example "30"
        public Boolean HaveWindMitForm;
        public Boolean HotTub;
        public String HurricaneDeductible; // Example "1%"
        public String IBHS;
        public Integer Id;
        public Boolean IdentityTheft;
        public String ImpactResistantRoof;
        public Boolean IncreaseReplacementCostOnDwelling;
        public Boolean Jacuzzi;
        public String Kitchen1Count; // Example "1"
        public String Kitchen1Type;
        public String Laminate; // Example "0"
        public Integer Lead_Id;
        public String LossAssessment; // Example "$0"
        public String LuxuryItems;
        public String Marble; // Example "0"
        public String MasonryConstruction;
        public Boolean MediationArbitration;
        public String MilesToCoast; // Example "10"
        public String MonarchPolicyId;
        public String MonthsOwnerOccupied; // Example "9 months or more"
        public String Mortgage;
        public String NamedStormDeductible;
        public String NewPurchase;
        public String Notes;
        public Boolean OpenWaterExposure;
        public String OpeningProtection;
        public Boolean OpeningProtectionA3;
        public Boolean OptionalPersonalPropertyReplacementCost;
        public String OvationPolicyId;
        public Boolean PersonalInjuryCoverage;
        public String PlumbingType;
        public String PolicyEffectiveDate; // Example "10/26/2025" -- Month/Day/Year
        public String Pool;
        public Boolean PoolDivingboardSlide;
        public Boolean PoolFence;
        public Boolean PoolScreenedEnclosure;
        public String PorchDeckPatio;
        public Boolean PorchRoofDifferent;
        public String PrimaryHeatSource;
        public String PriorLiabilityLimits;
        public String PropertyCurrentPolicyExpDate; // Example "10/26/2025" -- Month/Day/Year
        public Boolean ProtectedSubdivision;
        public String ProtectionClass; // Example "1"
        public String PurchaseDate; // Example "10/26/2025" -- Month/Day/Year
        public String PurchasePrice; // Example "250000"
        public String QualityGrade;
        public Boolean RCE;
        public String RCEStyle;
        public Boolean RefrigeratedContents;
        public String RoofCovering;
        public String RoofDeckAttachment;
        public String RoofHipPercent; // Example "70%"
        public String RoofLossSettlement;
        public String RoofMaterial;
        public Boolean RoofPortionFlat;
        public String RoofShape;
        public String RoofWallConnection;
        public String SafecoPolicyId;
        public String SageSurePolicyId;
        public String ScreenedCoverage; // Example "$5,000"
        public String ScreenedEnclosureSquareFeet; // Example "0"
        public String SecondaryWaterResistance;
        public Boolean ServiceLine;
        public Boolean SinkholeCoverage;
        public String SiteAccess;
        public String SlideQuoteNumber;
        public String SlideRequestID;
        public Boolean Smokers;
        public String Sprinklers;
        public String SquareFeet; // Example "2354"
        public String State; // Example "FL"
        public String Stories; // Example "2.5"
        public String Stoves;
        public String StructureType;
        public String Subdivision;
        public String Terrain;
        public String Terrazzo; // Example "0"
        public String Territory;
        public Boolean TheftVandalism;
        public String Tile; // Example "0"
        public String TowerHillPolicyId;
        public Boolean UnderConstruction;
        public Boolean UnderRenovation;
        public String UnitsInBuilding; // Example "0"
        public String UnitsInFirewall; // Example "2"
        public String UpdateElectricalYear; // Example "2020"
        public String UpdateHeatingYear; // Example "-1"
        public String UpdatePlumbingYear; // Example "-1"
        public String UpdateRoofType;
        public String UpdateRoofYear; // Example "2020"
        public String UsageType;
        public String VYRDWaterSensor;
        public String Vinyl; // Example "0"
        public Boolean WPI8;
        public String WallHeight;
        public Boolean WaterBackup;
        public String WaterBackupAmount;
        public Boolean WaterDamageExclusion;
        public Boolean WaterDamageFoundation;
        public String WaterHeaterLocation;
        public String WaterHeaterYear;
        public String WindHailDeductible; // Example ("$1000" / "2%")
        public String WindMitInspectionCompany;
        public String WindMitInspectorLicenseNumber;
        public String WindMitInspectorName;
        public String WindMitigationInspectionDate;
        public String WindOnlyEligible;
        public String WindSpeedDesign; // Example "100"
        public Boolean WithinCityLimits;
        public Boolean WoodBurningStove;
        public String WrightFloodDrpId;
        public String WrightFloodHiscoxPolicyCode;
        public String WrightFloodHiscoxPolicyOccur;
        public String WrightFloodHiscoxPolicyState;
        public String WrightFloodQuoteNumber;
        public String YearBuilt; // Example "1990"
        public String Zip; // Example "33166"
        public UnderwritingDTO Underwriting;
    }

    /**
     * @description Data Transfer Object for garage information.
     * Contains details about garage structures on the property.
     */
    public class GarageDTO {
        public String Type;
        public String Capacity;
        public String SquareFeet;
    }

    /**
     * @description Data Transfer Object for underwriting criteria.
     * Contains risk assessment factors and eligibility questions.
     */
    public class UnderwritingDTO {
        public Boolean AbandonedVehicle;
        public Boolean Bankruptcy;
        public String BankruptcyYears;
        public Boolean CircuitBreakerType;
        public Boolean Conviction;
        public Boolean CrippleWalls;
        public Boolean CrippleWallsBraced;
        public String DaysVacant;
        public Boolean Deadbolts;
        public String DogBreeds;
        public Boolean DogWithBiteHistory;
        public Boolean DomesticEmployee;
        public String ElectricAmps;
        public Boolean ExistingDamage;
        public String ExoticAnimalDesc;
        public Boolean ExoticAnimals;
        public String FarmAnimalDesc;
        public Boolean FarmAnimals;
        public Boolean FireExtinguisher;
        public Boolean FireViolations;
        public Boolean ForSale;
        public Boolean Foreclosure;
        public Boolean FoundationNotSecured;
        public Boolean GarageConverted;
        public Integer Id;
        public Boolean InsuranceCanceled;
        public Integer Lead_Id;
        public Boolean MoreThan5Acres;
        public Boolean NearIndustrial;
        public Boolean NotVisible;
        public Boolean OilStorage;
        public Boolean OnCliff;
        public Boolean OverEarthquake;
        public Boolean OverWater;
        public Boolean PropertyConverted;
        public Integer PropertyId;
        public String RentalTerm;
        public Boolean Rented;
        public Boolean RoommatesBoarders;
        public Boolean SinkholeActivity;
        public Boolean SkateboardRamp;
        public Boolean Trampoline;
        public Boolean Unoccupied8Weeks;
        public Boolean ViciousDog;
        public Boolean WaterHeaterNotSecured;
    }

    /**
     * @description Request wrapper DTO for API calls.
     * Contains client information for processing requests.
     */
    public class RequestDTO {
        public ClientDTO Client;
    }

    /**
     * @description Data Transfer Object for client information.
     * Contains personal details, contact information, and demographics.
     */
    public class ClientDTO {
        public String Address;
        public String Assigned;
        public String AssumedCreditScore;
        public String City;
        public String Country;
        public String County;
        public String CreditPermission;
        public String DateOfBirth;
        public String EducationLevel;
        public String EmailAddress;
        public String EntityType;
        public String Gender;
        public String Industry;
        public String LeadSource;
        public String LeadStatus;
        public String MaritalStatus;
        public String MilitaryDiscount;
        public String NameFirst;
        public String NameLast;
        public String NameMiddle;
        public String Notes;
        public String Occupation;
        public String OverviewNotes;
        public String PhoneCell;
        public String PhoneNumber;
        public String PhoneNumberAlt;
        public String Province;
        public String State;
        public String Zip;
    }

    /**
     * @description Data Transfer Object for home/auto/flood quote information.
     */
    public class QuoteDTO {
        public Decimal Premium;
        public String SiteName;
    }

    /**
     * @description Builder class for constructing API requests.
     * Provides a fluent interface for setting request parameters.
     */
    public class ApiRequest {
        public String endpoint;
        public String method;
        public Map<String, String> headers = new Map<String, String>();
        public String body;

        /**
         * @description Sets the API endpoint URL
         * @param endpoint The endpoint URL to call
         * @return Current ApiRequest instance for method chaining
         */
        public ApiRequest setEndpoint(String endpoint) {
            this.endpoint = endpoint;
            return this;
        }

        /**
         * @description Sets the HTTP method for the request
         * @param method The HTTP method (GET, POST, PUT, DELETE)
         * @return Current ApiRequest instance for method chaining
         */
        public ApiRequest setMethod(String method) {
            this.method = method;
            return this;
        }

        /**
         * @description Sets the HTTP headers for the request
         * @param headers Map of header name-value pairs
         * @return Current ApiRequest instance for method chaining
         */
        public ApiRequest setHeaders(Map<String, String> headers) {
            this.headers = (headers == null) ? new Map<String, String>() : headers;
            return this;
        }

        /**
         * @description Sets the request body content
         * @param body The request body as a string
         * @return Current ApiRequest instance for method chaining
         */
        public ApiRequest setBody(String body) {
            this.body = body;
            return this;
        }
    }
}
