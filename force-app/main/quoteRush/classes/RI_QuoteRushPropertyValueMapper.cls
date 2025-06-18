/**
 * @description Utility class for mapping Quote Rush property values between different formats and systems.
 * This class provides static methods and constants to transform property-related data values
 * from user-friendly formats to system-specific codes and vice versa.
 *
 * The class handles various property attributes including:
 * - Security features (burglar alarms, sprinklers)
 * - Construction details (materials, styles, foundations)
 * - Property characteristics (stories, usage, pools)
 * - Updates and improvements (electrical, heating, plumbing, roofing)
 *
 */
public class RI_QuoteRushPropertyValueMapper {
    /**
     * @description Maps burglar alarm types to boolean values indicating presence of security features
     */
    private static final Map<String, Boolean> BURGLAR_ALARM = new Map<String, Boolean>{
        'None' => false,
        'Rep to Central Station' => true,
        'Local Burglar Alarm' => true
    };

    /**
     * @description Maps business presence on premises to boolean values
     */
    private static final Map<String, Boolean> BUSINESS_ON_PREMISES = new Map<String, Boolean>{
        'No' => false,
        'Business' => true,
        'Daycare' => true
    };

    /**
     * @description Maps construction style descriptions to standardized construction style codes
     */
    private static final Map<String, String> CONSTRUCTION_STYLE = new Map<String, String>{
        'Apartment' => 'APARTMENT',
        'Condo' => 'CONDO',
        'Duplex' => 'TOWNHOUSEEND',
        'Quadplex' => 'TOWNHOUSECENTER',
        'Rowhouse(Center Unit)' => 'ROWHOUSECENTER',
        'Rowhouse(End Unit)' => 'ROWHOUSEEND',
        'Single Family' => 'MEDITERRANEAN',
        'Townhouse (Center Unit)' => 'TOWNHOUSECENTER',
        'Townhouse (End Unit)' => 'TOWNHOUSEEND',
        'Triplex' => 'TRILEVEL'
    };

    /**
     * @description Maps dwelling usage types to standardized occupancy codes
     */
    private static final Map<String, String> DWELLING_USAGE = new Map<String, String>{
        'Primary' => 'OWNERPRIMARY',
        'Secondary' => 'OWNERSECONDARY',
        'Seasonal' => 'OWNERSECONDARY',
        'Vacant' => 'VACANT'
    };

    /**
     * @description Maps electrical system types to update classification codes
     */
    private static final Map<String, String> ELECTRICAL_UPDATE_TYPE = new Map<String, String>{
        'Circuit Breakers' => 'FULL',
        'Fuses' => 'PARTIAL',
        'Knob and Tube' => 'FULL'
    };

    /**
     * @description Maps exterior wall material descriptions to standardized material type codes.
     * Includes both frame and masonry construction options.
     */
    private static final Map<String, String> EXTERIOR_WALL_MATERIAL_TYPE = new Map<String, String>{
        // Frame Options
        'Aluminum Siding' => 'SIDING_ALUMINUM',
        'Asbestos' => 'SIDING_HARDBOARD',
        'Brick Veneer' => 'BRICKVENEER',
        'Frame - Stucco' => 'STUCCO_ON_FRAME',
        'Frame' => 'STUCCO_ON_FRAME',
        'Hardiplank Siding' => 'CEMENTFIBER_SHINGLES',
        'Logs' => 'STONE_VENEER',
        'Masonry Veneer' => 'BRICKVENEER',
        'Stone Veneer' => 'STONE_VENEER',
        'Vinyl Siding' => 'SIDING_VINYL',
        'Wood Siding' => 'SIDING_WOOD',
        // Masonry Options
        'Concrete Block - Stucco' => 'STUCCO_ON_BLOCK',
        'Concrete Block' => 'STONE_ON_BLOCK',
        'Solid Brick' => 'SOLIDBRICK',
        'Solid Stone' => 'SOLIDSTONE',
        'Superior' => 'POURED_CONCRETE'
    };

    /**
     * @description Maps foundation types to standardized foundation codes
     */
    private static final Map<String, String> FOUNDATION_TYPE = new Map<String, String>{
        'Slab' => 'SLAB',
        'Open Foundation' => 'OPEN',
        'Crawl Space (25%)' => 'CRAWLSPACE',
        'Crawl Space (50%)' => 'CRAWLSPACE',
        'Crawl Space (100%)' => 'CRAWLSPACE',
        'Piers (elevated)' => 'PIERS',
        'Basement' => 'BASEMENT'
    };

