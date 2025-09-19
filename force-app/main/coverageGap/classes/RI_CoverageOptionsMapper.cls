/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Utility class for mapping coverage options and deductibles into normalized DTO structures.
 *              Handles coverage limits and deductible mapping.
 */
public with sharing class RI_CoverageOptionsMapper {

    /**
     * @description Maps coverage options to DTO structure
     * @param coverages List of VRNA__PL_Coverage_Options__c records to map
     * @param relatedPolicyTypes Map of related policy types to include
     * @return Map<String, Object> containing coverage information
     */
    public static Map<String, Object> mapCoveragesToDto(List<VRNA__PL_Coverage_Options__c> coverages, Map<String, Object> relatedPolicyTypes) {
        Map<String, Object> coverageMap = new Map<String, Object>();
        
        if (coverages == null || coverages.isEmpty()) {
            return addRelatedPolicyTypes(coverageMap, relatedPolicyTypes);
        }

        for (VRNA__PL_Coverage_Options__c coverage : coverages) {
            addCoverageA(coverageMap, coverage);
            addCoverageD(coverageMap, coverage);
            addMedPay(coverageMap, coverage);
        }
        
        return addRelatedPolicyTypes(coverageMap, relatedPolicyTypes);
    }

    /**
     * @description Maps deductibles to DTO structure
     * @param coverages List of VRNA__PL_Coverage_Options__c records to extract deductibles from
     * @return Map<String, Object> containing deductible information
     */
    public static Map<String, Object> mapDeductiblesToDto(List<VRNA__PL_Coverage_Options__c> coverages) {
        Map<String, Object> deductibleMap = new Map<String, Object>();
        
        if (coverages == null || coverages.isEmpty()) {
            return deductibleMap;
        }

        for (VRNA__PL_Coverage_Options__c coverage : coverages) {
            addBaseDeductible(deductibleMap, coverage);
            addHurricaneDeductible(deductibleMap, coverage);
        }
        
        return deductibleMap;
    }

    /**
     * @description Adds Coverage A (Dwelling) to the coverage map
     * @param coverageMap The map to add coverage to
     * @param coverage The coverage record to process
     */
    private static void addCoverageA(Map<String, Object> coverageMap, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__Dwelling_LimitAmount__c != null) {
            coverageMap.put('Coverage A', coverage.VRNA__Dwelling_LimitAmount__c);
        }
    }

    /**
     * @description Adds Coverage D (Loss of Use) to the coverage map
     * @param coverageMap The map to add coverage to
     * @param coverage The coverage record to process
     */
    private static void addCoverageD(Map<String, Object> coverageMap, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__LossOfUse_LimitAmount__c != null) {
            coverageMap.put('Coverage D', coverage.VRNA__LossOfUse_LimitAmount__c);
        }
    }

    /**
     * @description Adds Medical Payments coverage to the coverage map
     * @param coverageMap The map to add coverage to
     * @param coverage The coverage record to process
     */
    private static void addMedPay(Map<String, Object> coverageMap, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__Medical_Expenses_Each_Person__c != null) {
            coverageMap.put('MedPay', coverage.VRNA__Medical_Expenses_Each_Person__c);
        }
    }

    /**
     * @description Adds base deductible to the deductible map
     * @param deductibleMap The map to add deductible to
     * @param coverage The coverage record to process
     */
    private static void addBaseDeductible(Map<String, Object> deductibleMap, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__Base_Deductible__c != null) {
            deductibleMap.put('baseDeductible', coverage.VRNA__Base_Deductible__c);
        }
    }

    /**
     * @description Adds hurricane deductible to the deductible map
     * @param deductibleMap The map to add deductible to
     * @param coverage The coverage record to process
     */
    private static void addHurricaneDeductible(Map<String, Object> deductibleMap, VRNA__PL_Coverage_Options__c coverage) {
        if (coverage.VRNA__Annual_Hurricane_Deductible__c != null) {
            deductibleMap.put('hurricaneDeductible', coverage.VRNA__Annual_Hurricane_Deductible__c);
        }
    }

    /**
     * @description Adds related policy types to the coverage map
     * @param coverageMap The map to add policy types to
     * @param relatedPolicyTypes The related policy types to add
     * @return Map<String, Object> the updated coverage map
     */
    private static Map<String, Object> addRelatedPolicyTypes(Map<String, Object> coverageMap, Map<String, Object> relatedPolicyTypes) {
        if (relatedPolicyTypes != null) {
            coverageMap.putAll(relatedPolicyTypes);
        }
        return coverageMap;
    }
}
