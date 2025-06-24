/**
 * @author: @Kishan Ghimire
 * @date: 2025-06-02
 * @description This class is used to process the policy summary for the policies.
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public class RI_PolicySummaryScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable, Database.AllowsCallouts {
    private Set<Id> policyIds;
    public static final String ERROR_MESSAGE = 'Token could not be generated';

    /**
     * @description Constructor to accept a Set of Policy Ids
     * @param policyIds Set of VRNA__Policy__c Ids to include in the batch processing
     */
    public RI_PolicySummaryScheduler(Set<Id> policyIds) {
        this.policyIds = policyIds;
    }

    /**
     * @description Start method to fetch the policy details
     * @param batchableContext - The context of the batch execution.
     * @return Database.QueryLocator - The query locator for the policy details.
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Logger.info('Batch Start Method Invoked');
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
        Logger.info('Executing batch for ' + policyList.size() + ' policies');
        Map<Id, String> summaryRequestBodies = getPolicyDetailsByPolicies((List<VRNA__Policy__c>) policyList);

        if (summaryRequestBodies.size() > 0) {
            performCallouts(summaryRequestBodies);
        }
    }

    /**
     * @description Generates the policy detail responses for the given policies.
     * @param policies - The list of policies to generate the responses for.
     * @return Map<Id, String> - The map of policy Ids to their corresponding responses.
     */
    public static Map<Id, String> getPolicyDetailsByPolicies(List<VRNA__Policy__c> policies) {
        Logger.info('Generating policy detail responses for: ' + policies.size() + ' policies');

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

        Map<Id, List<VRNA__PL_Coverage_Options__c>> policyToCoverages = getPolicyToCoverages(policyIds);
        Logger.info('Retrieved coverages: ' + policyToCoverages.size());

        Map<Id, List<VRNA__PL_Vehicle__c>> policyToVehicles = getPolicyToVehicles(policyIds);
        Logger.info('Retrieved vehicles: ' + policyToVehicles.size());

        Map<Id, List<VRNA__Change_Request_Endorsement__c>> policyToEndorsement = getPolicyToEndorsement(policyIds);
        Logger.info('Retrieved endorsement: ' + policyToEndorsement.size());

        Map<Id, String> requestBody = getRequestBody(
            responseMap,
            policyToSchedules,
            policyToCoverages,
            policyToVehicles,
            policyToEndorsement
        );
        Logger.info('Policy details updated');

        return requestBody;
    }

    /**
     * @description Retrieves a mapping of Policy Ids to their related Change Request Endorsement records.
     *
     * This method queries the `VRNA__Change_Request_Endorsement__c` records based on the given set
     * of Policy Ids and returns a map where each Policy Id is associated with a list of its endorsements.
     * The endorsements are ordered by `VRNA__Type__c` and `VRNA__Endorsement_Effective_Date__c` in descending order.
     *
     * @param policyIds A set of Policy Ids (`VRNA__Policy__c`) for which endorsements need to be retrieved.
     * @return A map with Policy Ids as keys and corresponding lists of `VRNA__Change_Request_Endorsement__c` as values.
     */
    private static Map<Id, List<VRNA__Change_Request_Endorsement__c>> getPolicyToEndorsement(Set<Id> policyIds) {
        Map<Id, List<VRNA__Change_Request_Endorsement__c>> policyToEndorsements = new Map<Id, List<VRNA__Change_Request_Endorsement__c>>();

        if (policyIds == null || policyIds.isEmpty()) {
            return policyToEndorsements;
        }

        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            return policyToEndorsements;
        }
        List<VRNA__Change_Request_Endorsement__c> endorsements = [
            SELECT
                VRNA__Type__c,
                VRNA__Cancellation_Method__c,
                VRNA__Endorsement_Effective_Date__c,
                VRNA__Cancellation_Reason__c,
                VRNA__Policy__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Policy__c IN :policyIds
            ORDER BY VRNA__Type__c, VRNA__Endorsement_Effective_Date__c DESC
        ];

        for (VRNA__Change_Request_Endorsement__c endorsement : endorsements) {
            Id policyId = endorsement.VRNA__Policy__c;
            if (!policyToEndorsements.containsKey(policyId)) {
                policyToEndorsements.put(policyId, new List<VRNA__Change_Request_Endorsement__c>());
            }
            policyToEndorsements.get(policyId).add(endorsement);
        }

        Logger.info('Found ' + policyToEndorsements.size() + ' endorsements records');

        return policyToEndorsements;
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
     * @return A map of Policy IDs to lists of VRNA__PL_Coverage_Options__c records.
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
     * @description Updates the policy details in the response map with schedules and coverage options.
     *
     * @param responseMap The map of policy Ids to their respective response objects.
     * @param policyToSchedules The map of policy Ids to their associated schedules.
     * @param policyToCoverages The map of policy Ids to their associated coverage options.
     * @param policyToVehicles The map of policy Ids to their associated vehicles.
     * @param policyToEndorsements The map of policy Ids to their associated endorsements.
     * @return Map<Id, String> - The map of policy Ids to their corresponding request bodies.
     */
    private static Map<Id, String> getRequestBody(
        Map<Id, RI_PolicyDetailsResponse> responseMap,
        Map<Id, List<VRNA__PL_Schedule__c>> policyToSchedules,
        Map<Id, List<VRNA__PL_Coverage_Options__c>> policyToCoverages,
        Map<Id, List<VRNA__PL_Vehicle__c>> policyToVehicles,
        Map<Id, List<VRNA__Change_Request_Endorsement__c>> policyToEndorsements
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
            if (policyToVehicles.containsKey(policyId)) {
                response.vehicles = policyToVehicles.get(policyId);
            }
            if (policyToEndorsements.containsKey(policyId)) {
                response.policyChanges = policyToEndorsements.get(policyId);
            }
            requestBody.put(policyId, mapToExactJson(response));
        }
        return requestBody;
    }

    /**
     * @description Converts an RI_PolicyDetailsResponse object into a structured JSON string
     * containing detailed policy information, including coverages, endorsements,
     * vehicles, drivers, and locations.
     *
     * The resulting JSON has the following structure:
     * {
     *   "policy_id": "<Policy Id>",
     *   "structured_data": {
     *     "Details": { ... },
     *     "Coverages": [ ... ],
     *     "Endorsements": [ ... ],
     *     "Vehicles": [ ... ],
     *     "Drivers": [ ... ],
     *     "Locations": [ ... ]
     *   }
     * }
     *
     * @param details The RI_PolicyDetailsResponse object containing policy and related data.
     * @return A serialized JSON string with structured policy information.
     */
    public static String mapToExactJson(RI_PolicyDetailsResponse details) {
        Map<String, Object> payload = new Map<String, Object>();
        Map<String, Object> detailsInfo = new Map<String, Object>();
        Map<String, Object> body = new Map<String, Object>();

        VRNA__Policy__c p = details.policy;

        // Basic policy details
        detailsInfo.put('Policy Number', p.VRNA__Policy_Number__c);
        detailsInfo.put('Named Insured', p.VRNA__Account__r.Name);
        detailsInfo.put('Premium', p.VRNA__Annualized_Premium__c);
        detailsInfo.put('Effective Date', p.VRNA__Effective_Date__c);
        detailsInfo.put('Expiration Date', p.VRNA__Expiration_Date__c);
        detailsInfo.put('Status', p.VRNA__Status__c);
        detailsInfo.put('Issuing Carrier', p.VRNA__Issuing_Carrier__r.Name);
        detailsInfo.put('Billing Company', p.VRNA__Billing_Company__r.Name);
        detailsInfo.put('CSR', p.Customer_Service_Representative__r.Name);
        detailsInfo.put('Record Type', p.RecordType.Name);

        // Mailing address (single line)
        detailsInfo.put(
            'Mailing Address',
            p.VRNA__Account__r.ShippingStreet +
                ' ' +
                p.VRNA__Account__r.ShippingCity +
                ' ' +
                p.VRNA__Account__r.ShippingState +
                ' ' +
                p.VRNA__Account__r.ShippingPostalCode
        );

        payload.put('Details', detailsInfo);

        // Related objects mapping
        payload.put('Coverages', details.coverages != null ? mapCoverageFields(details.coverages) : null);
        payload.put('Endorsements', details.policyChanges != null ? mapEndorsementFields(details.policyChanges) : null);
        payload.put('Vehicles', mapVehicleFields(details.vehicles));
        payload.put('Drivers', details.schedules != null ? mapScheduleFields(details.schedules, 'PL Drivers') : null);
        payload.put('Locations', details.schedules != null ? mapScheduleFields(details.schedules, 'Locations') : null);

        // Wrap into final response
        body.put('policy_id', p.Id);
        body.put('structured_data', payload);

        return JSON.serialize(body);
    }

    private static List<Map<String, Object>> mapCoverageFields(List<VRNA__PL_Coverage_Options__c> coverages) {
        return mapObjectFields(coverages, 'Coverages');
    }

    private static List<Map<String, Object>> mapEndorsementFields(
        List<VRNA__Change_Request_Endorsement__c> endorsements
    ) {
        return mapObjectFields(endorsements, 'Endorsements');
    }

    private static List<Map<String, Object>> mapVehicleFields(List<VRNA__PL_Vehicle__c> vehicles) {
        return mapObjectFields(vehicles, 'Vehicles');
    }

    /**
     * @description Maps a list of VRNA__PL_Schedule__c objects to a list of maps, where each map
     * contains the fields of a schedule object based on the specified record type.
     *
     * This method filters schedules by the provided record type name and converts
     * the relevant schedule fields to a map. Only schedules with the specified
     * record type are included in the result.
     *
     * @param schedules A list of VRNA__PL_Schedule__c objects to be mapped.
     * @param recordTypeName The name of the record type to filter the schedules by.
     * @return A list of maps, where each map contains the fields of a filtered schedule.
     */
    private static List<Map<String, Object>> mapScheduleFields(
        List<VRNA__PL_Schedule__c> schedules,
        String recordTypeName
    ) {
        List<Map<String, Object>> result = new List<Map<String, Object>>();

        // Iterate over the schedules and filter by the provided record type name
        for (VRNA__PL_Schedule__c schedule : schedules) {
            if (schedule.RecordType.Name == recordTypeName) {
                // Map the schedule fields into a Map<String, Object>
                Map<String, Object> scheduleMap = mapFieldsToMap(schedule);

                // Add to result list if the map is not empty
                if (!scheduleMap.isEmpty()) {
                    result.add(scheduleMap);
                }
            }
        }
        return result;
    }

    /**
     * @description Maps a list of SObject records to a list of maps, where each map contains
     * the fields of an SObject record. The method filters out null records and
     * only includes records where the map of fields is not empty.
     *
     * @param objects A list of SObject records to be mapped. The list can contain
     *                any type of SObject.
     * @param objectType The type of the object being processed, used for context
     *                   (though not currently used in logic).
     * @return A list of maps, where each map contains the fields of a non-null SObject.
     *         Returns null if the input list is null, empty, or the objectType is empty.
     */
    private static List<Map<String, Object>> mapObjectFields(List<SObject> objects, String objectType) {
        // Return null if input is invalid
        if (objects == null || objects.isEmpty() || String.isEmpty(objectType)) {
            return null;
        }

        List<Map<String, Object>> objectList = new List<Map<String, Object>>();

        // Iterate over the list of objects and map each to a map of fields
        for (SObject obj : objects) {
            if (obj == null) {
                continue; // Skip null objects
            }

            // Map the fields of the object to a Map<String, Object>
            Map<String, Object> objectMap = mapFieldsToMap(obj);

            // Add the map to the result list if it's not empty
            if (!objectMap.isEmpty()) {
                objectList.add(objectMap);
            }
        }

        return objectList;
    }

    /**
     * @description Maps the fields of a given SObject to a map of key-value pairs. The method
     * processes only custom fields (ending with '__c'), excludes certain fields,
     * and ensures that non-null and non-false values are included.
     *
     * @param obj The SObject whose fields are being mapped. It should not be null.
     * @return A map where the keys are user-friendly field names (without 'vrna__' and '__c')
     *         and the values are the corresponding field values from the SObject.
     */
    private static Map<String, Object> mapFieldsToMap(SObject obj) {
        // Create a map to hold the field names and their values
        Map<String, Object> objectMap = new Map<String, Object>();

        // Get the SObject type and the fields for this object
        Map<String, Object> populated = obj.getPopulatedFieldsAsMap();

        // Iterate over all fields in the object
        for (String fieldName : populated.keySet()) {
            // Process only custom fields (those ending with '__c')
            if (fieldName.endsWith('__c')) {
                try {
                    // Get the field value
                    Object value = obj.get(fieldName);

                    // Include the field in the map only if the value is not null, false, or the 'vrna__policy__c' field
                    if (value != null && value != false && fieldName != 'vrna__policy__c') {
                        // Create a user-friendly key by removing 'vrna__' and '__c', and replacing underscores with spaces
                        String userFriendlyKey = fieldName.replace('vrna__', '').replace('__c', '').replace('_', ' ');

                        // Add the key-value pair to the map
                        objectMap.put(userFriendlyKey, value);
                    }
                } catch (SObjectException e) {
                    // Handle case where field is not part of the query, and log the exception
                    Logger.info('Field is not part of the query, skipping it: ' + e.getMessage());
                }
            }
        }

        return objectMap;
    }

    /**
     * @description Final method executed after all batches have been processed.
     *
     * @description This method logs the summary request payloads, performs an external callout to the Kaleidoscope
     * API to retrieve policy summaries, and updates the corresponding policy records in Salesforce
     * with the retrieved human-readable summaries.
     *
     * @param summaryRequestBodies The map of policy Ids to their summary request bodies.
     */
    public void performCallouts(Map<Id, String> summaryRequestBodies) {
        // Log the request bodies used in the callout
        Logger.info(
            'RI_PolicySummaryScheduler: Calling policies with summary request bodies -> ' + summaryRequestBodies.size()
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

        // Call the Kaleidoscope service to fetch policy summaries
        List<RI_KaleidoscopeSummaryResponse.Data> responses = RI_PolicySummaryCalloutService.callOut(
            summaryRequestBodies,
            settings
        );
        Logger.info('RI_PolicySummaryScheduler: Received ' + responses.size() + ' response(s) from Kaleidoscope.');

        // If we received responses, prepare updates
        if (responses != null && !responses.isEmpty()) {
            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

            for (RI_KaleidoscopeSummaryResponse.Data response : responses) {
                Logger.info('Processing response for policy_id: ' + response.policy_id);

                // Ensure required fields are populated before updating
                if (String.isNotBlank(response.policy_id) && String.isNotBlank(response.human_summary)) {
                    VRNA__Policy__c policy = new VRNA__Policy__c(
                        Id = response.policy_id,
                        Policy_Summary__c = response.human_summary
                    );
                    policiesToUpdate.add(policy);
                    Logger.info('Prepared update for Policy ID: ' + response.policy_id);
                } else {
                    Logger.warn(
                        'Skipped response due to missing policy_id or human_summary: ' + JSON.serialize(response)
                    );
                }
            }

            // Perform DML update on valid policy records
            if (!policiesToUpdate.isEmpty()) {
                Logger.info('RI_PolicySummaryScheduler: Updating ' + policiesToUpdate.size() + ' policy record(s).');
                List<Database.SaveResult> results = Database.update(policiesToUpdate, false);
                handleSaveResults(results);
            } else {
                Logger.info('RI_PolicySummaryScheduler: No valid policies to update.');
            }
        } else {
            Logger.warn('RI_PolicySummaryScheduler: No responses received from Kaleidoscope.');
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
                Logger.error('RI_PolicySummaryScheduler: Failed to save record. Errors: ' + result.getErrors());
            }
        }
    }

    /**
     * @description Finishes the batch execution.
     * @param bc - The context of the batch execution.
     */
    public void finish(Database.BatchableContext bc) {
        Logger.info('RI_PolicySummaryScheduler: Finished batch execution.');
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
