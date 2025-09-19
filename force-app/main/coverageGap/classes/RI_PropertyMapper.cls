/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Utility class for mapping property-related data into normalized DTO structures.
 *              Handles property details and replacement cost calculations.
 */
public with sharing class RI_PropertyMapper {

    /**
     * @description Maps property details to DTO structure
     * @param property The Property__c record to map
     * @param coverages List of VRNA__PL_Coverage_Options__c records for replacement cost calculation
     * @return List<Map<String, Object>> containing property details
     */
    public static List<Map<String, Object>> mapPropertyDetailsToDto(Property__c property, List<VRNA__PL_Coverage_Options__c> coverages) {
        List<Map<String, Object>> detailsList = new List<Map<String, Object>>();
        Map<String, Object> propertyMap = new Map<String, Object>();

        if (property != null) {
            addBuiltYear(propertyMap, property);
        }

        if (coverages != null && !coverages.isEmpty()) {
            addReplacementCost(propertyMap, coverages[0]);
        }

        if (!propertyMap.isEmpty()) {
            detailsList.add(propertyMap);
        }
        
        return detailsList;
    }

    /**
     * @description Adds built year to the property map
     * @param propertyMap The map to add built year to
     * @param property The property record containing year built information
     */
    private static void addBuiltYear(Map<String, Object> propertyMap, Property__c property) {
        if (property.Year_Built__c != null) {
            propertyMap.put('builtYear', property.Year_Built__c);
        }
    }

    /**
     * @description Adds replacement cost to the property map
     * @param propertyMap The map to add replacement cost to
     * @param coverage The coverage record containing replacement cost information
     */
    private static void addReplacementCost(Map<String, Object> propertyMap, VRNA__PL_Coverage_Options__c coverage) {
        if (isValidReplacementCostData(coverage)) {
            try {
                Decimal replacementCostValue = calculateReplacementCost(coverage);
                propertyMap.put('replacementCost', replacementCostValue);
            } catch (Exception e) {
                // If calculation fails, use the raw percentage value
                propertyMap.put('replacementCost', coverage.VRNA__Replacement_Cost_Percent__c);
            }
        }
    }

    /**
     * @description Checks if the coverage has valid replacement cost data
     * @param coverage The coverage record to validate
     * @return Boolean true if the data is valid for replacement cost calculation
     */
    private static Boolean isValidReplacementCostData(VRNA__PL_Coverage_Options__c coverage) {
        return String.isNotBlank(coverage.VRNA__Replacement_Cost_Percent__c) && 
               coverage.VRNA__Dwelling_LimitAmount__c != null;
    }

    /**
     * @description Calculates the replacement cost value from percentage and dwelling limit
     * @param coverage The coverage record containing the calculation data
     * @return Decimal the calculated replacement cost value
     */
    private static Decimal calculateReplacementCost(VRNA__PL_Coverage_Options__c coverage) {
        String percentStr = coverage.VRNA__Replacement_Cost_Percent__c.replace('%', '').trim();
        Decimal percentage = Decimal.valueOf(percentStr);
        return (coverage.VRNA__Dwelling_LimitAmount__c * percentage) / 100;
    }
}
