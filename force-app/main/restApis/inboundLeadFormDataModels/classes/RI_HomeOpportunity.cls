// This is the wrapper object for Home Opportunity on the Incoming Inbound Lead Request
// from Insured API
@SuppressWarnings('PMD.ExcessivePublicCount')
@isTest
public with sharing class RI_HomeOpportunity {
    public String purchaseYear;
    public Double purchaseAmount;
    public Boolean trampolineOnPremisesIndicator,
        solidFuelHeaterIndicator,
        swimmingPoolIndicator;
    public HomeAddress address;
    public Occupancy occupancy;
    public Construction construction;
    public InspectionValuation inspectionValuation;
    public BuildingProtection buildingProtection;
    public BuildingImprovement buildingImprovement;
    public SwimmingPool swimmingPool;
    public HotTub hotTub;
    public AnimalExposure animalExposure;

    public class HomeAddress {
        public String line1,
            line2,
            city,
            county,
            stateCode,
            zipCode,
            countryCode;
    }

    public class AnimalExposure {
        public String animalType,
            breed;
        public Boolean animalExposureIndicator;
        public Boolean biteHistoryIndicator;
    }
    public class BuildingProtection {
        public Boolean burglarProtectionDeviceIndicator,
            fireProtectionDeviceIndicator,
            sprinklerProtectionDeviceIndicator,
            fireExtinguishersIndicator,
            smokeDetectionDeviceIndicator,
            doorLockIndicator;
        public String fireProtectionClassCode;
        public Integer numberOfFireDivisions,
            numberOfFireExtinguishers;
    }

    public class Occupancy {
        public String dwellUse;
        public Integer numberOfRooms;
    }
    public class InspectionValuation {
        public String garageType,
            numberOfGarages;
    }

    public class Construction {
        public String yearBuilt;
        public Double buildingArea;
        public String numberOfStories;
        public Integer numberOfFullBaths,
            numberOfHalfBaths;
        public String primaryHeatSource,
            constructionType,
            constructionStyle,
            foundationType,
            roofShapeType,
            roofMaterialType;
    }

    public class SwimmingPool {
        public Boolean approvedFenceIndicator,
            divingBoardIndicator;
    }
    public class BuildingImprovement {
        public Boolean roofingSystemUpdateIndicator,
            heatingSystemUpdateIndicator,
            electricalSystemUpdateIndicator,
            plumbingSystemUpdateIndicator;
        public String roofingUpdatedType,
            heatingUpdatedType,
            electricalUpdatedType,
            plumbingUpdatedType,
            roofingUpdatedYear,
            plumbingUpdatedYear,
            heatingUpdatedYear,
            electricalUpdatedYear;
    }

    public class HotTub {
        public String hotTubType;
    }
}





