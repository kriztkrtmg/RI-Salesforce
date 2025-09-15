/**
 * @author: Davleen Kaur
 * @date: 2025-01-27
 * @description This class is used to process coverage gap analysis for policies in batches.
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public class RI_CoverageGapScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable, Database.AllowsCallouts {
	private Set<Id> policyIds;
	public static final String ERROR_MESSAGE = 'Coverage gap analysis API settings not configured';

	/**
	 * @description Constructor to accept a Set of Policy Ids
	 * @param policyIds Set of VRNA__Policy__c Ids to include in the batch processing
	 */
	public RI_CoverageGapScheduler(Set<Id> policyIds) {
		this.policyIds = policyIds;
	}

	/**
	 * @description Start method to fetch the policy details
	 * @param batchableContext - The context of the batch execution.
	 * @return Database.QueryLocator - The query locator for the policy details.
	 */
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		Logger.info('Coverage Gap Analysis Batch Start Method Invoked');
		if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
			return null;
		}
		return Database.getQueryLocator(
			[
				SELECT
					Id,
					CCV_Policy__c,
					VRNA__Account__c,
					VRNA__Status__c,
					VRNA__Policy_Number__c,
					VRNA__Account__r.VRNA__First_Name__c,
					VRNA__Account__r.VRNA__Last_Name__c,
					VRNA__Account__r.BillingStreet,
					VRNA__Account__r.BillingCity,
					VRNA__Account__r.BillingState,
					VRNA__Account__r.BillingPostalCode,
					Name,
					VRNA__Account__r.Name,
					VRNA__Department__c,
					VRNA__Policy_Type__c,
					VRNA__Effective_Date__c,
					VRNA__Expiration_Date__c,
					VRNA__Account__r.ShippingStreet,
					VRNA__Account__r.ShippingCity,
					VRNA__Account__r.ShippingState,
					VRNA__Account__r.ShippingPostalCode,
					Pay_Mode__c,
					Payment_Type__c,
					VRNA__Billing_Frequency__c,
					VRNA__Billing_Type__c,
					VRNA__Target_Premium__c,
					Owner.Name,
					VRNA__Primary_Producer__r.Name,
					VRNA__Primary_Producer__r.Email,
					VRNA__Primary_Producer__r.Phone,
					VRNA__Account_Manager__r.Name,
					VRNA__Account_Manager__r.Email,
					VRNA__Account_Manager__r.Phone,
					VRNA__Account_Manager__r.IsActive,
					VRNA__Cancellation_Reason__c,
					VRNA__Cancellation_Date__c,
					VRNA__Billing_Company__r.Name,
					VRNA__Billing_Company__r.BillingStreet,
					VRNA__Billing_Company__r.BillingCity,
					VRNA__Billing_Company__r.BillingState,
					VRNA__Billing_Company__r.BillingPostalCode,
					VRNA__Billing_Company__r.ShippingStreet,
					VRNA__Billing_Company__r.ShippingCity,
					VRNA__Billing_Company__r.ShippingState,
					VRNA__Billing_Company__r.ShippingPostalCode,
					VRNA__Billing_Company__r.Mailing_Address__Street__s,
					VRNA__Billing_Company__r.Mailing_Address__PostalCode__s,
					VRNA__Billing_Company__r.Mailing_Address__StateCode__s,
					VRNA__Billing_Company__r.Mailing_Address__City__s,
					VRNA__Billing_Company__r.Payment_Link__c,
					RecordType.Name,
					RecordType.DeveloperName,
					Policy_Term__c,
					VRNA__Issuing_Carrier__r.Name,
					VRNA__Address_1__c,
					VRNA__Address_2__c,
					VRNA__City__c,
					VRNA__State_txt__c,
					VRNA__Postal_Code__c,
					VRNA__Annualized_Premium__c,
					Customer_Service_Representative__r.Name,
					Customer_Service_Representative__r.IsActive
				FROM VRNA__Policy__c
				WHERE Id IN :policyIds
			]
		);
	}

	/**
	 * @description Executes the batch process. This method will be called after fetching the data in the start method.
	 *
	 * @param bc - The context of the batch execution.
	 * @param policyList - The list of policies to be processed.
	 */
	public void execute(Database.BatchableContext bc, List<SObject> policyList) {
		Logger.info('Executing coverage gap analysis batch for ' + policyList.size() + ' policies');
		Map<Id, String> coverageRequestBodies = getCoverageDetailsByPolicies((List<VRNA__Policy__c>) policyList);

		if (coverageRequestBodies.size() > 0) {
			performCallouts(coverageRequestBodies);
		}
	}

	/**
	 * @description Generates the coverage gap analysis request bodies for the given policies.
	 * @param policies - The list of policies to generate the request bodies for.
	 * @return Map<Id, String> - The map of policy Ids to their corresponding request bodies.
	 */
	public static Map<Id, String> getCoverageDetailsByPolicies(List<VRNA__Policy__c> policies) {
		Logger.info('Generating coverage gap analysis request bodies for: ' + policies.size() + ' policies');

		Map<Id, RI_PolicyDetailsResponse> responseMap = initializeResponseMap(policies);
		Logger.info('Initialized response map with ' + responseMap.size() + ' entries');

		Set<Id> policyIds = new Set<Id>();
		Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>();

		for (VRNA__Policy__c policy : policies) {
			policyIds.add(policy.Id);
			policyMap.put(policy.Id, policy);
		}
        Map<Id, Set<Id>> policyToScheduleIds = getPolicyToScheduleIds(policyIds);

		Map<Id, List<VRNA__PL_Schedule__c>> policyToSchedules = getPolicyToSchedules(policyToScheduleIds);
		Logger.info('Retrieved schedules: ' + policyToSchedules.size());

		Map<Id, List<VRNA__PL_Vehicle__c>> policyToVehicles = getPolicyToVehicles(policyIds);
		Logger.info('Retrieved vehicles: ' + policyToVehicles.size());

		Map<Id, List<VRNA__PL_Coverage_Options__c>> policyToCoverages = getPolicyToCoverages(policyIds);
		Logger.info('Retrieved coverages: ' + policyToCoverages.size());


		Map<Id, Property__c> policyToProperty = getPolicyToProperty(policyIds);
		Logger.info('Retrieved property: ' + policyToProperty.size());

		Map<Id, String> requestBody = getRequestBody(
			responseMap,
            policyToSchedules,
			policyToCoverages,
			policyToVehicles,
			policyToProperty
		);
		Logger.info('Coverage gap analysis request bodies updated');

		return requestBody;
	}

	/**
	 * @description Initializes a map of policy Ids to their respective response objects.
	 *
	 * @param policies - The list of policies to initialize the response map for.
	 * @return Map<Id, RI_PolicyDetailsResponse> - A map of policy Ids to their corresponding response objects.
	 */
	private static Map<Id, RI_PolicyDetailsResponse> initializeResponseMap(List<VRNA__Policy__c> policies) {
		Logger.info('Initializing response map');

		Map<Id, RI_PolicyDetailsResponse> responseMap = new Map<Id, RI_PolicyDetailsResponse>();
		for (VRNA__Policy__c policy : policies) {
			RI_PolicyDetailsResponse response = new RI_PolicyDetailsResponse();
			response.policy = policy;
			responseMap.put(policy.Id, response);
		}
		return responseMap;
	}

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
	private static Map<Id, Set<Id>> getPolicyToScheduleIds(Set<Id> policyIds) {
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
			if (junction.VRNA__PL_Schedule__c != null) {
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
	private static Map<Id, List<VRNA__PL_Schedule__c>> getPolicyToSchedules(Map<Id, Set<Id>> policyToScheduleIds) {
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

		for (VRNA__PL_Schedule__c sched : allSchedules) {
			for (Id policyId : policyToScheduleIds.keySet()) {
				if (policyToScheduleIds.get(policyId).contains(sched.Id)) {
					if (!policyToSchedules.containsKey(policyId)) {
						policyToSchedules.put(policyId, new List<VRNA__PL_Schedule__c>());
					}
					policyToSchedules.get(policyId).add(sched);
				}
			}
		}

		return policyToSchedules;
	}

	/**
	 * @description Retrieves the list of coverage options for each policy based on the given set of policy IDs.
	 *
	 * This method queries the VRNA__PL_Coverage_Options__c object and organizes the results into a map,
	 * where the key is the policy ID and the value is a list of associated coverage option records.
	 *
	 * @param policyIds Set of Policy record IDs (VRNA__Policy__c) for which to fetch coverage options.
	 * @return A map with Policy IDs as keys and lists of VRNA__PL_Coverage_Options__c records as values.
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
	 * @description Retrieves a map of policy IDs to their associated vehicle records.
	 *
	 * This method performs a two-step query process:
	 * 1. It fetches all VRNA__PL_Vehicle_Junction__c records that link policies to vehicles.
	 * 2. It fetches all vehicle records using the collected vehicle IDs.
	 *
	 * The result is organized into a map where each policy ID is associated with
	 * a list of related VRNA__PL_Vehicle__c records.
	 *
	 * @param policyIds A set of policy record IDs (VRNA__Policy__c) for which to fetch vehicles.
	 * @return A map of policy IDs to lists of VRNA__PL_Vehicle__c records.
	 */
	private static Map<Id, List<VRNA__PL_Vehicle__c>> getPolicyToVehicles(Set<Id> policyIds) {
		Map<Id, List<VRNA__PL_Vehicle__c>> policyToVehicles = new Map<Id, List<VRNA__PL_Vehicle__c>>();
		if (!Schema.sObjectType.VRNA__PL_Vehicle_Junction__c.isAccessible()) {
			return policyToVehicles;
		}
		List<VRNA__PL_Vehicle_Junction__c> junctionRecords = [
			SELECT VRNA__PL_Vehicle__c, VRNA__Policy__c
			FROM VRNA__PL_Vehicle_Junction__c
			WHERE VRNA__Policy__c IN :policyIds
		];

		Map<Id, Set<Id>> policyToVehicleIds = new Map<Id, Set<Id>>();
		Set<Id> vehicleIds = new Set<Id>();

		for (VRNA__PL_Vehicle_Junction__c junction : junctionRecords) {
			if (junction.VRNA__Policy__c != null && junction.VRNA__PL_Vehicle__c != null) {
				vehicleIds.add(junction.VRNA__PL_Vehicle__c);
				if (!policyToVehicleIds.containsKey(junction.VRNA__Policy__c)) {
					policyToVehicleIds.put(junction.VRNA__Policy__c, new Set<Id>());
				}
				policyToVehicleIds.get(junction.VRNA__Policy__c).add(junction.VRNA__PL_Vehicle__c);
			}
		}

		// Query all vehicle records by collected vehicle IDs
		List<VRNA__PL_Vehicle__c> allVehicles = new List<VRNA__PL_Vehicle__c>();
		if (!vehicleIds.isEmpty()) {
			if (!Schema.sObjectType.VRNA__PL_Vehicle__c.isAccessible()) {
				return policyToVehicles;
			}
			allVehicles = [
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

		// Map vehicles to their policies
		for (VRNA__PL_Vehicle__c vehicle : allVehicles) {
			for (Id policyId : policyToVehicleIds.keySet()) {
				if (policyToVehicleIds.get(policyId).contains(vehicle.Id)) {
					if (!policyToVehicles.containsKey(policyId)) {
						policyToVehicles.put(policyId, new List<VRNA__PL_Vehicle__c>());
					}
					policyToVehicles.get(policyId).add(vehicle);
				}
			}
		}

		return policyToVehicles;
	}
	 /**
	 * @description Maps a list of vehicle records to a list of DTOs (Data Transfer Objects).
	 *
	 * This method transforms each VRNA__PL_Vehicle__c record into a simplified map structure
	 * containing key vehicle attributes such as VIN, year, make, model, coverages, and deductibles.
	 * The resulting list of maps can be easily serialized for API requests or other data transfer needs.
	 *
	 * @param vehicles A list of VRNA__PL_Vehicle__c records to be mapped.
	 * @return A list of maps, each representing a vehicle with selected attributes.
	 */
	private static List<Map<String,Object>> mapVehiclesToDto(List<VRNA__PL_Vehicle__c> vehicles, List<VRNA__PL_Coverage_Options__c> coverages) {
    List<Map<String,Object>> listOut = new List<Map<String,Object>>();
	if (vehicles == null || vehicles.isEmpty()) {
		return listOut;
	}
    
    // Extract policy-level coverages by looping through all coverage records
    Map<String,Object> policyCoverages = new Map<String,Object>();
    if (coverages != null && !coverages.isEmpty()) {
        for (VRNA__PL_Coverage_Options__c coverage : coverages) {
            // Bodily Injury Liability (policy-level, applied to each vehicle)
            if (coverage.VRNA__Bodily_Injury_Liability_Each_Person__c != null && coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c != null) {
                policyCoverages.put('Bodily Injury Liability', coverage.VRNA__Bodily_Injury_Liability_Each_Person__c + '/' + coverage.VRNA__Bodily_Injury_Liability_Each_Accident__c);
            }
            
            // Property Damage Liability (policy-level, applied to each vehicle)
            if (coverage.VRNA__Property_Damage_Liability__c != null) {
                policyCoverages.put('Property Damage Liability', coverage.VRNA__Property_Damage_Liability__c);
            }
            
            // Uninsured Motorist (policy-level, applied to each vehicle)
            if (coverage.VRNA__Uninsured_Underinsured_Motorists_BI__c != null) {
                policyCoverages.put('Uninsured Motorist', coverage.VRNA__Uninsured_Underinsured_Motorists_BI__c);
            }
            
            // Underinsured Motorist (policy-level, applied to each vehicle)
            if (coverage.VRNA__Underinsured_Motorist_BI_Combined_Single__c != null) {
                policyCoverages.put('Underinsured Motorist', coverage.VRNA__Underinsured_Motorist_BI_Combined_Single__c);
            }
        }
    }
    
    for (VRNA__PL_Vehicle__c v : vehicles) {
        Map<String,Object> m = new Map<String,Object>();
        m.put('vin', v.VRNA__Vehicle_VINIdentifier__c);
        m.put('year', v.VRNA__Vehicle_ModelYear__c);
        m.put('make', v.VRNA__Vehicle_ManufacturersName__c);
        m.put('model', v.VRNA__Vehicle_ModelName__c);
        
        // All coverages (policy-level applied to each vehicle + vehicle-specific)
        Map<String,Object> vehicleCoverages = new Map<String,Object>();
        vehicleCoverages.putAll(policyCoverages);
        
        m.put('coverages', vehicleCoverages);
        
        // Vehicle-specific deductibles
        Map<String,Object> deductibles = new Map<String,Object>();
        if (v.VRNA__Vehicle_Collision_DeductibleAmount__c != null) {
            deductibles.put('Collision', v.VRNA__Vehicle_Collision_DeductibleAmount__c);
        }
        if (v.VRNA__Vehicle_Comprehensive_DeductibleAmount__c != null) {
            deductibles.put('Comprehensive', v.VRNA__Vehicle_Comprehensive_DeductibleAmount__c);
        }
        m.put('deductibles', deductibles);
        
        listOut.add(m);
    }
    return listOut;
}
	/**
	 * @description Maps a list of driver schedule records to a list of DTOs (Data Transfer Objects).
	 *
	 * This method transforms each VRNA__PL_Schedule__c record representing a driver into a simplified map structure
	 * containing key driver attributes such as name, age, license number, licensed state, and license issue date.
	 * The resulting list of maps can be easily serialized for API requests or other data transfer needs.
	 *
	 * @param schedules A list of VRNA__PL_Schedule__c records to be mapped.
	 * @return A list of maps, each representing a driver with selected attributes.
	 */

    private static List<Map<String,Object>> mapDriversToDto(List<VRNA__PL_Schedule__c> schedules) {
        List<Map<String,Object>> drivers = new List<Map<String,Object>>();
		if (schedules == null || schedules.isEmpty()) {
			return drivers;
		}
        for (VRNA__PL_Schedule__c s : schedules) {
            if (s.RecordType.Name == 'PL Drivers') {
                Map<String,Object> m = new Map<String,Object>();
                String firstName = s.VRNA__Driver_GivenName__c != null ? s.VRNA__Driver_GivenName__c : '';
                String lastName  = s.VRNA__Driver_Surname__c     != null ? s.VRNA__Driver_Surname__c     : '';
                m.put('name', (firstName + ' ' + lastName).trim());
                if (s.VRNA__Driver_BirthDate__c != null) {
                    Integer age = Date.today().year() - s.VRNA__Driver_BirthDate__c.year();
                    m.put('age', String.valueOf(age));
                }
                m.put('licenseNumber', s.VRNA__Driver_LicenseNumberIdentifier__c);
                m.put('licensedState', s.VRNA__Driver_LicensedStateOrProvinceCode__c);
                m.put('licenseIssueDate', s.VRNA__Driver_LicensedDate__c != null ? String.valueOf(s.VRNA__Driver_LicensedDate__c) : null);
                drivers.add(m);
            }
        }
        return drivers;
    }


/**
 * @description Retrieves a mapping of Policy Ids to their related Property records
 *              by matching policy address fields to property address fields.
 *
 * @param policyIds A set of Policy Ids (VRNA__Policy__c) for which property details need to be retrieved.
 * @return A map with Policy Ids as keys and corresponding Property__c records as values.
 */
private static Map<Id, Property__c> getPolicyToProperty(Set<Id> policyIds) {
    Map<Id, Property__c> policyToProperty = new Map<Id, Property__c>();
    Logger.info('Fetching property details for policies: ' + policyIds);

    if (!Schema.sObjectType.Property__c.isAccessible()) {
        return policyToProperty;
    }

    // Step 1: Query the policies 
    List<VRNA__Policy__c> policies = [
        SELECT Id, VRNA__Account__c,
               VRNA__Address_1__c, VRNA__City__c, VRNA__State_txt__c, VRNA__Postal_Code__c
        FROM VRNA__Policy__c
        WHERE Id IN :policyIds
    ];

    // Step 2: Build a key (address composite) for each policy
    Map<String, Id> policyKeyMap = new Map<String, Id>();
    Set<Id> accountIds = new Set<Id>();

    for (VRNA__Policy__c p : policies) {
        accountIds.add(p.VRNA__Account__c);

        String key =
            (p.VRNA__Address_1__c != null ? p.VRNA__Address_1__c.trim().toLowerCase() : '') + '|' +
            (p.VRNA__City__c != null ? p.VRNA__City__c.trim().toLowerCase() : '') + '|' +
            (p.VRNA__State_txt__c != null ? p.VRNA__State_txt__c.trim().toLowerCase() : '') + '|' +
            (p.VRNA__Postal_Code__c != null ? p.VRNA__Postal_Code__c.trim().toLowerCase() : '');
        policyKeyMap.put(key, p.Id);
    }

    if (accountIds.isEmpty()) {
        Logger.info('No accounts found for the given policies');
        return policyToProperty;
    }

    // Step 3: Query all properties for those accounts
    List<Property__c> properties = [
        SELECT Id, Account__c,
               Property_Street__c, Property_City__c, Property_State__c, Property_Postal_Code__c,
               Year_Built__c
        FROM Property__c
        WHERE Account__c IN :accountIds
    ];
    Logger.info('Found ' + properties.size() + ' property records');

    // Step 4: Build key for property and match with policy key
    for (Property__c prop : properties) {
        String key =
            (prop.Property_Street__c != null ? prop.Property_Street__c.trim().toLowerCase() : '') + '|' +
            (prop.Property_City__c != null ? prop.Property_City__c.trim().toLowerCase() : '') + '|' +
            (prop.Property_State__c != null ? prop.Property_State__c.trim().toLowerCase() : '') + '|' +
            (prop.Property_Postal_Code__c != null ? prop.Property_Postal_Code__c.trim().toLowerCase() : '');

        if (policyKeyMap.containsKey(key)) {
            Id policyId = policyKeyMap.get(key);
            policyToProperty.put(policyId, prop);
        }
    }

    return policyToProperty;
}

/**
 * @description Retrieves related policy types for a given Homeowners policy.
 *
 * This method checks if the provided policy is of type 'Homeowners'. If so, it queries for other active policies
 * on the same account that are of specific related types (Earthquake, Excess Flood, Flood, Wind Policies).
 * It returns a map where the keys are the names of these related policy types and the values are set to "included".
 *
 * @param policy The Homeowners policy record (VRNA__Policy__c) to check for related policies.
 * @return A map with related policy type names as keys and "included" as values.
 */
private static Map<String, Object> getRelatedPolicyTypes(VRNA__Policy__c policy) {
    Map<String, Object> relatedPolicyTypes = new Map<String, Object>();
    
    // Step 1: Check if policy is Homeowners
    if (policy.VRNA__Policy_Type__c != 'Homeowners') {
        return relatedPolicyTypes;
    }
    
    // Step 2: Define the related policy types to check for
    Set<String> relatedPolicyTypesToCheck = new Set<String>{
        'Earthquake',
        'Excess Flood', 
        'Flood',
        'Wind Policies'
    };
    
    // Step 3: Query for other policies on the same account with related policy types
    List<VRNA__Policy__c> relatedPolicies = [
        SELECT VRNA__Policy_Type__c
        FROM VRNA__Policy__c
        WHERE VRNA__Account__c = :policy.VRNA__Account__c
        AND VRNA__Policy_Type__c IN :relatedPolicyTypesToCheck
        AND Id != :policy.Id
    ];
    
    // Step 4: Map policy type names with "included" value
    for (VRNA__Policy__c relatedPolicy : relatedPolicies) {
        relatedPolicyTypes.put(relatedPolicy.VRNA__Policy_Type__c, 'included');
    }
    
    return relatedPolicyTypes;
}

	/**
	 * @description Updates the policy details in the response map with coverages and 
	 *
	 * @param responseMap The map of policy Ids to their respective response objects.
	 * @param policyToCoverages The map of policy Ids to their associated coverage options.
     * @param policyToSchedules The map of policy Ids to their associated schedules.
	 * @param policyToProperty The map of policy Ids to their associated property details.
	 * @return Map<Id, String> - The map of policy Ids to their corresponding request bodies.
	 */
	private static Map<Id, String> getRequestBody(
		Map<Id, RI_PolicyDetailsResponse> responseMap,
        Map<Id, List<VRNA__PL_Schedule__c>> policyToSchedules,
		Map<Id, List<VRNA__PL_Coverage_Options__c>> policyToCoverages,
		 Map<Id, List<VRNA__PL_Vehicle__c>> policyToVehicles,
		Map<Id, Property__c> policyToProperty
	) {
		Map<Id, String> requestBody = new Map<Id, String>();
		for (Id policyId : responseMap.keySet()) {
			RI_PolicyDetailsResponse response = responseMap.get(policyId);
            if (policyToSchedules.containsKey(policyId)) {
				response.schedules = policyToSchedules.get(policyId);
			}
			if (policyToCoverages.containsKey(policyId)) {
				response.coverages = policyToCoverages.get(policyId);
			}
			if (policyToProperty.containsKey(policyId)) {
				response.properties = new List<Property__c>{ policyToProperty.get(policyId) };
			}
			if (policyToVehicles.containsKey(policyId)) {
				response.vehicles = policyToVehicles.get(policyId);
			}
			response.relatedPolicyTypes = getRelatedPolicyTypes(response.policy);
			requestBody.put(policyId, mapToCoverageJson(response));
		}
		return requestBody;
	}

	/**
	 * @description Converts an RI_PolicyDetailsResponse object into a normalised JSON string
	 * containing detailed policy information for coverage gap analysis.
	 *
	 * @param details The RI_PolicyDetailsResponse object containing policy and coverage data
	 * @return A serialized JSON string containing structured coverage data
	 */
	private static String mapToCoverageJson(RI_PolicyDetailsResponse details) {
		Map<String, Object> requestBody = new Map<String, Object>();

		VRNA__Policy__c p = details.policy;
  
		// Map to PolicyAnalysisRequest structure
		requestBody.put('carrierName', p.VRNA__Issuing_Carrier__r.Name != null ? p.VRNA__Issuing_Carrier__r.Name : 'None');
		requestBody.put('policyNumber', p.VRNA__Policy_Number__c != null ? p.VRNA__Policy_Number__c : 'None');
		requestBody.put('policyType', p.VRNA__Policy_Type__c != null ? p.VRNA__Policy_Type__c : 'None');
		requestBody.put('namedInsured', p.VRNA__Account__r.Name != null ? p.VRNA__Account__r.Name : 'None');
		requestBody.put('policyStartDate', p.VRNA__Effective_Date__c != null ? String.valueOf(p.VRNA__Effective_Date__c) : 'None');
		requestBody.put('policyExpirationDate', p.VRNA__Expiration_Date__c != null ? String.valueOf(p.VRNA__Expiration_Date__c) : 'None');
		
		// Mailing address (single line)
		String mailingAddress = '';
		if (p.VRNA__Account__r.ShippingStreet != null) mailingAddress += p.VRNA__Account__r.ShippingStreet + ' ';
		if (p.VRNA__Account__r.ShippingCity != null) mailingAddress += p.VRNA__Account__r.ShippingCity + ' ';
		if (p.VRNA__Account__r.ShippingState != null) mailingAddress += p.VRNA__Account__r.ShippingState + ' ';
		if (p.VRNA__Account__r.ShippingPostalCode != null) mailingAddress += p.VRNA__Account__r.ShippingPostalCode;
		requestBody.put('mailingAddress', mailingAddress.trim() != '' ? mailingAddress.trim() : 'None');
		
		// Property location (using policy address fields)
		String propertyLocation = '';
		if (p.VRNA__Address_1__c != null) propertyLocation += p.VRNA__Address_1__c + ' ';
		if (p.VRNA__Address_2__c != null) propertyLocation += p.VRNA__Address_2__c + ' ';
		if (p.VRNA__City__c != null) propertyLocation += p.VRNA__City__c + ' ';
		if (p.VRNA__State_txt__c != null) propertyLocation += p.VRNA__State_txt__c + ' ';
		if (p.VRNA__Postal_Code__c != null) propertyLocation += p.VRNA__Postal_Code__c;
		
		// Property details 
		requestBody.put(
			'propertyDetails',
			mapPropertyDetailsToDto(details.properties != null && !details.properties.isEmpty() ? details.properties[0] : null, details.coverages)
		);
		
		// Map coverages to the DTO structure
		requestBody.put('coverages', mapCoveragesToDto(details.coverages,details.relatedPolicyTypes));
		
		// Map premiums
		Map<String, Object> premiums = new Map<String, Object>();
		if (p.VRNA__Annualized_Premium__c != null) {
			premiums.put('annualPremium', p.VRNA__Annualized_Premium__c);
		}
		requestBody.put('premiums', premiums);
		
		// Deductibles
		requestBody.put('deductibles', mapDeductiblesToDto(details.coverages));

		// Drivers (from schedules)
		requestBody.put('drivers', mapDriversToDto(details.schedules));

		// Vehicles (from vehicle junctions)
		requestBody.put('vehicles', mapVehiclesToDto(details.vehicles, details.coverages));
		
		return JSON.serialize(requestBody);
	}

	/**
	 * @description Maps coverage options to the DTO structure for coverages.
	 * This method maps coverage fields that actually exist in the Salesforce org.
	 * Focuses on fields that support the coverage gap analysis rules.
	 * 
	 * @param coverages List of coverage option records
	 * @return Map<String, Object> Coverage data mapped to DTO structure
	 */
	private static Map<String, Object> mapCoveragesToDto(List<VRNA__PL_Coverage_Options__c> coverages, Map<String, Object> relatedPolicyTypes) {
		Map<String, Object> coverageMap = new Map<String, Object>();
		
		if (coverages == null || coverages.isEmpty()) {
			return coverageMap;
		}
		
		for (VRNA__PL_Coverage_Options__c coverage : coverages) {
		
			
			// Coverage A - 
			if (coverage.VRNA__Dwelling_LimitAmount__c != null) {
				coverageMap.put('dwelling', coverage.VRNA__Dwelling_LimitAmount__c);
				coverageMap.put('Coverage A', coverage.VRNA__Dwelling_LimitAmount__c);
			}
			
			// Coverage D - Loss of Use
			if (coverage.VRNA__LossOfUse_LimitAmount__c != null) {
				coverageMap.put('lossOfUse', coverage.VRNA__LossOfUse_LimitAmount__c);
				coverageMap.put('Coverage D', coverage.VRNA__LossOfUse_LimitAmount__c);
			}
			
			
			// Medical Expenses (Coverage F)
			if (coverage.VRNA__Medical_Expenses_Each_Person__c != null) {
				coverageMap.put('medicalExpenses', coverage.VRNA__Medical_Expenses_Each_Person__c);
				coverageMap.put('Medical Payments', coverage.VRNA__Medical_Expenses_Each_Person__c);
				coverageMap.put('MedPay', coverage.VRNA__Medical_Expenses_Each_Person__c);
			}
			
			if (coverage.VRNA__Homeowners_Coverages__c != null) {
				coverageMap.put('homeownersCoverages', coverage.VRNA__Homeowners_Coverages__c);
			}

			
		}
		// ADD RELATED POLICY TYPES TO COVERAGES
		if (relatedPolicyTypes != null && !relatedPolicyTypes.isEmpty()) {
				coverageMap.putAll(relatedPolicyTypes);
		}
		return coverageMap;
	}
	
	/**
	 * @description Maps coverage options to the DTO structure for deductibles.
	 * 
	 * @param coverages List of coverage option records
	 * @return Map<String, Object> Deductible data mapped to DTO structure
	 */
	private static Map<String, Object> mapDeductiblesToDto(List<VRNA__PL_Coverage_Options__c> coverages) {
		Map<String, Object> deductibleMap = new Map<String, Object>();
		
		if (coverages == null || coverages.isEmpty()) {
			return deductibleMap;
		}
		
		 for (VRNA__PL_Coverage_Options__c coverage : coverages) {
		
		
			// Map key deductible fields to DTO structure
			if (coverage.VRNA__Base_Deductible__c != null) {
				deductibleMap.put('baseDeductible', coverage.VRNA__Base_Deductible__c);
			}
			
			if (coverage.VRNA__Annual_Hurricane_Deductible__c != null) {
				deductibleMap.put('hurricaneDeductible', coverage.VRNA__Annual_Hurricane_Deductible__c);
			}
	}
		
		return deductibleMap;
	}
	

	/**
	 * @description Maps property records to the DTO structure for property details.
	 * This method extracts property details for the DTO.
	 * 
	 * @param property   The Property__c record associated with the policy.
     * @param coverages  The list of VRNA__PL_Coverage_Options__c records (used to fetch replacement cost).
     * @return           A list containing a single Map<String, Object> representing property details.
	*/

	private static List<Map<String, Object>> mapPropertyDetailsToDto(
    Property__c property,
    List<VRNA__PL_Coverage_Options__c> coverages)
	{
    List<Map<String, Object>> detailsList = new List<Map<String, Object>>();
    Map<String, Object> propMap = new Map<String, Object>();

    if (property != null) {
        if (property.Year_Built__c != null) {
            propMap.put('builtYear', property.Year_Built__c);
        }
    }

    //  Replacement cost from coverages
    if (coverages != null && !coverages.isEmpty()) {
        for (VRNA__PL_Coverage_Options__c cov : coverages) {
			// Calculate replacement cost value from percentage and dwelling limit
			if (String.isNotBlank(cov.VRNA__Replacement_Cost_Percent__c) && cov.VRNA__Dwelling_LimitAmount__c != null) {
				try {
					// Parse percentage (e.g., "100%" -> 100)
					String percentStr = cov.VRNA__Replacement_Cost_Percent__c.replace('%', '').trim();
					Decimal percentage = Decimal.valueOf(percentStr);
					
					// Formula: (dwellingLimit * percentage) / 100
					Decimal replacementCostValue = (cov.VRNA__Dwelling_LimitAmount__c * percentage) / 100;
					propMap.put('replacementCost', replacementCostValue);
				} catch (Exception e) {
					// If parsing fails, store the original percentage string
					propMap.put('replacementCost', cov.VRNA__Replacement_Cost_Percent__c);
				}
			}
			break;
		}
    }
    if (!propMap.isEmpty()) {
        detailsList.add(propMap);
    }
    return detailsList;
}


	/**
	 * @description Performs coverage gap analysis callouts for the given request bodies.
	 * This method calls the coverage gap analysis API and updates the corresponding policy records
	 * with the retrieved coverage gap analysis responses.
	 *
	 * @param coverageRequestBodies The map of policy Ids to their coverage gap analysis request bodies.
	 */
	public void performCallouts(Map<Id, String> coverageRequestBodies) {
		// Log the request bodies used in the callout
		Logger.info(
			'RI_CoverageGapScheduler: Calling policies with coverage gap analysis request bodies -> ' + coverageRequestBodies.size()
		);

		RI_Kaleidoscope_Creds__c settings = RI_Kaleidoscope_Creds__c.getOrgDefaults();
		if (
			settings == null ||
			String.isBlank(settings.username__c) ||
			String.isBlank(settings.password__c) ||
			String.isBlank(settings.url__c)
		) {
			Logger.error(
				'Missing credentials in RI_Kaleidoscope_Creds__c. username__c=' +
					settings?.username__c +
					', password__c=' +
					settings?.password__c
			);
			throw new AuraHandledException(ERROR_MESSAGE);
		}

		// Call the Kaleidoscope service to fetch coverage gap analysis
		List<RI_CoverageGapResponse.Data> responses = RI_CoverageGapCalloutService.callOut(
			coverageRequestBodies,
			settings
		);
		Logger.info('RI_CoverageGapScheduler: Received ' + responses.size() + ' response(s) from Kaleidoscope.');

		// If we received responses, prepare updates
		if (responses != null && !responses.isEmpty()) {
			List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

			for (RI_CoverageGapResponse.Data response : responses) {
				Logger.info('Processing response for policy_id: ' + response.policy_id);

				// Ensure required fields are populated before updating
				if (String.isNotBlank(response.policy_id)) {
					VRNA__Policy__c policy = new VRNA__Policy__c(
						Id = response.policy_id,
						Coverage_Gap_Analysis_Response__c = JSON.serialize(response)
					);
					policiesToUpdate.add(policy);
					Logger.info('Prepared update for Policy ID: ' + response.policy_id);
				} else {
					Logger.warn(
						'Skipped response due to missing policy_id: ' + JSON.serialize(response)
					);
				}
			}

			// Perform DML update on valid policy records
			if (!policiesToUpdate.isEmpty()) {
				Logger.info('RI_CoverageGapScheduler: Updating ' + policiesToUpdate.size() + ' policy record(s).');
				List<Database.SaveResult> results = Database.update(policiesToUpdate, false);
				handleSaveResults(results);
			} else {
				Logger.info('RI_CoverageGapScheduler: No valid policies to update.');
			}
		} else {
			Logger.warn('RI_CoverageGapScheduler: No responses received from Kaleidoscope.');
		}
		Logger.saveLog();
	}

	/**
	 * @description Handles the save results of the policy updates.
	 * @param results - The list of save results.
	 */
	private void handleSaveResults(List<Database.SaveResult> results) {
		for (Database.SaveResult result : results) {
			if (!result.isSuccess()) {
				Logger.error('RI_CoverageGapScheduler: Failed to save record. Errors: ' + result.getErrors());
			}
		}
	}

	/**
	 * @description Finishes the batch execution.
	 * @param bc - The context of the batch execution.
	 */
	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_CoverageGapScheduler: Finished batch execution.');
		Logger.saveLog();
	}

	/**	
	 * @description Schedulable method to execute the batch.
	 * @param sc - The context of the schedulable execution.
	 */
	public void execute(SchedulableContext sc) {
		Database.executeBatch(this, 100);
	}
}
