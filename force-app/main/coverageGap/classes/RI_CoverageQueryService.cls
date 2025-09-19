/**
 * @description Service for fetching coverages, properties, and related policies.
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CoverageQueryService {

    /**
     * @description Retrieves coverage options for given policies.
     * @param policyIds Set of Policy IDs
     * @return Map of Policy IDs to coverages
     */
    private static Map<Id, List<VRNA__PL_Coverage_Options__c>> getPolicyToCoverages(Set<Id> policyIds) {
		Map<Id, List<VRNA__PL_Coverage_Options__c>> policyToCoverages = new Map<Id, List<VRNA__PL_Coverage_Options__c>>();
		Logger.info('Fetching coverage options for policies');
		if (!Schema.sObjectType.VRNA__PL_Coverage_Options__c.isAccessible()) {
			return policyToCoverages;
		}
		List<VRNA__PL_Coverage_Options__c> coverages = [
			SELECT
				Id,
				VRNA__Additional_PIP_Add_l_Med_Exp_Ind__c,
				VRNA__Additional_PIP_Add_l_Med_Exp__c,
				VRNA__Additional_PIP_Alternative_Expense__c,
				VRNA__Additional_PIP_Death_Benefit_Indicator__c,
				VRNA__Additional_PIP_Death_Benefit_Limit__c,
				VRNA__Additional_PIP_Funeral_Expense_Indicator__c,
				VRNA__Additional_PIP_Funeral_Expense_Limit__c,
				VRNA__Additional_PIP_Income_Benefits__c,
				VRNA__Additional_PIP_Medical_Expense__c,
				VRNA__Additional_PIP_Option__c,
				VRNA__Additional_PIP_Other_Expense__c,
				VRNA__Additional_PIP_Survivor_Loss__c,
				VRNA__Additional_PIP_Waive_Income_Benefits__c,
				VRNA__Additional_PIP_Work_Loss_Indicator__c,
				VRNA__Additional_PIP_Work_Loss__c,
				VRNA__Additional_PIP__c,
				VRNA__Alternative_Economic_Loss_Coverage_BIPP__c,
				VRNA__Alternative_Economic_Loss_Coverage_BIP__c,
				VRNA__Basic_Reparations_Benefits__c,
				VRNA__Bodily_Injury_Liability_Each_Accident__c,
				VRNA__Bodily_Injury_Liability_Each_Person__c,
				VRNA__Combination_First_Party_Benefit_AD__c,
				VRNA__Combination_First_Party_Benefit_Funeral__c,
				VRNA__Combination_First_Party_Benefit_Total__c,
				VRNA__Coordination_of_Benefits__c,
				VRNA__Economic_Losses_Only__c,
				VRNA__Economic_Non_Economic_Losses__c,
				VRNA__Excess_Medical_Payments__c,
				VRNA__Extra_PIP_Options_of_relatives__c,
				VRNA__Extraordinary_Medical_Benefit__c,
				VRNA__Income_Loss_Each_Person__c,
				VRNA__Medical_Expenses_Each_Person__c,
				VRNA__Motorcycle_PIP_Per_Cycle_Listed__c,
				VRNA__Motorcycle_PIP_Per_Cycle__c,
				VRNA__Named_Individual_Broadened_PIP_Listed__c,
				VRNA__Named_Individual_Broadened_PIP_Per_Ind__c,
				VRNA__OBEL__c,
				VRNA__PIP_100_Med_and_200_Work_Loss_Ded__c,
				VRNA__PIP_100_Medical_Expense_Ded__c,
				VRNA__PIP_200_Work_Loss_Ded__c,
				VRNA__PIP_250_Medical_Expense_Ded__c,
				VRNA__PIP_Accidental_Death__c,
				VRNA__PIP_Buy_Back__c,
				VRNA__PIP_Co_Pay_Indicator__c,
				VRNA__PIP_Co_Pay_Option__c,
				VRNA__PIP_Combined_Stacked__c,
				VRNA__PIP_Coordination_Medical_Expense__c,
				VRNA__PIP_Coordination_Work_Loss__c,
				VRNA__PIP_Ded__c,
				VRNA__PIP_Extended_Medical_Expense__c,
				VRNA__PIP_Full__c,
				VRNA__PIP_Funeral_Expense__c,
				VRNA__PIP_Guest_Only__c,
				VRNA__PIP_Health_Insurance_Option__c,
				VRNA__PIP_Income_Benefits__c,
				VRNA__PIP_Income_Continuation__c,
				VRNA__PIP_Income_Level_0_2_999__c,
				VRNA__PIP_Income_Level_15_000_24_999__c,
				VRNA__PIP_Income_Level_25_000_and_over__c,
				VRNA__PIP_Income_Level_3_000_5_999__c,
				VRNA__PIP_Income_Level_6_000_8_999__c,
				VRNA__PIP_Income_Level_9_000_14_999__c,
				VRNA__PIP_Income_Level_Other__c,
				VRNA__PIP_Lawsuit_Threshold__c,
				VRNA__PIP_Managed_Care_Option__c,
				VRNA__PIP_Med_Pay__c,
				VRNA__PIP_Medical_Expense__c,
				VRNA__PIP_Medical_Only__c,
				VRNA__PIP_Named_Insured__c,
				VRNA__PIP_Named_Insured_and_Family__c,
				VRNA__PIP_Named_Insured_and_Resident_Relatives__c,
				VRNA__PIP_No_Ded__c,
				VRNA__PIP_No_Threshold__c,
				VRNA__PIP_Non_Stacked__c,
				VRNA__PIP_Rejection_Work_Loss__c,
				VRNA__PIP_Service_Loss__c,
				VRNA__PIP_Single_Limit__c,
				VRNA__PIP_Split_Limits__c,
				VRNA__PIP_Survivor_Loss__c,
				VRNA__PIP_Waiver_Applies__c,
				VRNA__PIP_Waiver_Income_Benefits__c,
				VRNA__PIP_Work_Loss_Ex_Name_Fam__c,
				VRNA__PIP_Work_Loss_Excl_Any_Fam__c,
				VRNA__PIP_Work_Loss_Excl_Named_Ins_Only__c,
				VRNA__PIP_Work_Loss__c,
				VRNA__Personal_Injury_Protection__c,
				VRNA__Property_Damage_Liability_Deductible__c,
				VRNA__Property_Damage_Liability__c,
				VRNA__Single_Limit_Liability_CSL__c,
				VRNA__Statuatory_UM_BI_Per_Accident__c,
				VRNA__Statuatory_UM_BI_Per_Person__c,
				VRNA__Supp_Auto_Coverage_Auto_Death__c,
				VRNA__Supp_Auto_Coverage_Disability_Not_Emp__c,
				VRNA__Supp_Auto_Coverage_Total_Disability__c,
				VRNA__Supplemental_Spousal_Liability_Included__c,
				VRNA__Supplemental_Spousal_Liability_Not_Inc__c,
				VRNA__Supplemental_UM_UIM_Per_Accident__c,
				VRNA__Supplemental_UM_UIM_Per_Person__c,
				VRNA__Tort_Option_Full__c,
				VRNA__Tort_Option_Limited__c,
				VRNA__Trad_Reduced_Uninsured_Motorist_BIPA__c,
				VRNA__Trad_Reduced_Uninsured_Motorist_BIPP__c,
				VRNA__Trad_Reduced_Uninsured_Motorist_BI_Ded__c,
				VRNA__Trad_Reduced_Uninsured_Motorist_CSLD__c,
				VRNA__Trad_Reduced_Uninsured_Motorist_CSLPA__c,
				VRNA__Trad_Reduced_Uninsured_Motorist_PDPA__c,
				VRNA__Trad_Reduced_Uninsured_Motorist_PD_D__c,
				VRNA__Underinsured_Motorist_BI_Combined_Single__c,
				VRNA__Underinsured_Motorist_BI_Split__c,
				VRNA__Underinsured_Motorists_CSL_BI_PA__c,
				VRNA__Underinsured_Motorists_CSL_BI_PP__c,
				VRNA__Underinsured_Motorists_Non_Stacked__c,
				VRNA__Underinsured_Motorists_PD_Deductible__c,
				VRNA__Underinsured_Motorists_PD_PA__c,
				VRNA__Underinsured_Motorists_Stacked__c,
				VRNA__Uninsured_Motorist_PD__c,
				VRNA__Uninsured_Motorists_Non_Stacked__c,
				VRNA__Uninsured_Motorists_Stacked__c,
				VRNA__Uninsured_Underinsured_Motorists_BI_PA__c,
				VRNA__Uninsured_Underinsured_Motorists_BI__c,
				VRNA__Uninsured_Underinsured_Motorists_CSL__c,
				VRNA__Uninsured_Underinsured_Motorists_PD_PA__c,
				VRNA__Vehicle_PIP_DeductibleAmount__c,
				VRNA__Annual_Hurricane_Deductible__c,
				VRNA__Auto_Coverages__c,
				VRNA__Base_Deductible__c,
				VRNA__Dwelling_LimitAmount__c,
				VRNA__Homeowners_Coverages__c,
				VRNA__LossOfUse_Included__c,
				VRNA__LossOfUse_LimitAmount__c,
				VRNA__Replacement_Cost_Percent__c,
				VRNA__Policy__c
			FROM VRNA__PL_Coverage_Options__c
			WHERE VRNA__Policy__c IN :policyIds
		];

		for (VRNA__PL_Coverage_Options__c coverage : coverages) {
			Id policyId = coverage.VRNA__Policy__c;
			if (!policyToCoverages.containsKey(policyId)) {
				policyToCoverages.put(policyId, new List<VRNA__PL_Coverage_Options__c>());
			}
			policyToCoverages.get(policyId).add(coverage);
		}

		return policyToCoverages;
	}

    /**
     * @description Retrieves property records for given policies.
     * @param policyIds Set of Policy IDs
     * @return Map of Policy IDs to properties
     */
    private static Map<Id, Property__c> getPolicyToProperty(Set<Id> policyIds) {
        Map<Id, Property__c> policyToProperty = new Map<Id, Property__c>();
        Logger.info('Fetching property details for policies: ' + policyIds);

        if (!Schema.sObjectType.Property__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return policyToProperty;
        }

        // Step 1: Query the policies 
        List<VRNA__Policy__c> policies = queryPolicies(policyIds);
        if (policies.isEmpty()) {
            return policyToProperty;
        }

        // Step 2: Build policy key map and collect account IDs
        Map<String, Id> policyKeyMap = buildPolicyKeyMap(policies);
        Set<Id> accountIds = extractAccountIds(policies);

        if (accountIds.isEmpty()) {
            Logger.info('No accounts found for the given policies');
            return policyToProperty;
        }

        // Step 3: Query properties and match with policies
        List<Property__c> properties = queryProperties(accountIds);
        Logger.info('Found ' + properties.size() + ' property records');

        // Step 4: Match properties to policies
        matchPropertiesToPolicies(properties, policyKeyMap, policyToProperty);

        return policyToProperty;
    }

    /**
     * @description Queries policies for given policy IDs
     * @param policyIds Set of Policy IDs
     * @return List of Policy records
     */
    private static List<VRNA__Policy__c> queryPolicies(Set<Id> policyIds) {
        return [
            SELECT Id, VRNA__Account__c,
                   VRNA__Address_1__c, VRNA__City__c, VRNA__State_txt__c, VRNA__Postal_Code__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds
        ];
    }

    /**
     * @description Builds a map of address keys to policy IDs
     * @param policies List of Policy records
     * @return Map of address keys to policy IDs
     */
    private static Map<String, Id> buildPolicyKeyMap(List<VRNA__Policy__c> policies) {
        Map<String, Id> policyKeyMap = new Map<String, Id>();
        
        for (VRNA__Policy__c policy : policies) {
            String key = buildAddressKey(
                policy.VRNA__Address_1__c,
                policy.VRNA__City__c,
                policy.VRNA__State_txt__c,
                policy.VRNA__Postal_Code__c
            );
            policyKeyMap.put(key, policy.Id);
        }
        
        return policyKeyMap;
    }

    /**
     * @description Extracts account IDs from policy records
     * @param policies List of Policy records
     * @return Set of Account IDs
     */
    private static Set<Id> extractAccountIds(List<VRNA__Policy__c> policies) {
        Set<Id> accountIds = new Set<Id>();
        
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }
        
        return accountIds;
    }

    /**
     * @description Queries properties for given account IDs
     * @param accountIds Set of Account IDs
     * @return List of Property records
     */
    private static List<Property__c> queryProperties(Set<Id> accountIds) {
        return [
            SELECT Id, Account__c,
                   Property_Street__c, Property_City__c, Property_State__c, Property_Postal_Code__c,
                   Year_Built__c
            FROM Property__c
            WHERE Account__c IN :accountIds
        ];
    }

    /**
     * @description Matches properties to policies based on address keys
     * @param properties List of Property records
     * @param policyKeyMap Map of address keys to policy IDs
     * @param policyToProperty Map to populate with matches
     */
    private static void matchPropertiesToPolicies(List<Property__c> properties, 
                                                 Map<String, Id> policyKeyMap, 
                                                 Map<Id, Property__c> policyToProperty) {
        for (Property__c property : properties) {
            String key = buildAddressKey(
                property.Property_Street__c,
                property.Property_City__c,
                property.Property_State__c,
                property.Property_Postal_Code__c
            );

            if (policyKeyMap.containsKey(key)) {
                Id policyId = policyKeyMap.get(key);
                policyToProperty.put(policyId, property);
            }
        }
    }

    /**
     * @description Builds a standardized address key for matching
     * @param address Address field
     * @param city City field
     * @param state State field
     * @param postalCode Postal code field
     * @return Standardized address key
     */
    private static String buildAddressKey(String address, String city, String state, String postalCode) {
        return (address != null ? address.trim().toLowerCase() : '') + '|' +
               (city != null ? city.trim().toLowerCase() : '') + '|' +
               (state != null ? state.trim().toLowerCase() : '') + '|' +
               (postalCode != null ? postalCode.trim().toLowerCase() : '');
    }
    /**
     * @description Retrieves related policy types for a Homeowners policy.
     * @param policy Policy record
     * @return Map of related policy types to "included"
     */
   private static Map<String, Object> getRelatedPolicyTypes(VRNA__Policy__c policy) {
    Map<String, Object> relatedPolicyTypes = new Map<String, Object>();
    
    // Step 1: Check if policy is Homeowners
    if (policy.VRNA__Policy_Type__c != 'Homeowners') {
        return relatedPolicyTypes;
    }
    
    // Step 2: Check CRUD permissions
    if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
        return relatedPolicyTypes;
    }
    
    // Step 3: Define the related policy types to check for
    Set<String> relatedPolicyTypesToCheck = new Set<String>{
        'Earthquake',
        'Excess Flood', 
        'Flood',
        'Wind Policies'
    };
    
    // Step 4: Query for other policies on the same account with related policy types
    List<VRNA__Policy__c> relatedPolicies = [
        SELECT VRNA__Policy_Type__c
        FROM VRNA__Policy__c
        WHERE VRNA__Account__c = :policy.VRNA__Account__c
        AND VRNA__Policy_Type__c IN :relatedPolicyTypesToCheck
        AND Id != :policy.Id
    ];
    
    // Step 5: Map policy type names with "included" value
    for (VRNA__Policy__c relatedPolicy : relatedPolicies) {
        relatedPolicyTypes.put(relatedPolicy.VRNA__Policy_Type__c, 'included');
    }
    
    return relatedPolicyTypes;
}