    /**
     * @description Maps gated community security levels to standardized security codes
     */
    private static final Map<String, String> GATED_COMMUNITY = new Map<String, String>{
        'No' => 'NONGATED',
        'Single Entry' => 'SINGLEENTRYGATED',
        '24 hr Security' => '24HRSECURITYPATROL',
        '24 hr Manned Gate' => '24HMANNEDGATES',
        'Passkey Gate' => 'PASSKEYGATES'
    };

    /**
     * @description Maps heating system types to update classification codes
     */
    private static final Map<String, String> HEATING_UPDATE_TYPE = new Map<String, String>{
        'None' => 'NONE',
        'Gas' => 'FULL',
        'Electric' => 'FULL',
        'Propane' => 'FULL',
        'Oil tank located inside' => 'PARTIAL',
        'Oil tank located outside above ground' => 'PARTIAL',
        'Oil tank located outside underground' => 'PARTIAL'
    };

    /**
     * @description Maps number of stories descriptions to standardized story codes
     */
    private static final Map<String, String> NUMBER_OF_STORIES = new Map<String, String>{
        '1' => 'ONESTORY',
        '1.5' => 'ONEANDHALFSTORY',
        '2' => 'TWOSTORY',
        '2.5' => 'TWOANDHALFSTORY',
        '3' => 'THREESTORY',
        '4' => 'FOURORMORESTORY',
        'Bi-Level' => 'BILEVEL',
        'Tri-Level' => 'TRILEVEL'
    };

    /**
     * @description Maps plumbing material types to update classification codes
     */
    private static final Map<String, String> PLUMBING_UPDATE_TYPE = new Map<String, String>{
        'Copper' => 'FULL',
        'PVC' => 'PARTIAL'
    };

    /**
     * @description Maps primary heat source types to standardized heating codes
     */
    private static final Map<String, String> PRIMARY_HEAT_SOURCE = new Map<String, String>{
        'None' => 'NONE',
        'Gas' => 'GAS',
        'Electric' => 'CENTRALELECTRIC',
        'Propane' => 'LIQUIDPROPANEGAS',
        'Oil tank located inside' => 'OIL',
        'Oil tank located outside above ground' => 'OIL',
        'Oil tank located outside underground' => 'OIL'
    };

    /**
     * @description Maps protection class types to standardized protection class codes
     */
    private static final Map<String, String> PROTECTION_CLASS = new Map<String, String>{
        '1' => 'ONE',
        '2' => 'TWO',
        '3' => 'THREE',
        '4' => 'FOUR',
        '5' => 'FIVE',
        '6' => 'SIX',
        '7' => 'SEVEN',
        '8' => 'EIGHT',
        '9' => 'NINE',
        '98' => 'TEN',
        '99' => 'TEN'
    };

    /**
     * @description Maps roof material types to standardized roofing codes
     */
    private static final Map<String, String> ROOF_MATERIAL = new Map<String, String>{
        'Tar Shingle' => 'TAR',
        'Superior Construction w/Poured Concrete' => 'REINFORCEDCONCRETE',
        'Wood Shingle' => 'WOODSHINGLE',
        'Composite Shingle' => 'COMPOSITESHINGLE',
        'Architectural Shingles' => 'ARCHITECTURAL_SHINGLES',
        'Barrel Tile' => 'SPANISHTILE',
        'Flat Tile' => 'TILE',
        'Tile' => 'TILE',
        'Tile-Concrete' => 'CONCRETETILE',
        'Metal' => 'METALINSERT',
        'Tar and Gravel' => 'TARANDGRAVEL',
        'Poured Concrete' => 'REINFORCEDCONCRETE',
        'Rubber' => 'RUBBER',
        'Rolled Roofing' => 'ROLLROOFING',
        'Other' => 'OTHER'
    };

    /**
     * @description Maps roof shape types to standardized roof shape codes
     */
    private static final Map<String, String> ROOFSHAPE = new Map<String, String>{
        'Flat' => 'FLAT',
        'Gable' => 'GABLE',
        'Hip' => 'HIP',
        'N/A' => 'OTHER'
    };

    /**
     * @description Maps roof update extent to standardized update classification codes
     */
    private static final Map<String, String> ROOF_UPDATE_TYPE = new Map<String, String>{
        'Partial' => 'PARTIAL',
        'Full' => 'FULL'
    };

