/**
 * @description Utility class for mapping property data from DTO objects to Salesforce Property__c records.
 *              This mapper handles the transformation of incoming property data from external systems
 *              to the appropriate Salesforce field structure.
 * @author Salesforce Development Team
 * @date Created
 */
public class RI_SFObjectDtoPropertyFieldMapper {
    /**
     * @description Static mapping configuration that defines the relationship between
     *              DTO property names and corresponding Salesforce custom field API names.
     *              This centralized mapping allows for easy maintenance and updates.
     */
    private static final Map<String, String> FIELD_MAP = new Map<String, String>{
        'basement' => 'Basement__c',
        'burglarAlarm' => 'Burglar_Protection_Device__c',
        'buildingQualityCode' => 'Building_Quality__c',
        'businessOnPremises' => 'Business_On_Premises__c',
        'constructionStyle' => 'Construction_Style__c',
        'distanceToFireStation' => 'Distance_To_Fire_Station__c',
        'distanceToFireHydrant' => 'Distance_To_Fire_Hydrant__c',
        'dwellingUsage' => 'Dwell_Use__c',
        'electricalUpdate' => 'Electrical_System_Updated__c',
        'electricalUpdateType' => 'Electrical_Update__c',
        'electricalUpdateYear' => 'Electrical_Update_Year__c',
        'exteriorWallMaterial' => 'Exterior_Wall_Material_Type__c',
        'fireExtinguisher' => 'Fire_Extinguishers__c',
        'fireProtectionClass' => 'Fire_Protection_Class_Code__c',
        'floodZone' => 'Flood_Zone__c',
        'foundationType' => 'Foundation_Type__c',
        'fullBathCount' => 'Number_of_Full_Baths__c',
        'gatedCommunityCode' => 'Gated_Community_Code__c',
        'halfBathCount' => 'Number_of_Half_Baths__c',
        'heatingUpdate' => 'Heating_System_Updated__c',
        'heatingUpdateType' => 'Heating_Update__c',
        'heatingUpdateYear' => 'Heating_Update_Year__c',
        'plumbingUpdate' => 'Plumbing_System_Updated__c',
        'plumbingUpdateType' => 'Plumbing_Update__c',
        'plumbingUpdateYear' => 'Plumbing_Update_Year__c',
        'primaryHeatSource' => 'Primary_Heat_Source__c',
        'propertyCity' => 'Property_City__c',
        'propertyCounty' => 'Property_County__c',
        'propertyStreet' => 'Property_Street__c',
        'propertyStateCode' => 'Property_State__c',
        'propertyPostalCode' => 'Property_Postal_Code__c',
        'protectionClass' => 'Protection_Class_Code__c',
        'purchasePrice' => 'Purchase_Amount__c',
        'purchaseDate' => 'Purchase_Date__c',
        'roofMaterial' => 'Roof_Material_Type__c',
        'roofShape' => 'Roof_Shape_Type__c',
        'roofUpdate' => 'Roofing_Updated__c',
        'roofUpdateType' => 'Roofing_Update__c',
        'roofUpdateYear' => 'Roofing_Update_Year__c',
        'secondaryHeatSourceCode' => 'Secondary_Heat_Source_Code__c',
        'sprinklerProtectionDevice' => 'Sprinkler_Protection_Device__c',
        'squareFeet' => 'Square_Footage__c',
        'stories' => 'Number_of_Stories__c',
        'swimmingPool' => 'Swimming_Pool__c',
        'swimmingPoolDivingBoard' => 'Swimming_Pool_Diving_Board__c',
        'swimmingPoolFence' => 'Swimming_Pool_Approved_Fence__c',
        'swimmingPoolType' => 'Swimming_Pool_Type__c',
        'trampolineOnPremises' => 'Trampoline_on_Premises__c',
        'underConstruction' => 'Under_Construction__c',
        'withinCityLimits' => 'Within_City_Limits__c',
        'woodBurningStove' => 'Wood_Burning_Stove__c',
        'yearBuilt' => 'Year_Built__c'
    };

    /**
     * @description Maps property data from a PropertyDTO object to a Salesforce Property__c record.
     *              Only populates fields that have non-null, non-empty values in the source DTO.
     * @param data The PropertyDTO object containing the property information to be mapped
     * @return Property__c A new Property__c record with mapped field values
     * @throws None - Method handles null/empty values gracefully
     * @example
     * RI_SFObjectDTO.PropertyDTO propertyData = new RI_SFObjectDTO.PropertyDTO();
     * propertyData.propertyCity = 'San Francisco';
     * propertyData.propertyStateCode = 'CA';
     * Property__c mappedProperty = RI_SFObjectDtoPropertyFieldMapper.doMap(propertyData);
     */
    public static Property__c doMap(RI_SFObjectDTO.PropertyDTO data) {
        Property__c record = new Property__c();

        // Loop through all configured field mappings
        for (String fieldKey : FIELD_MAP.keySet()) {
            String salesforceFieldName = FIELD_MAP.get(fieldKey);
            Object fieldValue = getFieldValue(data, fieldKey);

            // Only map fields that contain actual data to avoid overwriting with null/empty values
            if (fieldValue != null && String.valueOf(fieldValue) != '') {
                record.put(salesforceFieldName, fieldValue);
            }
        }

        return record;
    }

    private static Object getFieldValue(RI_SFObjectDTO.PropertyDTO data, String fieldKey) {
        Object value = getPropertyInformation(data, fieldKey);
        if (value != null) {
            return value;
        }

        value = getDwellingInfoFields(data, fieldKey);
        if (value != null) {
            return value;
        }

        value = getAdditionalInfoFields(data, fieldKey);
        if (value != null) {
            return value;
        }

        return getSystemUpdateFields(data, fieldKey);
    }

