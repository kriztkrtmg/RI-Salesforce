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
				VRNA__Policy__c,
				// Coverage Options Mapper fields
				VRNA__Dwelling_LimitAmount__c,
				VRNA__LossOfUse_LimitAmount__c,
				VRNA__Medical_Expenses_Each_Person__c,
				VRNA__Base_Deductible__c,
				VRNA__Annual_Hurricane_Deductible__c,
				// Property Mapper fields
				VRNA__Replacement_Cost_Percent__c,
				// Vehicle Mapper fields
				VRNA__Bodily_Injury_Liability_Each_Person__c,
				VRNA__Bodily_Injury_Liability_Each_Accident__c,
				VRNA__Property_Damage_Liability__c,
				VRNA__Uninsured_Underinsured_Motorists_BI__c,
				VRNA__Underinsured_Motorist_BI_Combined_Single__c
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
     * @description Builds a standardized address key for fuzzy matching
     * Uses RI_AddressFuzzyMatcher to handle variations like:
     * - Street type variations (St. vs Street, Ave vs Avenue)
     * - Apartment/unit/suite number variations
     * - Punctuation and spacing differences
     * 
     * @param address Address field
     * @param city City field
     * @param state State field
     * @param postalCode Postal code field
     * @return Standardized address key for fuzzy matching
     */
    private static String buildAddressKey(String address, String city, String state, String postalCode) {
        return RI_AddressFuzzyMatcher.buildNormalizedAddressKey(address, city, state, postalCode);
    }
    /**
     * @description Retrieves related policy types for Homeowners policies in bulk.
     * @param policies List of Policy records
     * @return Map of Policy IDs to maps of related policy types to "included"
     */
    private static Map<Id, Map<String, Object>> getRelatedPolicyTypesBulk(List<VRNA__Policy__c> policies) {
        Map<Id, Map<String, Object>> policyToRelatedTypes = new Map<Id, Map<String, Object>>();
        
        // Initialize empty maps for all policies
        for (VRNA__Policy__c policy : policies) {
            policyToRelatedTypes.put(policy.Id, new Map<String, Object>());
        }
        
        // Step 1: Check CRUD permissions
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return policyToRelatedTypes;
        }
        
        // Step 2: Filter to only Homeowners policies and collect account IDs
        Set<Id> homeownersPolicyIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();
        Map<Id, VRNA__Policy__c> homeownersPolicies = new Map<Id, VRNA__Policy__c>();
        
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Policy_Type__c == 'Homeowners' && policy.VRNA__Account__c != null) {
                homeownersPolicyIds.add(policy.Id);
                accountIds.add(policy.VRNA__Account__c);
                homeownersPolicies.put(policy.Id, policy);
            }
        }
        
        if (homeownersPolicyIds.isEmpty()) {
            return policyToRelatedTypes;
        }
        
        // Step 3: Define the related policy types to check for
        Set<String> relatedPolicyTypesToCheck = new Set<String>{
            'Earthquake',
            'Excess Flood', 
            'Flood',
            'Wind Policies'
        };
        
        // Step 4: Query for all related policies on the same accounts in one query
        List<VRNA__Policy__c> relatedPolicies = [
            SELECT VRNA__Policy_Type__c, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :accountIds
            AND VRNA__Policy_Type__c IN :relatedPolicyTypesToCheck
            AND Id NOT IN :homeownersPolicyIds
        ];
        
        // Step 5: Group related policies by account
        Map<Id, List<VRNA__Policy__c>> accountToRelatedPolicies = new Map<Id, List<VRNA__Policy__c>>();
        for (VRNA__Policy__c relatedPolicy : relatedPolicies) {
            if (!accountToRelatedPolicies.containsKey(relatedPolicy.VRNA__Account__c)) {
                accountToRelatedPolicies.put(relatedPolicy.VRNA__Account__c, new List<VRNA__Policy__c>());
            }
            accountToRelatedPolicies.get(relatedPolicy.VRNA__Account__c).add(relatedPolicy);
        }
        
        // Step 6: Map related policy types to each Homeowners policy
        for (Id policyId : homeownersPolicyIds) {
            VRNA__Policy__c policy = homeownersPolicies.get(policyId);
            if (accountToRelatedPolicies.containsKey(policy.VRNA__Account__c)) {
                for (VRNA__Policy__c relatedPolicy : accountToRelatedPolicies.get(policy.VRNA__Account__c)) {
                    policyToRelatedTypes.get(policyId).put(relatedPolicy.VRNA__Policy_Type__c, 'included');
                }
            }
        }
        
        return policyToRelatedTypes;
    }

    /**
     * @description Retrieves related policy types for a single Homeowners policy.
     * @param policy Policy record
     * @return Map of related policy types to "included"
     */
    private static Map<String, Object> getRelatedPolicyTypes(VRNA__Policy__c policy) {
        Map<Id, Map<String, Object>> bulkResult = getRelatedPolicyTypesBulk(new List<VRNA__Policy__c>{policy});
        return bulkResult.containsKey(policy.Id) ? bulkResult.get(policy.Id) : new Map<String, Object>();
    }

    /**
     * @description Aggregates all details for multiple policies into RI_PolicyDetailsResponse in bulk.
     * This method processes all policies in a single batch.
     * @param policies List of Policy records
     * @return Map of Policy IDs to RI_PolicyDetailsResponse containing schedules, vehicles, coverages, properties, and related policy types
     */
    public Map<Id, RI_PolicyDetailsResponse> getPolicyDetailsBulk(List<VRNA__Policy__c> policies) {
        Map<Id, RI_PolicyDetailsResponse> policyToResponse = new Map<Id, RI_PolicyDetailsResponse>();
        
        if (policies == null || policies.isEmpty()) {
            return policyToResponse;
        }
        
        // Extract policy IDs
        Set<Id> policyIds = new Set<Id>();
        for (VRNA__Policy__c policy : policies) {
            policyIds.add(policy.Id);
        }
        
        // Initialize response objects for all policies
        for (VRNA__Policy__c policy : policies) {
            RI_PolicyDetailsResponse response = new RI_PolicyDetailsResponse();
            response.policy = policy;
            policyToResponse.put(policy.Id, response);
        }
        
        // Fetch all related entities in bulk using existing helper methods
        Map<Id, List<VRNA__PL_Coverage_Options__c>> coverages = getPolicyToCoverages(policyIds);
        Map<Id, Property__c> properties = getPolicyToProperty(policyIds);
        
        // For schedules & vehicles we'll use their dedicated services (already bulkified)
        Map<Id, Set<Id>> policyToScheduleIds = RI_ScheduleQueryService.getPolicyToScheduleIds(policyIds);
        Map<Id, List<VRNA__PL_Schedule__c>> schedules = RI_ScheduleQueryService.getPolicyToSchedules(policyToScheduleIds);
        Map<Id, List<VRNA__PL_Vehicle__c>> vehicles = RI_VehicleQueryService.getPolicyToVehicles(policyIds);
        
        // Get related policy types in bulk
        Map<Id, Map<String, Object>> relatedPolicyTypes = getRelatedPolicyTypesBulk(policies);
        
        // Populate DTOs for all policies
        for (Id policyId : policyIds) {
            RI_PolicyDetailsResponse response = policyToResponse.get(policyId);
            response.coverages = coverages.containsKey(policyId) ? coverages.get(policyId) : new List<VRNA__PL_Coverage_Options__c>();
            response.properties = properties.containsKey(policyId) ? new List<Property__c>{ properties.get(policyId) } : new List<Property__c>();
            response.schedules = schedules.containsKey(policyId) ? schedules.get(policyId) : new List<VRNA__PL_Schedule__c>();
            response.vehicles = vehicles.containsKey(policyId) ? vehicles.get(policyId) : new List<VRNA__PL_Vehicle__c>();
            response.relatedPolicyTypes = relatedPolicyTypes.containsKey(policyId) ? relatedPolicyTypes.get(policyId) : new Map<String, Object>();
        }
        
        return policyToResponse;
    }

    /**
     * @description Aggregates all details for a given policy into RI_PolicyDetailsResponse.
     * This method uses the bulk version internally for efficiency.
     * @param policy The policy record
     * @return RI_PolicyDetailsResponse containing schedules, vehicles, coverages, properties, and related policy types
     */
    public RI_PolicyDetailsResponse getPolicyDetails(VRNA__Policy__c policy) {
        Map<Id, RI_PolicyDetailsResponse> bulkResult = getPolicyDetailsBulk(new List<VRNA__Policy__c>{policy});
        return bulkResult.containsKey(policy.Id) ? bulkResult.get(policy.Id) : new RI_PolicyDetailsResponse();
    }

}
