public with sharing class RI_SobjectToQuotingToolCoverageRule {
    // salesforce object names
    public static final String PL_COVERAGE = 'VRNA__PL_Coverage_Options__c';
    public static final String PL_VEHICLE_COVERAGE = 'VRNA__PL_Vehicle__c';

    // salesforce object specific fields to quoting tool coverage rule mapping.
    public static final Map<String,String> PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE = new Map<String,String>();
    public static final Map<String,String> PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE = new Map<String,String>();

    // salesforce object specific fields to quoting tool coverage rule mapping.
    public static final Map<String,Map<String,String>> FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE = new Map<String,Map<String,String>>();
    
    public static final Map<String,String> COMPLEX_KEYS = new Map<String,String>();

    
    static{
        // Bodily Injury Liability Each Person and Bodily Injury Liability Each Accident are complex keys.
        // they are related to each other and need to be prefilled together.
        COMPLEX_KEYS.put('VRNA__Bodily_Injury_Liability_Each_Person__c', 'VRNA__Bodily_Injury_Liability_Each_Person__c,VRNA__Bodily_Injury_Liability_Each_Accident__c');
        COMPLEX_KEYS.put('VRNA__Bodily_Injury_Liability_Each_Accident__c','VRNA__Bodily_Injury_Liability_Each_Person__c,VRNA__Bodily_Injury_Liability_Each_Accident__c');

        // PL_COVERAGE contains all the coverage fields
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Medical_Expenses_Each_Person__c','SAGE_PLAUTO_COVERAGE_00015');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Bodily_Injury_Liability_Each_Person__c, VRNA__Bodily_Injury_Liability_Each_Accident__c','SAGE_PLAUTO_COVERAGE_00003');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Uninsured_Motorist_PD__c','SAGE_PLAUTO_COVERAGE_00034');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Property_Damage_Liability__c','SAGE_PLAUTO_COVERAGE_00020');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Income_Loss_Each_Person__c','SAGE_EZLYNX_AUTO_0445');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Basic_Reparations_Benefits__c','SAGE_EZLYNX_AUTO_0447');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Additional_PIP__c','SAGE_PLAUTO_COVERAGE_00037');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__OtherStructures_LimitAmount__c','SAGEPLHOME0107');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Personal_Liability_Each_Occurrence__c','SAGEPLHOME0110');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Named_Hurricane_Deductible__c','SAGE_EZLYNX_HOME_0091');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Wind_Hail_Deductible__c','SAGEPLHOME0114');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__PersonalProperty_LimitAmount__c','SAGEPLHOME0108');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Dwelling_LimitAmount__c','SAGEPLHOME0106');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Medical_Payments_Each_Person__c','SAGEPLHOME0111');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__LossOfUse_LimitAmount__c','SAGEPLHOME0109');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Replacement_Cost_Dwelling__c','SAGE_EZLYNX_HOME_0044');
        PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Theft_Deductible__c','SAGE_EZLYNX_HOME_0046');


        // PL_VEHICLE_COVERAGE contains all the vehicle coverage fields
        PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Vehicle_Comprehensive_DeductibleAmount__c','SAGE_PLAUTO_COVERAGE_00005');
        PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Vehicle_Collision_DeductibleAmount__c','SAGE_PLAUTO_COVERAGE_00004');
        PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put('VRNA__Vehicle_TowingAndLabour_LimitAmount__c','SAGE_PLAUTO_COVERAGE_00022');


        // FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE
        FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(PL_COVERAGE, PL_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE);
        FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.put(PL_VEHICLE_COVERAGE, PL_VEHICLE_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE);
    }


    public static Map<String,Set<String>> getSObjectNameAndRespectiveFields(){
        Map<String,Set<String>> sObjectNameAndRespectiveFields = new Map<String,Set<String>>();
        for(String sObjectName : FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.keySet()){
            sObjectNameAndRespectiveFields.put(sObjectName, FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.get(sObjectName).keySet());
        }
        return sObjectNameAndRespectiveFields;
    }


    public static Map<String,String> getFullCoverageFieldsToQuotingToolMappingRule(){
        Map<String,String> fullCoverageFieldsToQuotingToolMappingRule = new Map<String,String>();
        for(String sObjectName : FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.keySet()){
            fullCoverageFieldsToQuotingToolMappingRule.putAll(FULL_SF_COVERAGE_TO_QUOTING_TOOL_MAPPING_RULE.get(sObjectName));
        }
        return fullCoverageFieldsToQuotingToolMappingRule;
    }

    public static String sanitizeKey(String key){
        if(COMPLEX_KEYS.containsKey(key)){
            return COMPLEX_KEYS.get(key);
        }
        return key;
    }


    
}