    /**
     * @description Handles property information fields
     * @param data The PropertyDTO object containing property information data
     * @param fieldKey The field name to retrieve from the DTO
     * @return Object The field value if found in this group, null otherwise
     */
    private static Object getPropertyInformation(RI_SFObjectDTO.PropertyDTO data, String fieldKey) {
        switch on fieldKey {
            when 'dwellingUsage' {
                return data.dwellingUsage;
            }
            when 'distanceToFireStation' {
                return data.distanceToFireStation;
            }
            when 'distanceToFireHydrant' {
                return data.distanceToFireHydrant;
            }
            when 'gatedCommunityCode' {
                return data.gatedCommunityCode;
            }
            when 'propertyCity' {
                return data.propertyCity;
            }
            when 'propertyCounty' {
                return data.propertyCounty;
            }
            when 'propertyStreet' {
                return data.propertyStreet;
            }
            when 'propertyStateCode' {
                return data.propertyStateCode;
            }
            when 'propertyPostalCode' {
                return data.propertyPostalCode;
            }
            when 'purchaseDate' {
                return data.purchaseDate;
            }
            when 'purchasePrice' {
                return data.purchasePrice;
            }
            when 'squareFeet' {
                return data.squareFeet;
            }
            when 'stories' {
                return data.stories;
            }
            when 'underConstruction' {
                return data.underConstruction;
            }
            when 'withinCityLimits' {
                return data.withinCityLimits;
            }
            when 'yearBuilt' {
                return data.yearBuilt;
            }
            when else {
                return null;
            }
        }
    }

    /**
     * @description Handles property details fields
     * @param data The PropertyDTO object containing property details data
     * @param fieldKey The field name to retrieve from the DTO
     * @return Object The field value if found in this group, null otherwise
     */
    private static Object getDwellingInfoFields(RI_SFObjectDTO.PropertyDTO data, String fieldKey) {
        switch on fieldKey {
            when 'basement' {
                return data.basement;
            }
            when 'constructionStyle' {
                return data.constructionStyle;
            }
            when 'exteriorWallMaterial' {
                return data.exteriorWallMaterial;
            }
            when 'foundationType' {
                return data.foundationType;
            }
            when 'fullBathCount' {
                return data.fullBathCount;
            }
            when 'halfBathCount' {
                return data.halfBathCount;
            }
            when 'primaryHeatSource' {
                return data.primaryHeatSource;
            }
            when 'secondaryHeatSourceCode' {
                return data.secondaryHeatSourceCode;
            }
            when 'roofMaterial' {
                return data.roofMaterial;
            }
            when 'roofShape' {
                return data.roofShape;
            }
            when else {
                return null;
            }
        }
    }

    /**
     * @description Handles additional information fields
     * @param data The PropertyDTO object containing additional information data
     * @param fieldKey The field name to retrieve from the DTO
     * @return Object The field value if found in this group, null otherwise
     */
    private static Object getAdditionalInfoFields(RI_SFObjectDTO.PropertyDTO data, String fieldKey) {
        switch on fieldKey {
            when 'burglarAlarm' {
                return data.burglarAlarm;
            }
            when 'buildingQualityCode' {
                return data.buildingQualityCode;
            }
            when 'businessOnPremises' {
                return data.businessOnPremises;
            }
            when 'fireExtinguisher' {
                return data.fireExtinguisher;
            }
            when 'fireProtectionClass' {
                return data.fireProtectionClass;
            }
            when 'floodZone' {
                return data.floodZone;
            }
            when 'protectionClass' {
                return data.protectionClass;
            }
            when 'sprinklerProtectionDevice' {
                return data.sprinklerProtectionDevice;
            }
            when 'swimmingPool' {
                return data.swimmingPool;
            }
            when 'swimmingPoolDivingBoard' {
                return data.swimmingPoolDivingBoard;
            }
            when 'swimmingPoolFence' {
                return data.swimmingPoolFence;
            }
            when 'swimmingPoolType' {
                return data.swimmingPoolType;
            }
            when 'trampolineOnPremises' {
                return data.trampolineOnPremises;
            }
            when 'woodBurningStove' {
                return data.woodBurningStove;
            }
            when else {
                return null;
            }
        }
    }

    /**
     * @description Handles system update fields (electrical, heating, plumbing, roof)
     * @param data The PropertyDTO object containing property data
     * @param fieldKey The field name to retrieve from the DTO
     * @return Object The field value if found in this group, null otherwise
     */
    private static Object getSystemUpdateFields(RI_SFObjectDTO.PropertyDTO data, String fieldKey) {
        switch on fieldKey {
            when 'electricalUpdate' {
                return data.electricalUpdate;
            }
            when 'electricalUpdateType' {
                return data.electricalUpdateType;
            }
            when 'electricalUpdateYear' {
                return data.electricalUpdateYear;
            }
            when 'heatingUpdate' {
                return data.heatingUpdate;
            }
            when 'heatingUpdateType' {
                return data.heatingUpdateType;
            }
            when 'heatingUpdateYear' {
                return data.heatingUpdateYear;
            }
            when 'plumbingUpdate' {
                return data.plumbingUpdate;
            }
            when 'plumbingUpdateType' {
                return data.plumbingUpdateType;
            }
            when 'plumbingUpdateYear' {
                return data.plumbingUpdateYear;
            }
            when 'roofUpdate' {
                return data.roofUpdate;
            }
            when 'roofUpdateType' {
                return data.roofUpdateType;
            }
            when 'roofUpdateYear' {
                return data.roofUpdateYear;
            }
            when else {
                return null;
            }
        }
    }
}
