/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Service for fetching vehicles linked to policies.
 */
public with sharing class RI_VehicleQueryService {

    /**
     * @description Retrieves vehicles for the given policy IDs.
     * @param policyIds Set of Policy record IDs
     * @return Map of Policy IDs to lists of vehicle records
     */
    public static Map<Id, List<VRNA__PL_Vehicle__c>> getPolicyToVehicles(Set<Id> policyIds) {
        Map<Id, List<VRNA__PL_Vehicle__c>> result = new Map<Id, List<VRNA__PL_Vehicle__c>>();
        if (policyIds.isEmpty() || !Schema.sObjectType.VRNA__PL_Vehicle_Junction__c.isAccessible()) {
            return result;
        }

        Map<Id, Set<Id>> policyToVehicleIds = fetchVehicleJunctions(policyIds);
        if (policyToVehicleIds.isEmpty()) {
            return result;
        }

        Set<Id> vehicleIds = new Set<Id>();
        for (Set<Id> ids : policyToVehicleIds.values()) {
            vehicleIds.addAll(ids);
        }

        List<VRNA__PL_Vehicle__c> vehicles = fetchVehicles(vehicleIds);
        return mapVehiclesToPolicies(policyToVehicleIds, vehicles);
    }

    /**
     * @description Fetch junctions linking policies to vehicles.
     * @param policyIds Set of Policy IDs
     * @return Map of Policy IDs to vehicle ID sets
     */
    private static Map<Id, Set<Id>> fetchVehicleJunctions(Set<Id> policyIds) {
        List<VRNA__PL_Vehicle_Junction__c> junctionRecords = [
			SELECT VRNA__PL_Vehicle__c, VRNA__Policy__c
			FROM VRNA__PL_Vehicle_Junction__c
			WHERE VRNA__Policy__c IN :policyIds
		];

		Map<Id, Set<Id>> policyToVehicleIds = new Map<Id, Set<Id>>();

		for (VRNA__PL_Vehicle_Junction__c junction : junctionRecords) {
			if (junction.VRNA__Policy__c != null && junction.VRNA__PL_Vehicle__c != null) {
				if (!policyToVehicleIds.containsKey(junction.VRNA__Policy__c)) {
					policyToVehicleIds.put(junction.VRNA__Policy__c, new Set<Id>());
				}
				policyToVehicleIds.get(junction.VRNA__Policy__c).add(junction.VRNA__PL_Vehicle__c);
			}
		}
        return policyToVehicleIds;
    }

    /**
     * @description Fetch vehicle records by IDs.
     * @param vehicleIds Set of Vehicle IDs
     * @return List of Vehicle records
     */
    private static List<VRNA__PL_Vehicle__c> fetchVehicles(Set<Id> vehicleIds) {
        if (vehicleIds.isEmpty() || !Schema.sObjectType.VRNA__PL_Vehicle__c.isAccessible()) {
            return new List<VRNA__PL_Vehicle__c>();
        }
        return [
            SELECT
					Id,
					VRNA__Vehicle_Collision_StatedLimitAmount__c,
					VRNA__Vehicle_AutoLoan_LimitAmount__c,
					VRNA__Vehicle_BCollision_DeductibleAmount__c,
					VRNA__Vehicle_Collision_DeductibleAmount__c,
					VRNA__Vehicle_Comprehensive_DeductibleAmount__c,
					VRNA__Vehicle_CostNewAmount__c,
					VRNA__Vehicle_LCollision_DeductibleAmount__c,
					VRNA__Vehicle_TowingAndLabour_LimitAmount__c,
					VRNA__Vehicle_TransportationExpense_Maximum__c,
					VRNA__Vehicle_TransportationExpense_PerDay__c,
					VRNA__Vehicle_UninsuredMotorist_PropDmgPALimit__c,
					VRNA__Vehicle_ModelYear__c,
					VRNA__Vehicle_ModelName__c,
					VRNA__Vehicle_VINIdentifier__c,
					VRNA__Vehicle_UseCode__c,
					VRNA__Vehicle_PurchaseDate__c,
					VRNA__Vehicle_ManufacturersName__c,
					IsDeleted,
					CreatedDate,
					VRNA__Vehicle_ProducerIdentifier__c
            FROM VRNA__PL_Vehicle__c
            WHERE Id IN :vehicleIds
        ];
    }

    /**
     * @description Map vehicles back to their policies.
     * @param policyToVehicleIds Map of Policy IDs to Vehicle IDs
     * @param vehicles List of Vehicle records
     * @return Map of Policy IDs to lists of vehicles
     */
    private static Map<Id, List<VRNA__PL_Vehicle__c>> mapVehiclesToPolicies(
        Map<Id, Set<Id>> policyToVehicleIds,
        List<VRNA__PL_Vehicle__c> vehicles
    ) {
        Map<Id, List<VRNA__PL_Vehicle__c>> result = new Map<Id, List<VRNA__PL_Vehicle__c>>();
        if (policyToVehicleIds.isEmpty() || vehicles.isEmpty()) {
            return result;
        }
        // Step 1: Create a lookup map for O(1) vehicle retrieval
        Map<Id, VRNA__PL_Vehicle__c> vehicleMap = new Map<Id, VRNA__PL_Vehicle__c>(vehicles);
        // Step 2: Loop through each policy and its vehicle IDs
        for (Id policyId : policyToVehicleIds.keySet()) {
            Set<Id> vehicleIds = policyToVehicleIds.get(policyId);
            if (vehicleIds == null || vehicleIds.isEmpty()) {
                continue;
            }
            List<VRNA__PL_Vehicle__c> policyVehicles = new List<VRNA__PL_Vehicle__c>();
            for (Id vehicleId : vehicleIds) {
                VRNA__PL_Vehicle__c vehicle = vehicleMap.get(vehicleId);
                if (vehicle != null) {
                    policyVehicles.add(vehicle);
                }
            }
            if (!policyVehicles.isEmpty()) {
                result.put(policyId, policyVehicles);
            }
        }
        return result;
    }
}
