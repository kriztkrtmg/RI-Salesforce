    
/**
 * @description Service for fetching schedules linked to policies. */
public with sharing class RI_ScheduleQueryService {

    /**
	 * @description Retrieves a mapping of Policy IDs to related Schedule IDs.
	 *
	 * This method queries the `VRNA__Policy_PL_Schedule_Item_Junction__c` junction object to find all
	 * `VRNA__PL_Schedule__c` entries associated with each `VRNA__Policy__c` in the given set of policy IDs.
	 * The result is returned as a map where each Policy ID maps to a set of corresponding Schedule IDs.
	 *
	 * @param policyIds A set of Policy IDs (`VRNA__Policy__c`) for which schedule associations are to be retrieved.
	 * @return A map with Policy IDs as keys and sets of associated Schedule IDs as values.
	 */
	public static Map<Id, Set<Id>> getPolicyToScheduleIds(Set<Id> policyIds) {
		Logger.info('Fetching schedule IDs for policies: ' + policyIds);

		Map<Id, Set<Id>> policyToScheduleIds = new Map<Id, Set<Id>>();

		if (!Schema.sObjectType.VRNA__Policy_PL_Schedule_Item_Junction__c.isAccessible()) {
			return policyToScheduleIds;
		}
		for (VRNA__Policy_PL_Schedule_Item_Junction__c junction : [
			SELECT VRNA__Policy__c, VRNA__PL_Schedule__c
			FROM VRNA__Policy_PL_Schedule_Item_Junction__c
			WHERE VRNA__Policy__c IN :policyIds
		]) {
			if (junction.VRNA__Policy__c != null && junction.VRNA__PL_Schedule__c != null) {
				if (!policyToScheduleIds.containsKey(junction.VRNA__Policy__c)) {
					policyToScheduleIds.put(junction.VRNA__Policy__c, new Set<Id>());
				}
				policyToScheduleIds.get(junction.VRNA__Policy__c).add(junction.VRNA__PL_Schedule__c);
			}
		}

		Logger.info('Mapped policy to schedule IDs: ' + policyToScheduleIds);

		return policyToScheduleIds;
	}

	/**
	 * @description Retrieves the list of schedules associated with the given set of policy Ids.
	 *
	 * @param policyToScheduleIds - A map of policy Ids to their associated schedule Ids.
	 * @return Map<Id, List<VRNA__PL_Schedule__c>> - A map of policy Ids to their associated schedules.
	 */
	public static Map<Id, List<VRNA__PL_Schedule__c>> getPolicyToSchedules(Map<Id, Set<Id>> policyToScheduleIds) {
		Set<Id> allScheduleIds = new Set<Id>();
		for (Set<Id> ids : policyToScheduleIds.values()) {
			allScheduleIds.addAll(ids);
		}

		Map<Id, List<VRNA__PL_Schedule__c>> policyToSchedules = new Map<Id, List<VRNA__PL_Schedule__c>>();

		if (allScheduleIds.isEmpty()) {
			return policyToSchedules;
		}
		if (!Schema.sObjectType.VRNA__PL_Schedule__c.isAccessible()) {
			return policyToSchedules;
		}
		List<VRNA__PL_Schedule__c> allSchedules = [
			SELECT
				Id,
				VRNA__Full_Name__c,
				VRNA__Reference_Loan__c,
				VRNA__Additional_Insured__c,
				VRNA__Breach_of_Warranty__c,
				VRNA__Co_Owner__c,
				VRNA__Employee_As_Lessor__c,
				VRNA__Leaseback_Owner__c,
				VRNA__Lender_s_Loss_Payable_One__c,
				VRNA__Lienholder__c,
				VRNA__Loss_Payee__c,
				VRNA__Mortgagee__c,
				VRNA__Owner__c,
				VRNA__Registrant__c,
				VRNA__Trustee__c,
				VRNA__Other_Additional_Interest__c,
				VRNA__Address_Line_1__c,
				VRNA__City__c,
				VRNA__State__c,
				VRNA__Zip_Code__c,
				VRNA__Location_ProducerIdentifier__c,
				VRNA__Location_PhysicalAddress_LineOne__c,
				VRNA__Location_PhysicalAddress_CityName__c,
				VRNA__Location_PhysicalAddress_StateOrProvince__c,
				VRNA__Location_PhysicalAddress_PostalCode__c,
				VRNA__Location_PhysicalAddress_CountyName__c,
				RecordType.Name,
				VRNA__Vehicle__c,
				VRNA__Driver_AccidentPreventionCourseDate__c,
				VRNA__Driver_BirthDate__c,
				VRNA__Driver_DistantStudentIndicator__c,
				VRNA__Driver_DriverTrainingCreditIndicator__c,
				VRNA__Driver_GenderCode__c,
				VRNA__Driver_GivenName__c,
				VRNA__Driver_GoodDriverIndicator__c,
				VRNA__Driver_GoodStudentIndicator__c,
				VRNA__Driver_LicenseNumberIdentifier__c,
				VRNA__Driver_LicensedDate__c,
				VRNA__Driver_LicensedStateOrProvinceCode__c,
				VRNA__Driver_MatureDriverIndicator__c,
				VRNA__Driver_Occupation__c,
				VRNA__Driver_OtherGivenNameInitial__c,
				VRNA__Driver_ProducerIdentifier__c,
				VRNA__Driver_RelationshipCode__c,
				VRNA__Driver_Surname__c,
				VRNA__FormEndorsement_LocationProducerIdent__c,
				VRNA__FormEndorsement_VehicleProducerIdent__c,
				VRNA__FormEndorsement_FormDate__c,
				VRNA__FormEndorsement_FormName__c
			FROM VRNA__PL_Schedule__c
			WHERE Id IN :allScheduleIds
		];
		Logger.info('Found ' + allSchedules.size() + ' schedule records');

		Map<Id, VRNA__PL_Schedule__c> scheduleById = new Map<Id, VRNA__PL_Schedule__c>();
		for (VRNA__PL_Schedule__c sched : allSchedules) {
			scheduleById.put(sched.Id, sched);
		}
		for (Id policyId : policyToScheduleIds.keySet()) {
			List<VRNA__PL_Schedule__c> policySchedules = new List<VRNA__PL_Schedule__c>();
			
			for (Id schedId : policyToScheduleIds.get(policyId)) {
				VRNA__PL_Schedule__c sched = scheduleById.get(schedId);
				if (sched != null) {
					policySchedules.add(sched);
				}
			}
			if (!policySchedules.isEmpty()) {
				policyToSchedules.put(policyId, policySchedules);
			}
		}

		return policyToSchedules;
	}
}