    /**
     * @description Maps sprinkler system coverage to boolean values indicating presence of fire protection
     */
    private static final Map<String, Boolean> SPRINKLER = new Map<String, Boolean>{
        'None' => false,
        'Partial' => true,
        'Full' => true
    };

    /**
     * @description Maps swimming pool types and sizes to standardized pool codes
     */
    private static final Map<String, String> SWIMMING_POOL = new Map<String, String>{
        'Inground - 300 - 600 sq. ft.' => 'IN_GROUND',
        'Inground - large > 600 sq. ft.' => 'IN_GROUND',
        'Inground - 300 - 600 sq. ft. - Detached' => 'IN_GROUND',
        'Inground - large > 600 sq. ft. - Detached' => 'IN_GROUND',
        'Above Ground - Detached' => 'ABOVE_GROUND'
    };

    /**
     * @description Maps number of stories value to standardized story codes.
     * Handles both mapped values and numeric values greater than 4.
     *
     * @param value The number of stories as a string (e.g., '1', '2.5', 'Bi-Level')
     * @return String The standardized story code, or null if value is blank or invalid
     */
    public static String getStories(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        String mapped = NUMBER_OF_STORIES.get(value);
        if (mapped != null) {
            return mapped;
        }
        try {
            if (Decimal.valueOf(value) > 4) {
                return 'FOURORMORESTORY';
            }
        } catch (Exception ignore) {
            return null;
        }
        return null;
    }

    /**
     * @description Converts a string value to an Integer, handling special cases and invalid formats.
     *
     * @param value The string value to convert
     * @return Integer The converted integer value, or null if value is blank, '-1', or invalid
     */
    public static Integer getIntegerValue(String value) {
        if (String.isNotBlank(value)) {
            try {
                if (value == '-1') {
                    return null;
                }
                return Integer.valueOf(value);
            } catch (Exception e) {
                Logger.info('Invalid integer format...');
            }
        }
        return null;
    }

    /**
     * @description Converts a string value to a Decimal, handling special cases and invalid formats.
     *
     * @param value The string value to convert
     * @return Decimal The converted decimal value, or null if value is blank, '-1', or invalid
     */
    public static Decimal getDecimalValue(String value) {
        if (String.isNotBlank(value)) {
            try {
                if (value == '-1') {
                    return null;
                }
                return Decimal.valueOf(value);
            } catch (Exception e) {
                Logger.info('Invalid decimal format...');
            }
        }
        return null;
    }

    /**
     * @description Determines if a property has a basement based on foundation type.
     *
     * @param value The foundation type value
     * @return Boolean True if foundation type is 'Basement', false otherwise
     */
    public static Boolean hasBasement(String value) {
        // If foundation type is Basement
        if (value == 'Basement') {
            return true;
        }
        return false;
    }

    /**
     * @description Determines if a property has updates based on the update indicator value.
     *
     * @param value The update indicator value ('-1' indicates no updates)
     * @return Boolean False if value is '-1', true otherwise
     */
    public static Boolean hasPropertyUpdate(String value) {
        if (value == '-1') {
            return false;
        }
        return true;
    }

    /**
     * @description Determines if a property has a swimming pool based on pool type.
     *
     * @param value The swimming pool type value
     * @return Boolean True if pool type is not blank and not 'None', false otherwise
     */
    public static Boolean hasSwimmingPool(String value) {
        // If swimming pool type is not None
        if (String.isNotBlank(value) && value != 'None') {
            return true;
        }
        return false;
    }

    /**
     * @description Gets the complete swimming pool code including base type and slide/diving board suffix.
     *
     * @param poolType The type of swimming pool
     * @param divingBoardSlide Boolean indicating presence of diving board or slide
     * @return String The complete swimming pool code, or null if no pool
     */
    public static String getSwimmingPool(String poolType, Boolean divingBoardSlide) {
        String basePoolType = getBasePoolType(poolType);
        if (basePoolType == null) {
            return null;
        }
        return basePoolType + getPoolSuffix(divingBoardSlide);
    }

    /**
     * @description Gets the base swimming pool type code from the pool type description.
     *
     * @param poolType The swimming pool type description
     * @return String The base pool type code, or null if blank or 'None'
     */
    private static String getBasePoolType(String poolType) {
        if (String.isBlank(poolType) || poolType == 'None') {
            return null;
        }
        return SWIMMING_POOL.get(poolType);
    }

