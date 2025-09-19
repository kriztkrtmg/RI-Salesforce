/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Utility class for mapping vehicle-related data into normalized DTO structures.
 *              Handles vehicle information, coverages, and deductibles mapping.
 */
public with sharing class RI_VehicleMapper {

    /**
     * @description Maps vehicles to DTO structure with their associated coverages and deductibles
     * @param vehicles List of VRNA__PL_Vehicle__c records to map
     * @param coverages List of VRNA__PL_Coverage_Options__c records for coverage information
     * @return List<Map<String, Object>> containing vehicle information
     */
    public static List<Map<String, Object>> mapVehiclesToDto(List<VRNA__PL_Vehicle__c> vehicles, List<VRNA__PL_Coverage_Options__c> coverages) {
        List<Map<String, Object>> vehicleList = new List<Map<String, Object>>();
        
        if (vehicles == null || vehicles.isEmpty()) {
            return vehicleList;
        }

        Map<String, Object> policyCoverages = buildPolicyCoveragesMap(coverages);

        for (VRNA__PL_Vehicle__c vehicle : vehicles) {
            Map<String, Object> vehicleMap = buildVehicleMap(vehicle, policyCoverages);
            vehicleList.add(vehicleMap);
        }
        
        return vehicleList;
    }

    /**
     * @description Builds a map of policy-level coverages from coverage options
     * @param coverages List of coverage options to process
     * @return Map<String, Object> containing policy coverages
     */
    private static Map<String, Object> buildPolicyCoveragesMap(List<VRNA__PL_Coverage_Options__c> coverages) {
        Map<String, Object> policyCoverages = new Map<String, Object>();
        
        if (coverages == null || coverages.isEmpty()) {
            return policyCoverages;
        }

        for (VRNA__PL_Coverage_Options__c coverage : coverages) {
            addBodilyInjuryCoverage(policyCoverages, coverage);
            addPropertyDamageCoverage(policyCoverages, coverage);
            addUninsuredMotoristCoverage(policyCoverages, coverage);
            addUnderinsuredMotoristCoverage(policyCoverages, coverage);
        }
        
        return policyCoverages;
    }

    /**
     * @description Adds bodily injury liability coverage to the policy coverages map
     * @param policyCoverages The map to add coverage to
     * @param coverage The coverage record to process
     */
    private static void addBodilyInjuryCoverage(Map<String, Object> policyCoverages, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__Bodily_Injury_Liability_Each_Person__c != null && 
            coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c != null) {
            String coverageValue = coverage.VRNA__Bodily_Injury_Liability_Each_Person__c + '/' + 
                                 coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c;
            policyCoverages.put('Bodily Injury Liability', coverageValue);
        }
    }

    /**
     * @description Adds property damage liability coverage to the policy coverages map
     * @param policyCoverages The map to add coverage to
     * @param coverage The coverage record to process
     */
    private static void addPropertyDamageCoverage(Map<String, Object> policyCoverages, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__Property_Damage_Liability__c != null) {
            policyCoverages.put('Property Damage Liability', coverage.VRNA__Property_Damage_Liability__c);
        }
    }

    /**
     * @description Adds uninsured motorist coverage to the policy coverages map
     * @param policyCoverages The map to add coverage to
     * @param coverage The coverage record to process
     */
    private static void addUninsuredMotoristCoverage(Map<String, Object> policyCoverages, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__Uninsured_Underinsured_Motorists_BI__c != null) {
            policyCoverages.put('Uninsured Motorist', coverage.VRNA__Uninsured_Underinsured_Motorists_BI__c);
        }
    }

     /**
     * @description Adds underinsured motorist coverage to the policy coverages map
     * @param policyCoverages The map to add coverage to
     * @param coverage The coverage record to process
     */
    private static void addUnderinsuredMotoristCoverage(Map<String, Object> policyCoverages, VRNA__PL_Coverage_Options__c coverage) {
         if (coverage.VRNA__Underinsured_Motorist_BI_Combined_Single__c != null) {
                policyCoverages.put('Underinsured Motorist', coverage.VRNA__Underinsured_Motorist_BI_Combined_Single__c);
            }
    }




    /**
     * @description Builds a complete vehicle map with all required information
     * @param vehicle The vehicle record to map
     * @param policyCoverages The policy-level coverages to include
     * @return Map<String, Object> containing complete vehicle information
     */
    private static Map<String, Object> buildVehicleMap(VRNA__PL_Vehicle__c vehicle, Map<String, Object> policyCoverages) {
        Map<String, Object> vehicleMap = new Map<String, Object>();
        
        // Basic vehicle information
        vehicleMap.put('vin', vehicle.VRNA__Vehicle_VINIdentifier__c);
        vehicleMap.put('year', vehicle.VRNA__Vehicle_ModelYear__c);
        vehicleMap.put('make', vehicle.VRNA__Vehicle_ManufacturersName__c);
        vehicleMap.put('model', vehicle.VRNA__Vehicle_ModelName__c);

        // Vehicle coverages (inherit from policy)
        Map<String, Object> vehicleCoverages = new Map<String, Object>();
        vehicleCoverages.putAll(policyCoverages);
        vehicleMap.put('coverages', vehicleCoverages);

        // Vehicle-specific deductibles
        Map<String, Object> deductibles = buildVehicleDeductibles(vehicle);
        vehicleMap.put('deductibles', deductibles);

        return vehicleMap;
    }

    /**
     * @description Builds vehicle-specific deductibles map
     * @param vehicle The vehicle record to extract deductibles from
     * @return Map<String, Object> containing vehicle deductibles
     */
    private static Map<String, Object> buildVehicleDeductibles(VRNA__PL_Vehicle__c vehicle) {
        Map<String, Object> deductibles = new Map<String, Object>();
        
        if (vehicle.VRNA__Vehicle_Collision_DeductibleAmount__c != null) {
            deductibles.put('Collision', vehicle.VRNA__Vehicle_Collision_DeductibleAmount__c);
        }
        if (vehicle.VRNA__Vehicle_Comprehensive_DeductibleAmount__c != null) {
            deductibles.put('Comprehensive', vehicle.VRNA__Vehicle_Comprehensive_DeductibleAmount__c);
        }
        
        return deductibles;
    }
}
