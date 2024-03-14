@SuppressWarnings('PMD.ExcessivePublicCount, PMD.VariableNamingConventions, PMD.TooManyFields')
public with sharing class RI_QuoteDwell {
    public Location location;
    public String gatedCommunityCode;
    public BuildingProtection buildingProtection;
    public Construction construction;
    public Occupancy occupancy;
    public List<InspectionValuation> inspectionValuations;
    public Long purchaseDate;
    public Double purchaseAmount;
    public BuildingImprovements buildingImprovements;
    public Map<String, RI_QuoteAnswer> questionAnswers; //Key here is Question Code
    public List<HeatingUnit> heatingUnits;
    public SwimmingPool swimmingPool;
    public List<ResidenceEmployee> residenceEmployees;
    public Boolean businessOnPremisesIndicator;
    public List<AnimalExposure> animalExposures;
    public Coverages coverages;
    public FloodInfo floodInfo;
    public String dwellingType;

    public class Location {
        public RI_QuoteAddress address;
        public String earthquakeZoneCode;
        public String unitNumber;
    }

    public class BuildingProtection {
        public Boolean electricCircuitBreakerIndicator;
        public Integer distanceToFireStation,
            distanceToHydrant;
        public String fireProtectionClassCode;
        public Map<String, RI_QuoteAnswer> questionAnswers; //Key here is Question Code
        public Integer numberOfUnitsInFireDivisions,
            distanceToTidalWater;
        public String burglarProtectionDevice,
            fireProtectionDevice,
            sprinklerProtectionDevice,
            smokeDetectionDevice;
    }

    public class Construction {
        public Integer yearBuilt,
            buildingArea;
        public String constructionType,
            foundationType;
        public Integer numberOfFullBaths,
            numberOfHalfBaths;
        public List<RoofingMaterial> roofingMaterials;
        public Map<String, RI_QuoteAnswer> questionAnswers; //Key here is Question Code
        public Integer numberOfStepsToFrontDoor;
    }

    public class RoofingMaterial {
        public String roofMaterialCode,
            roofGeometryCode;
    }

    public class Occupancy {
        public String occupancyOccupiedByCode,
            occupancyTypeCode;
        public Integer numberOfResidentsInHousehold;
    }

    public class InspectionValuation {
        public String numberOfStories;
        public List<ExterialWallMaterialInfo> exterialWallMaterialInfo;
        public String heatSourcePrimaryCode;
        public Double estimatedReplacementCost;
    }

    public class ExterialWallMaterialInfo {
        public String exteriorWallMaterialCode;
    }

    public class BuildingImprovements {
        public String roofingImprovementCode,
            heatingImprovementCode;
        public Integer heatingImprovementYear;
        public String wiringImprovementCode;
        public Integer wiringImprovementYear;
        public String plumbingImprovementCode;
        public Integer plumbingImprovementYear;
    }

    public class HeatingUnit {
        public String heatSourceOtherCode;
        public Map<String, RI_QuoteAnswer> questionAnswers; //Key here is Question Code
        public Integer numberOfWoodBurningStove;
    }

    public class SwimmingPool {
        public Boolean approvedFenceIndicator;
        public String swimmingPoolTypeCode;
    }

    public class ResidenceEmployee {
        public Integer numberOfEmployees;
    }

    public class AnimalExposure {
        public Integer numberOfAnimals;
        public String breed;
        public Boolean biteHistoryIndicator;
    }

    public class FloodInfo {
        public String floodZoneCode;
        public Integer lowFloorElevation;
    }

    public class Coverages {
        public Double DWELL;
        public String PL,
            ERQKIndicator,
            ERQK,
            CCCN;
        public Boolean BAAIndicator;
        public Double FINEA;
        public Boolean FINEAIndicator,
            RCDIndicator,
            BOLAWIndicator,
            CDTCD;
        public String CDTCDAmount;
        public Boolean RCCIndicator,
            SEWERIndicator,
            MOLDIIndicator,
            SPPPIndicator;
        public Double SPPP;
        public Boolean SINKIndicator;
        public Double FR;
        public Boolean FRIndicator,
            LACIndicator,
            ILIndicator;
        public Double BAAAmount;
        public String RCD,
            LAC,
            BOLAW;
        public Boolean UNJWFIndicator;
        public Double RCC,
            SEWER,
            SV;
        public Boolean SVIndicator;
        public Double MI,
            JL;
        public Boolean JLIndicator,
            MIIndicator;
        public Double GU;
        public Boolean GUIndicator,
            ExcludeMasonryVeneerIndicator;
        public Integer percentVeneer;
        public Double PDAmount;
        public String PIHOM,
            FRAUD,
            OS;
        public Double MEDPM,
            AllPeril,
            THEFT,
            WindHail;
    }
}