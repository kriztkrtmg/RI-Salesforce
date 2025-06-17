/**
 * @description       : This class handles REST API requests for retrieving policy.
 * @author            : Arijeet
 * @last modified on  : 02-04-2025
 **/
@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ApexCRUDViolation, PMD.CognitiveComplexity, PMD.AvoidDeeplyNestedIfStmts')
public without sharing class RI_PolicySelector {
    @TestVisible
    static List<VRNA__Policy__c> mockedData;
    static Set<String> fieldList = new Set<String>{
        'Id',
        'VRNA__Account__c',
        'Name',
        'VRNA__Department__c',
        'VRNA__Policy_Type__c',
        'VRNA__Effective_Date__c',
        'VRNA__Policy_Issuing_State_picklist__c',
        'VRNA__Account__r.Name'
    };

    public static List<VRNA__Policy__c> getPolicyById(Id policyId) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE Id = \'' + policyId + '\'';
        return queryData(query);
    }

    static Set<String> fieldListForPolicyNumber = new Set<String>{
        'CCV_Policy__c',
        'VRNA__Account__c',
        'VRNA__Status__c',
        'VRNA__Policy_Number__c',
        'VRNA__Account__r.VRNA__First_Name__c',
        'VRNA__Account__r.VRNA__Last_Name__c',
        'VRNA__Account__r.BillingStreet',
        'VRNA__Account__r.BillingCity',
        'VRNA__Account__r.BillingState',
        'VRNA__Account__r.BillingPostalCode',
        'Name',
        'VRNA__Account__r.Name',
        'VRNA__Department__c',
        'VRNA__Policy_Type__c',
        'VRNA__Effective_Date__c',
        'VRNA__Expiration_Date__c',
        'VRNA__Account__r.ShippingStreet',
        'VRNA__Account__r.ShippingCity',
        'VRNA__Account__r.ShippingState',
        'VRNA__Account__r.ShippingPostalCode',
        'Pay_Mode__c',
        'Payment_Type__c',
        'VRNA__Billing_Frequency__c',
        'VRNA__Billing_Type__c',
        'VRNA__Target_Premium__c',
        'Owner.Name',
        'VRNA__Primary_Producer__r.Name',
        'VRNA__Primary_Producer__r.Email',
        'VRNA__Primary_Producer__r.Phone',
        'VRNA__Account_Manager__r.Name',
        'VRNA__Account_Manager__r.Email',
        'VRNA__Account_Manager__r.Phone',
        'VRNA__Account_Manager__r.IsActive',
        'VRNA__Cancellation_Reason__c',
        'VRNA__Cancellation_Date__c',
        'VRNA__Billing_Company__r.Name',
        'VRNA__Billing_Company__r.BillingStreet',
        'VRNA__Billing_Company__r.BillingCity',
        'VRNA__Billing_Company__r.BillingState',
        'VRNA__Billing_Company__r.BillingPostalCode',
        'VRNA__Billing_Company__r.ShippingStreet',
        'VRNA__Billing_Company__r.ShippingCity',
        'VRNA__Billing_Company__r.ShippingState',
        'VRNA__Billing_Company__r.ShippingPostalCode',
        'VRNA__Billing_Company__r.Mailing_Address__Street__s',
        'VRNA__Billing_Company__r.Mailing_Address__PostalCode__s',
        'VRNA__Billing_Company__r.Mailing_Address__StateCode__s',
        'VRNA__Billing_Company__r.Mailing_Address__City__s',
        'VRNA__Billing_Company__r.Payment_Link__c',
        'RecordType.Name',
        'RecordType.DeveloperName',
        'Policy_Term__c',
        'VRNA__Issuing_Carrier__r.Name',
        'VRNA__Address_1__c',
        'VRNA__Address_2__c',
        'VRNA__City__c',
        'VRNA__State_txt__c',
        'VRNA__Postal_Code__c',
        'VRNA__Annualized_Premium__c',
        'Customer_Service_Representative__r.Name',
        'Customer_Service_Representative__r.IsActive',
        'Renewal_Summary__c',
        'Comparison_Summary__c',
        'Policy_Summary__c',
        'VRNA__Superseded_By__c',
        'VRNA__Superseded_By__r.VRNA__Status__c',
        'VRNA__Superseded_By__r.RecordType.Name',
        'VRNA__Superseded_By__r.VRNA__Annualized_Premium__c',
        'VRNA__Superseded_By__r.CCV_Policy__c',
        'VRNA__Superseded_By__r.Renewal_Preparation_Status__c',
        'VRNA__Superseded_By__r.Outreach_URL__c',
        'VRNA__Prior_Expired_Policy__c',
        'VRNA__Prior_Expired_Policy__r.VRNA__Status__c',
        'VRNA__Prior_Expired_Policy__r.RecordType.Name',
        'VRNA__Prior_Expired_Policy__r.Pay_Mode__c'
    };

    public static RI_PolicyDetailsResponse getPoliciesByPolicyNumber(String policyNumber) {
        RI_PolicyDetailsResponse policyDetailsResponse = new RI_PolicyDetailsResponse();

        policyNumber = String.escapeSingleQuotes(policyNumber);
        String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE VRNA__Policy_Number__c = \'' + policyNumber + '\'';
        query += ' ORDER BY VRNA__Effective_Date__c DESC';

        System.debug('Get policy query: ' + query);
        List<VRNA__Policy__c> policies = queryData(query);
        policyDetailsResponse.policies = policies;

        List<VRNA__PL_Vehicle__c> vehicles = [
            SELECT VRNA__Policy__c, VRNA__Vehicle_VINIdentifier__c
            FROM VRNA__PL_Vehicle__c
            WHERE
                VRNA__Policy__r.vrna__policy_number__c = :policyNumber
                AND VRNA__Policy__r.VRNA__Policy_Type__c = 'Personal Auto'
                AND VRNA__Vehicle_VINIdentifier__c != NULL
        ];

        if (!vehicles.isEmpty()) {
            policyDetailsResponse.vehicles = vehicles;
        }

        List<VRNA__PL_Schedule__c> schedules = [
            SELECT Id, VRNA__Policy__c, VRNA__Reference_Loan__c
            FROM VRNA__PL_Schedule__c
            WHERE
                VRNA__Policy__r.vrna__policy_number__c = :policyNumber
                AND VRNA__Policy__r.VRNA__Policy_Type__c = 'Homeowners'
                AND VRNA__Reference_Loan__c != NULL
        ];

        if (!schedules.isEmpty()) {
            policyDetailsResponse.schedules = schedules;
        }

        return policyDetailsResponse;
    }

    public static RI_PolicyDetailsResponse getPoliciesByNameAndZip(String lastName, String firstName, String zipCode) {
        RI_PolicyDetailsResponse policyDetailsResponse = new RI_PolicyDetailsResponse();

        firstName = String.escapeSingleQuotes(firstName);
        lastName = String.escapeSingleQuotes(lastName);
        zipCode = String.escapeSingleQuotes(zipCode);

        String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE VRNA__Account__r.VRNA__First_Name__c = \'' + firstName + '\'';
        query += ' AND VRNA__Account__r.VRNA__Last_Name__c = \'' + lastName + '\'';
        query += ' AND (VRNA__Account__r.BillingPostalCode = \'' + zipCode + '\'';
        query += ' OR VRNA__Account__r.ShippingPostalCode = \'' + zipCode + '\')';
        query += ' ORDER BY VRNA__Effective_Date__c DESC';

        System.debug('Get policy query: ' + query);
        List<VRNA__Policy__c> policies = queryData(query);
        policyDetailsResponse.policies = policies;

        List<VRNA__PL_Vehicle__c> vehicles = [
            SELECT VRNA__Policy__c, VRNA__Vehicle_VINIdentifier__c
            FROM VRNA__PL_Vehicle__c
            WHERE
                VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c = :firstName
                AND VRNA__Policy__r.VRNA__Account__r.VRNA__Last_Name__c = :lastName
                AND (VRNA__Policy__r.VRNA__Account__r.BillingPostalCode = :zipCode
                OR VRNA__Policy__r.VRNA__Account__r.ShippingPostalCode = :zipCode)
                AND VRNA__Policy__r.VRNA__Policy_Type__c = 'Personal Auto'
                AND VRNA__Vehicle_VINIdentifier__c != NULL
        ];

        if (!vehicles.isEmpty()) {
            policyDetailsResponse.vehicles = vehicles;
        }

        List<VRNA__PL_Schedule__c> schedules = [
            SELECT Id, VRNA__Policy__c, VRNA__Reference_Loan__c
            FROM VRNA__PL_Schedule__c
            WHERE
                VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c = :firstName
                AND VRNA__Policy__r.VRNA__Account__r.VRNA__Last_Name__c = :lastName
                AND (VRNA__Policy__r.VRNA__Account__r.BillingPostalCode = :zipCode
                OR VRNA__Policy__r.VRNA__Account__r.ShippingPostalCode = :zipCode)
                AND VRNA__Policy__r.VRNA__Policy_Type__c = 'Homeowners'
                AND VRNA__Reference_Loan__c != NULL
        ];

        if (!schedules.isEmpty()) {
            policyDetailsResponse.schedules = schedules;
        }

        return policyDetailsResponse;
    }

    public static RI_PolicyDetailsResponse getPoliciesByVINNumber(String vinNumber) {
        RI_PolicyDetailsResponse policyDetailsResponse = new RI_PolicyDetailsResponse();

        vinNumber = String.escapeSingleQuotes(vinNumber);

        String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE Id IN (SELECT VRNA__Policy__c FROM VRNA__PL_Vehicle__c';
        query += ' WHERE VRNA__Vehicle_VINIdentifier__c = \'' + vinNumber + '\')';
        query += ' ORDER BY VRNA__Effective_Date__c DESC';

        System.debug('Get policy query: ' + query);
        List<VRNA__Policy__c> policies = queryData(query);
        policyDetailsResponse.policies = policies;

        return policyDetailsResponse;
    }

    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPoliciesByAccountId(Id accountId) {
        String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE VRNA__Account__c = \'' + accountId + '\'';
        return queryData(query);
    }

    static List<VRNA__Policy__c> queryData(String query) {
        if (Test.isRunningTest() && mockedData != null) {
            return mockedData;
        }
        return Database.query(query);
    }

    static Set<String> fieldListToGetPolicyDetailsForPolicyNumber = new Set<String>{
        'Name',
        'VRNA__Policy__r.VRNA__Policy_Number__c',
        'VRNA__Policy__r.VRNA__Status__c',
        'VRNA__Policy__r.VRNA__Account__r.VRNA__First_Name__c',
        'VRNA__Policy__r.VRNA__Account__r.VRNA__Last_Name__c',
        'VRNA__Policy__r.VRNA__Account__r.BillingStreet',
        'VRNA__Policy__r.VRNA__Account__r.BillingCity',
        'VRNA__Policy__r.VRNA__Account__r.BillingState',
        'VRNA__Policy__r.VRNA__Account__r.BillingPostalCode',
        'VRNA__Policy__r.VRNA__Account__r.ShippingStreet',
        'VRNA__Policy__r.VRNA__Account__r.ShippingCity',
        'VRNA__Policy__r.VRNA__Account__r.ShippingState',
        'VRNA__Policy__r.VRNA__Account__r.ShippingPostalCode',
        'VRNA__Policy__r.Name',
        'VRNA__Policy__r.VRNA__Department__c',
        'VRNA__Policy__r.VRNA__Policy_Type__c',
        'VRNA__Policy__r.VRNA__Effective_Date__c',
        'VRNA__Policy__r.VRNA__Expiration_Date__c',
        'VRNA__Policy__r.Pay_Mode__c',
        'VRNA__Policy__r.Payment_Type__c',
        'VRNA__Policy__r.VRNA__Billing_Frequency__c',
        'VRNA__Policy__r.VRNA__Billing_Type__c',
        'VRNA__Policy__r.VRNA__Target_Premium__c',
        'VRNA__Policy__r.Owner.Name',
        'VRNA__Policy__r.VRNA__Cancellation_Reason__c',
        'VRNA__Policy__r.VRNA__Cancellation_Date__c',
        'VRNA__Policy__r.VRNA__Billing_Company__r.Name',
        'VRNA__Policy__r.VRNA__Billing_Company__r.BillingStreet',
        'VRNA__Policy__r.VRNA__Billing_Company__r.BillingCity',
        'VRNA__Policy__r.VRNA__Billing_Company__r.BillingState',
        'VRNA__Policy__r.VRNA__Billing_Company__r.BillingPostalCode',
        'VRNA__Policy__r.VRNA__Billing_Company__r.ShippingStreet',
        'VRNA__Policy__r.VRNA__Billing_Company__r.ShippingCity',
        'VRNA__Policy__r.VRNA__Billing_Company__r.ShippingState',
        'VRNA__Policy__r.VRNA__Billing_Company__r.ShippingPostalCode',
        'VRNA__Policy__r.RecordType.Name',
        'VRNA__Policy__r.RecordType.DeveloperName',
        'VRNA__Full_Name__c',
        'VRNA__Reference_Loan__c',
        'VRNA__Additional_Insured__c',
        'VRNA__Breach_of_Warranty__c',
        'VRNA__Co_Owner__c',
        'VRNA__Employee_As_Lessor__c',
        'VRNA__Leaseback_Owner__c',
        'VRNA__Lender_s_Loss_Payable_One__c',
        'VRNA__Lienholder__c',
        'VRNA__Loss_Payee__c',
        'VRNA__Mortgagee__c',
        'VRNA__Owner__c',
        'VRNA__Registrant__c',
        'VRNA__Trustee__c',
        'VRNA__Other_Additional_Interest__c',
        'VRNA__Address_Line_1__c',
        'VRNA__City__c',
        'VRNA__State__c',
        'VRNA__Zip_Code__c',
        'VRNA__Location_ProducerIdentifier__c',
        'VRNA__Location_PhysicalAddress_LineOne__c',
        'VRNA__Location_PhysicalAddress_CityName__c',
        'VRNA__Location_PhysicalAddress_StateOrProvince__c',
        'VRNA__Location_PhysicalAddress_PostalCode__c',
        'VRNA__Location_PhysicalAddress_CountyName__c',
        'RecordType.Name',
        'VRNA__Vehicle__c',
        'VRNA__Driver_AccidentPreventionCourseDate__c',
        'VRNA__Driver_BirthDate__c',
        'VRNA__Driver_DistantStudentIndicator__c',
        'VRNA__Driver_DriverTrainingCreditIndicator__c',
        'VRNA__Driver_GenderCode__c',
        'VRNA__Driver_GivenName__c',
        'VRNA__Driver_GoodDriverIndicator__c',
        'VRNA__Driver_GoodStudentIndicator__c',
        'VRNA__Driver_LicenseNumberIdentifier__c',
        'VRNA__Driver_LicensedDate__c',
        'VRNA__Driver_LicensedStateOrProvinceCode__c',
        'VRNA__Driver_MatureDriverIndicator__c',
        'VRNA__Driver_Occupation__c',
        'VRNA__Driver_OtherGivenNameInitial__c',
        'VRNA__Driver_ProducerIdentifier__c',
        'VRNA__Driver_RelationshipCode__c',
        'VRNA__Driver_Surname__c',
        'VRNA__FormEndorsement_LocationProducerIdent__c',
        'VRNA__FormEndorsement_VehicleProducerIdent__c',
        'VRNA__FormEndorsement_FormDate__c',
        'VRNA__FormEndorsement_FormName__c'
    };

    static Set<String> fieldListToGetVehicleDetails = new Set<String>{
        'VRNA__Vehicle_Collision_StatedLimitAmount__c',
        'VRNA__Vehicle_AutoLoan_LimitAmount__c',
        'VRNA__Vehicle_BCollision_DeductibleAmount__c',
        'VRNA__Vehicle_Collision_DeductibleAmount__c',
        'VRNA__Vehicle_Comprehensive_DeductibleAmount__c',
        'VRNA__Vehicle_CostNewAmount__c',
        'VRNA__Vehicle_LCollision_DeductibleAmount__c',
        'VRNA__Vehicle_TowingAndLabour_LimitAmount__c',
        'VRNA__Vehicle_TransportationExpense_Maximum__c',
        'VRNA__Vehicle_TransportationExpense_PerDay__c',
        'VRNA__Vehicle_UninsuredMotorist_PropDmgPALimit__c',
        'VRNA__Vehicle_ModelYear__c',
        'VRNA__Vehicle_ModelName__c',
        'VRNA__Vehicle_VINIdentifier__c',
        'VRNA__Vehicle_UseCode__c',
        'VRNA__Vehicle_PurchaseDate__c',
        'VRNA__Vehicle_ManufacturersName__c',
        'IsDeleted',
        'CreatedDate',
        'VRNA__Vehicle_ProducerIdentifier__c '
    };

    static Set<String> fieldListToGetLocationCoverage = new Set<String>{
        'VRNA__Additional_PIP_Add_l_Med_Exp_Ind__c',
        'VRNA__Additional_PIP_Add_l_Med_Exp__c',
        'VRNA__Additional_PIP_Alternative_Expense__c',
        'VRNA__Additional_PIP_Death_Benefit_Indicator__c',
        'VRNA__Additional_PIP_Death_Benefit_Limit__c',
        'VRNA__Additional_PIP_Funeral_Expense_Indicator__c',
        'VRNA__Additional_PIP_Funeral_Expense_Limit__c',
        'VRNA__Additional_PIP_Income_Benefits__c',
        'VRNA__Additional_PIP_Medical_Expense__c',
        'VRNA__Additional_PIP_Option__c',
        'VRNA__Additional_PIP_Other_Expense__c',
        'VRNA__Additional_PIP_Survivor_Loss__c',
        'VRNA__Additional_PIP_Waive_Income_Benefits__c',
        'VRNA__Additional_PIP_Work_Loss_Indicator__c',
        'VRNA__Additional_PIP_Work_Loss__c',
        'VRNA__Additional_PIP__c',
        'VRNA__Alternative_Economic_Loss_Coverage_BIPP__c',
        'VRNA__Alternative_Economic_Loss_Coverage_BIP__c',
        'VRNA__Basic_Reparations_Benefits__c',
        'VRNA__Bodily_Injury_Liability_Each_Accident__c',
        'VRNA__Bodily_Injury_Liability_Each_Person__c',
        'VRNA__Combination_First_Party_Benefit_AD__c',
        'VRNA__Combination_First_Party_Benefit_Funeral__c',
        'VRNA__Combination_First_Party_Benefit_Total__c',
        'VRNA__Coordination_of_Benefits__c',
        'VRNA__Economic_Losses_Only__c',
        'VRNA__Economic_Non_Economic_Losses__c',
        'VRNA__Excess_Medical_Payments__c',
        'VRNA__Extra_PIP_Options_of_relatives__c',
        'VRNA__Extraordinary_Medical_Benefit__c',
        'VRNA__Income_Loss_Each_Person__c',
        'VRNA__Medical_Expenses_Each_Person__c',
        'VRNA__Motorcycle_PIP_Per_Cycle_Listed__c',
        'VRNA__Motorcycle_PIP_Per_Cycle__c',
        'VRNA__Named_Individual_Broadened_PIP_Listed__c',
        'VRNA__Named_Individual_Broadened_PIP_Per_Ind__c',
        'VRNA__OBEL__c',
        'VRNA__PIP_100_Med_and_200_Work_Loss_Ded__c',
        'VRNA__PIP_100_Medical_Expense_Ded__c',
        'VRNA__PIP_200_Work_Loss_Ded__c',
        'VRNA__PIP_250_Medical_Expense_Ded__c',
        'VRNA__PIP_Accidental_Death__c',
        'VRNA__PIP_Buy_Back__c',
        'VRNA__PIP_Co_Pay_Indicator__c',
        'VRNA__PIP_Co_Pay_Option__c',
        'VRNA__PIP_Combined_Stacked__c',
        'VRNA__PIP_Coordination_Medical_Expense__c',
        'VRNA__PIP_Coordination_Work_Loss__c',
        'VRNA__PIP_Ded__c',
        'VRNA__PIP_Extended_Medical_Expense__c',
        'VRNA__PIP_Full__c',
        'VRNA__PIP_Funeral_Expense__c',
        'VRNA__PIP_Guest_Only__c',
        'VRNA__PIP_Health_Insurance_Option__c',
        'VRNA__PIP_Income_Benefits__c',
        'VRNA__PIP_Income_Continuation__c',
        'VRNA__PIP_Income_Level_0_2_999__c',
        'VRNA__PIP_Income_Level_15_000_24_999__c',
        'VRNA__PIP_Income_Level_25_000_and_over__c',
        'VRNA__PIP_Income_Level_3_000_5_999__c',
        'VRNA__PIP_Income_Level_6_000_8_999__c',
        'VRNA__PIP_Income_Level_9_000_14_999__c',
        'VRNA__PIP_Income_Level_Other__c',
        'VRNA__PIP_Lawsuit_Threshold__c',
        'VRNA__PIP_Managed_Care_Option__c',
        'VRNA__PIP_Med_Pay__c',
        'VRNA__PIP_Medical_Expense__c',
        'VRNA__PIP_Medical_Only__c',
        'VRNA__PIP_Named_Insured__c',
        'VRNA__PIP_Named_Insured_and_Family__c',
        'VRNA__PIP_Named_Insured_and_Resident_Relatives__c',
        'VRNA__PIP_No_Ded__c',
        'VRNA__PIP_No_Threshold__c',
        'VRNA__PIP_Non_Stacked__c',
        'VRNA__PIP_Rejection_Work_Loss__c',
        'VRNA__PIP_Service_Loss__c',
        'VRNA__PIP_Single_Limit__c',
        'VRNA__PIP_Split_Limits__c',
        'VRNA__PIP_Survivor_Loss__c',
        'VRNA__PIP_Waiver_Applies__c',
        'VRNA__PIP_Waiver_Income_Benefits__c',
        'VRNA__PIP_Work_Loss_Ex_Name_Fam__c',
        'VRNA__PIP_Work_Loss_Excl_Any_Fam__c',
        'VRNA__PIP_Work_Loss_Excl_Named_Ins_Only__c',
        'VRNA__PIP_Work_Loss__c',
        'VRNA__Personal_Injury_Protection__c',
        'VRNA__Property_Damage_Liability_Deductible__c',
        'VRNA__Property_Damage_Liability__c',
        'VRNA__Single_Limit_Liability_CSL__c',
        'VRNA__Statuatory_UM_BI_Per_Accident__c',
        'VRNA__Statuatory_UM_BI_Per_Person__c',
        'VRNA__Supp_Auto_Coverage_Auto_Death__c',
        'VRNA__Supp_Auto_Coverage_Disability_Not_Emp__c',
        'VRNA__Supp_Auto_Coverage_Total_Disability__c',
        'VRNA__Supplemental_Spousal_Liability_Included__c',
        'VRNA__Supplemental_Spousal_Liability_Not_Inc__c',
        'VRNA__Supplemental_UM_UIM_Per_Accident__c',
        'VRNA__Supplemental_UM_UIM_Per_Person__c',
        'VRNA__Tort_Option_Full__c',
        'VRNA__Tort_Option_Limited__c',
        'VRNA__Trad_Reduced_Uninsured_Motorist_BIPA__c',
        'VRNA__Trad_Reduced_Uninsured_Motorist_BIPP__c',
        'VRNA__Trad_Reduced_Uninsured_Motorist_BI_Ded__c',
        'VRNA__Trad_Reduced_Uninsured_Motorist_CSLD__c',
        'VRNA__Trad_Reduced_Uninsured_Motorist_CSLPA__c',
        'VRNA__Trad_Reduced_Uninsured_Motorist_PDPA__c',
        'VRNA__Trad_Reduced_Uninsured_Motorist_PD_D__c',
        'VRNA__Underinsured_Motorist_BI_Combined_Single__c',
        'VRNA__Underinsured_Motorist_BI_Split__c',
        'VRNA__Underinsured_Motorists_CSL_BI_PA__c',
        'VRNA__Underinsured_Motorists_CSL_BI_PP__c',
        'VRNA__Underinsured_Motorists_Non_Stacked__c',
        'VRNA__Underinsured_Motorists_PD_Deductible__c',
        'VRNA__Underinsured_Motorists_PD_PA__c',
        'VRNA__Underinsured_Motorists_Stacked__c',
        'VRNA__Uninsured_Motorist_PD__c',
        'VRNA__Uninsured_Motorists_Non_Stacked__c',
        'VRNA__Uninsured_Motorists_Stacked__c',
        'VRNA__Uninsured_Underinsured_Motorists_BI_PA__c',
        'VRNA__Uninsured_Underinsured_Motorists_BI__c',
        'VRNA__Uninsured_Underinsured_Motorists_CSL__c',
        'VRNA__Uninsured_Underinsured_Motorists_PD_PA__c',
        'VRNA__Vehicle_PIP_DeductibleAmount__c',
        'VRNA__Annual_Hurricane_Deductible__c',
        'VRNA__Auto_Coverages__c',
        'VRNA__Base_Deductible__c',
        'VRNA__Dwelling_LimitAmount__c',
        'VRNA__Homeowners_Coverages__c',
        'VRNA__LossOfUse_Included__c',
        'VRNA__LossOfUse_LimitAmount__c',
        'VRNA__Medical_Payments_Each_Person__c',
        'VRNA__Named_Hurricane_Deductible__c',
        'VRNA__OtherStructures_LimitAmount__c',
        'VRNA__PersonalProperty_LimitAmount__c',
        'VRNA__Personal_Liability_Each_Occurrence__c',
        'VRNA__Replacement_Cost_Contents__c',
        'VRNA__Replacement_Cost_Dwelling__c',
        'VRNA__Replacement_Cost_Full_Value__c',
        'VRNA__Replacement_Cost_Percent__c',
        'VRNA__Theft_Deductible__c',
        'VRNA__Wind_Hail_Deductible__c'
    };
    public static RI_PolicyDetailsResponse getPolicyDetailsByPolicyNumber(String policyNumber) {
        RI_PolicyDetailsResponse policyDetailsResponse = new RI_PolicyDetailsResponse();
        policyNumber = String.escapeSingleQuotes(policyNumber);
        RI_PolicyDetailsResponse policyResponse = getPoliciesByPolicyNumber(policyNumber);
        if (policyResponse == null || policyResponse.policies.isEmpty()) {
            return policyDetailsResponse;
        }
        List<VRNA__Policy__c> policies = policyResponse.policies;
        List<VRNA__PL_Schedule__c> schedules = new List<VRNA__PL_Schedule__c>();

        // Fetch junction records and store in a map
        List<VRNA__Policy_PL_Schedule_Item_Junction__c> scheduleJunctions = new List<VRNA__Policy_PL_Schedule_Item_Junction__c>(
            [
                SELECT Id, VRNA__Policy__c, VRNA__PL_Schedule__c
                FROM VRNA__Policy_PL_Schedule_Item_Junction__c
                WHERE VRNA__Policy__c = :policies[0].Id
            ]
        );

        if (!scheduleJunctions.isEmpty()) {
            List<Id> scheduleIds = new List<Id>();
            for (VRNA__Policy_PL_Schedule_Item_Junction__c scheduleJunction : scheduleJunctions) {
                scheduleIds.add(scheduleJunction.VRNA__PL_Schedule__c);
            }

            if (!scheduleIds.isEmpty()) {
                String policyQuery =
                    'SELECT ' +
                    String.join(fieldListToGetPolicyDetailsForPolicyNumber, ', ') +
                    ' FROM VRNA__PL_Schedule__c WHERE ID IN :scheduleIds ' +
                    'ORDER BY CreatedDate DESC';

                schedules = Database.query(policyQuery);
            }
        }

        if (!schedules.isEmpty()) {
            String coverageQuery =
                'SELECT ' +
                String.join(fieldListToGetLocationCoverage, ', ') +
                ' FROM VRNA__PL_Coverage_Options__c WHERE VRNA__Policy__c = \'' +
                policies[0].Id +
                '\'';
            List<VRNA__PL_Coverage_Options__c> coverages = Database.query(coverageQuery);
            policyDetailsResponse.coverages = coverages;
        }

        if (policies[0].VRNA__Policy_Type__c == 'Personal Auto') {
            String vehicleQuery =
                'SELECT ' +
                String.join(fieldListToGetVehicleDetails, ',') +
                ' FROM VRNA__PL_Vehicle__c WHERE VRNA__Policy__c = \'' +
                policies[0].Id +
                '\'';
            List<VRNA__PL_Vehicle__c> vehicles = Database.query(vehicleQuery);
            System.debug('vehicleQuery: ' + vehicleQuery);
            policyDetailsResponse.vehicles = vehicles;
        }

        String policyChangeQuery =
            'SELECT VRNA__Type__c, VRNA__Cancellation_Method__c, VRNA__Endorsement_Effective_Date__c, VRNA__Cancellation_Reason__c ' +
            'FROM VRNA__Change_Request_Endorsement__c ' +
            'WHERE VRNA__Policy__c = \'' +
            policies[0].Id +
            '\' ' +
            'ORDER BY VRNA__Type__c, VRNA__Endorsement_Effective_Date__c DESC';

        List<VRNA__Change_Request_Endorsement__c> policyChanges = Database.query(policyChangeQuery);

        if (!policyChanges.isEmpty()) {
            policyDetailsResponse.policyChanges = policyChanges;
        }

        policyDetailsResponse.schedules = schedules;
        policyDetailsResponse.policy = policies[0];

        return policyDetailsResponse;
    }

    public static RI_PolicyDetailsResponse getPolicyDetailsByPolicyId(String policyId) {
        RI_PolicyDetailsResponse policyDetailsResponse = new RI_PolicyDetailsResponse();
        policyId = String.escapeSingleQuotes(policyId);

        String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE Id = \'' + policyId + '\'';

        List<VRNA__Policy__c> policies = queryData(query);

        if (policies == null || policies.isEmpty()) {
            return null;
        }
        VRNA__Policy__c policy = policies[0];
        policyDetailsResponse.policy = policy;

        List<VRNA__Policy_PL_Schedule_Item_Junction__c> scheduleJunctionRecords = [
            SELECT VRNA__PL_Schedule__c
            FROM VRNA__Policy_PL_Schedule_Item_Junction__c
            WHERE VRNA__Policy__c = :policyId
        ];

        // Extract vehicle IDs from the junction object
        Set<Id> scheduleIds = new Set<Id>();
        for (VRNA__Policy_PL_Schedule_Item_Junction__c junction : scheduleJunctionRecords) {
            if (junction.VRNA__PL_Schedule__c != null) {
                scheduleIds.add(junction.VRNA__PL_Schedule__c);
            }
        }

        if (scheduleIds != null && !scheduleIds.isEmpty()) {
            String policyQuery =
                'SELECT ' +
                String.join(fieldListToGetPolicyDetailsForPolicyNumber, ', ') +
                ' FROM VRNA__PL_Schedule__c WHERE Id IN :scheduleIds ';

            List<VRNA__PL_Schedule__c> schedules = Database.query(policyQuery);

            if (schedules != null && !schedules.isEmpty()) {
                String coverageQuery =
                    'SELECT ' +
                    String.join(fieldListToGetLocationCoverage, ', ') +
                    ' FROM VRNA__PL_Coverage_Options__c WHERE VRNA__Policy__c = \'' +
                    policyId +
                    '\'';
                List<VRNA__PL_Coverage_Options__c> coverages = Database.query(coverageQuery);

                if (coverages != null && !coverages.isEmpty()) {
                    policyDetailsResponse.coverages = coverages;
                }
                policyDetailsResponse.schedules = schedules;
            }

            if (policy.VRNA__Policy_Type__c == 'Personal Auto') {
                // Query the junction object to get the related vehicle IDs
                List<VRNA__PL_Vehicle_Junction__c> junctionRecords = [
                    SELECT VRNA__PL_Vehicle__c
                    FROM VRNA__PL_Vehicle_Junction__c
                    WHERE VRNA__Policy__c = :policyId
                ];

                // Extract vehicle IDs from the junction object
                Set<Id> vehicleIds = new Set<Id>();
                for (VRNA__PL_Vehicle_Junction__c junction : junctionRecords) {
                    if (junction.VRNA__PL_Vehicle__c != null) {
                        vehicleIds.add(junction.VRNA__PL_Vehicle__c);
                    }
                }

                // Query vehicle details using the retrieved IDs
                if (!vehicleIds.isEmpty()) {
                    // Construct the query string by joining the list of field names and ensuring proper format for the IN clause
                    String vehicleQuery =
                        'SELECT Id, ' +
                        String.join(fieldListToGetVehicleDetails, ', ') +
                        ' FROM VRNA__PL_Vehicle__c WHERE Id IN :vehicleIds';

                    // Execute the query
                    List<VRNA__PL_Vehicle__c> vehicles = Database.query(vehicleQuery);

                    // If vehicles are found, assign them to the response object
                    if (vehicles != null && !vehicles.isEmpty()) {
                        policyDetailsResponse.vehicles = vehicles;
                    }
                }
            }
        }

        return policyDetailsResponse;
    }

    /**
     * Retrieves policies based on the provided phone number
     *
     * @param phoneNumber The phone number to search for policies.//+
     * @return A RI_PolicyDetailsResponse object containing the policies, vehicles,
     * and schedules associated with the phone number.
     */
    public static RI_PolicyDetailsResponse getPoliciesByPhoneNumber(String phoneNumber) {
        RI_PolicyDetailsResponse policyDetailsResponse = new RI_PolicyDetailsResponse();

        phoneNumber = String.escapeSingleQuotes(phoneNumber);

        String query = 'SELECT ' + String.join(fieldListForPolicyNumber, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE VRNA__Account__r.Phone = \'' + phoneNumber + '\'';
        query += ' ORDER BY VRNA__Effective_Date__c DESC';

        List<VRNA__Policy__c> policies = queryData(query);
        policyDetailsResponse.policies = policies;

        List<VRNA__PL_Vehicle__c> vehicles = [
            SELECT VRNA__Policy__c, VRNA__Vehicle_VINIdentifier__c
            FROM VRNA__PL_Vehicle__c
            WHERE
                VRNA__Policy__r.VRNA__Account__r.Phone = :phoneNumber
                AND VRNA__Policy__r.VRNA__Policy_Type__c = 'Personal Auto'
                AND VRNA__Vehicle_VINIdentifier__c != NULL
        ];

        if (!vehicles.isEmpty()) {
            policyDetailsResponse.vehicles = vehicles;
        }

        List<VRNA__PL_Schedule__c> schedules = [
            SELECT Id, VRNA__Policy__c, VRNA__Reference_Loan__c
            FROM VRNA__PL_Schedule__c
            WHERE
                VRNA__Policy__r.VRNA__Account__r.Phone = :phoneNumber
                AND VRNA__Policy__r.VRNA__Policy_Type__c = 'Homeowners'
                AND VRNA__Reference_Loan__c != NULL
        ];

        if (!schedules.isEmpty()) {
            policyDetailsResponse.schedules = schedules;
        }

        return policyDetailsResponse;
    }
}