    /**
     * @description Gets the appropriate suffix for swimming pool codes based on diving board/slide presence.
     *
     * @param divingBoardSlide Boolean indicating presence of diving board or slide
     * @return String '_WITH_SLIDE' if true, '_WITHOUT_SLIDE' if false
     */
    private static String getPoolSuffix(Boolean divingBoardSlide) {
        return (divingBoardSlide == true) ? '_WITH_SLIDE' : '_WITHOUT_SLIDE';
    }

    /**
     * @description Determines the exterior wall material based on construction type and related data.
     * Handles mixed masonry-frame construction by prioritizing masonry over frame.
     *
     * @param data The HomeownersDTO containing construction information
     * @return String The standardized exterior wall material code
     */
    public static String getExteriorWallMaterial(RI_QuoteRushDTO.HomeownersDTO data) {
        String constructionSelector;
        switch on data.ConstructionType {
            when 'Mixed Masonry-Frame' {
                /*
                 * Incase of Mixed Masonry-Frame, the choices we can have in data.Construction:
                 * 		Masonry 50% - Frame 50%
                 * 		Masonry 67% - Frame 33%
                 * 		Masonry 75% - Frame 25%
                 * Giving priority to Masonry over Frame.
                 */
                constructionSelector = data.MasonryConstruction;
            }
            when else {
                /*
                 * In case of Frame or Masonry, value will be in data.Construction
                 * All needed mappings are in CONSTRUCTION_TYPE
                 */
                constructionSelector = data.Construction;
            }
        }
        return EXTERIOR_WALL_MATERIAL_TYPE.get(constructionSelector);
    }

    /**
     * @description Generic method to get mapped property values based on mapping type.
     * Supports multiple property types including construction, dwelling usage, updates, and features.
     *
     * @param value The input value to be mapped
     * @param mappingType The type of mapping to apply (e.g., 'constructionStyle', 'dwellingUsage')
     * @return String The mapped value, or null if value is blank or mapping type is invalid
     */
    public static String getPropertyValue(String value, String mappingType) {
        if (String.isBlank(value)) {
            return null;
        }
        Map<String, String> mapSelector;
        switch on mappingType {
            when 'constructionStyle' {
                mapSelector = CONSTRUCTION_STYLE;
            }
            when 'dwellingUsage' {
                mapSelector = DWELLING_USAGE;
            }
            when 'electricalUpdateType' {
                mapSelector = ELECTRICAL_UPDATE_TYPE;
            }
            when 'foundationType' {
                mapSelector = FOUNDATION_TYPE;
            }
            when 'gatedCommunityCode' {
                mapSelector = GATED_COMMUNITY;
            }
            when 'heatingUpdateType' {
                mapSelector = HEATING_UPDATE_TYPE;
            }
            when 'plumbingUpdateType' {
                mapSelector = PLUMBING_UPDATE_TYPE;
            }
            when 'primaryHeatSource' {
                mapSelector = PRIMARY_HEAT_SOURCE;
            }
            when 'protectionClass' {
                mapSelector = PROTECTION_CLASS;
            }
            when 'roofMaterial' {
                mapSelector = ROOF_MATERIAL;
            }
            when 'roofShape' {
                mapSelector = ROOFSHAPE;
            }
            when 'roofUpdateType' {
                mapSelector = ROOF_UPDATE_TYPE;
            }
        }
        return mapSelector.get(value);
    }

    /**
     * @description Generic method to check boolean property information based on mapping type.
     * Used for properties that have boolean (true/false) outcomes.
     *
     * @param value The input value to be checked
     * @param mappingType The type of boolean mapping to apply (e.g., 'businessOnPremises', 'burglarAlarm')
     * @return Boolean The mapped boolean value, or null if value is blank or mapping type is invalid
     */
    public static Boolean checkPropertyInfo(String value, String mappingType) {
        if (String.isBlank(value)) {
            return null;
        }
        Map<String, Boolean> mapSelector;
        switch on mappingType {
            when 'businessOnPremises' {
                mapSelector = BUSINESS_ON_PREMISES;
            }
            when 'burglarAlarm' {
                mapSelector = BURGLAR_ALARM;
            }
            when 'sprinklerProtectionDevice' {
                mapSelector = SPRINKLER;
            }
        }
        return mapSelector.get(value);
    }
}