/**
     * @description Aggregates all details for a given policy into RI_PolicyDetailsResponse.
     * @param policy The policy record
     * @return RI_PolicyDetailsResponse containing schedules, vehicles, coverages, properties, and related policy types
     */
    public RI_PolicyDetailsResponse getPolicyDetails(VRNA__Policy__c policy) {
        Id policyId = policy.Id;

        // Initialize response object
        RI_PolicyDetailsResponse response = new RI_PolicyDetailsResponse();
        response.policy = policy;

        // Fetch related entities using existing helper methods
        Map<Id, List<VRNA__PL_Coverage_Options__c>> coverages = getPolicyToCoverages(new Set<Id>{policyId});
        Map<Id, Property__c> properties = getPolicyToProperty(new Set<Id>{policyId});

        // For schedules & vehicles we’ll use their dedicated services
        Map<Id, Set<Id>> policyToScheduleIds = RI_ScheduleQueryService.getPolicyToScheduleIds(new Set<Id>{policyId});
        Map<Id, List<VRNA__PL_Schedule__c>> schedules = RI_ScheduleQueryService.getPolicyToSchedules(policyToScheduleIds);
        Map<Id, List<VRNA__PL_Vehicle__c>> vehicles = RI_VehicleQueryService.getPolicyToVehicles(new Set<Id>{policyId});

        // Populate DTO
        response.coverages = coverages.containsKey(policyId) ? coverages.get(policyId) : new List<VRNA__PL_Coverage_Options__c>();
        response.properties = properties.containsKey(policyId) ? new List<Property__c>{ properties.get(policyId) } : new List<Property__c>();
        response.schedules = schedules.containsKey(policyId) ? schedules.get(policyId) : new List<VRNA__PL_Schedule__c>();
        response.vehicles = vehicles.containsKey(policyId) ? vehicles.get(policyId) : new List<VRNA__PL_Vehicle__c>();
        response.relatedPolicyTypes = getRelatedPolicyTypes(policy);

        return response;
    }

}
