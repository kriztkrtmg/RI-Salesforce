/**
 * @description Utility class for mapping RI_SFObjectDTO.PLCoverageDTO objects to Salesforce VRNA__PL_Coverage_Options__c records.
 *              Provides field mapping functionality to convert DTO field names to their corresponding
 *              Salesforce field API names and populate PL Coverage Options records for DML operations.
 */
public class RI_SFObjectDtoPLCoverageFieldMapper {
    /**
     * @description Field mapping configuration for Account DTO to Account object.
     * Maps RI_SFObjectDTO.AccountDTO field names to their corresponding Salesforce field API names.
     */
    private static final Map<String, String> FIELD_MAP = new Map<String, String>{
        'autoCoverage' => 'VRNA__Auto_Coverages__c',
        'homeownersCoverage' => 'VRNA__Homeowners_Coverages__c',
        'dwellingLimit' => 'VRNA__Dwelling_LimitAmount__c',
        'otherStructureLimit' => 'VRNA__OtherStructures_LimitAmount__c',
        'personalPropertyLimit' => 'VRNA__PersonalProperty_LimitAmount__c',
        'lossOfUseLimit' => 'VRNA__LossOfUse_LimitAmount__c',
        'personalLiability' => 'VRNA__Personal_Liability_Each_Occurrence__c',
        'medicalPayment' => 'VRNA__Medical_Payments_Each_Person__c',
        'windHailDeductible' => 'VRNA__Wind_Hail_Deductible__c',
        'annualHurricaneDeductible' => 'VRNA__Annual_Hurricane_Deductible__c'
    };

    /**
     * @description Converts an AccountDTO object into an Account Salesforce record.
     *              Maps DTO fields to their corresponding Salesforce field names using the
     *              FIELD_MAP configuration. Only non-null and non-empty values are mapped.
     * @param data The AccountDTO object containing account information to be converted
     * @return Account A populated Account record ready for DML operations
     */
    public static VRNA__PL_Coverage_Options__c doMap(RI_SFObjectDTO.PLCoverageDTO data) {
        VRNA__PL_Coverage_Options__c record = new VRNA__PL_Coverage_Options__c();

        // Loop through all keys in FIELD_MAP
        for (String fieldKey : FIELD_MAP.keySet()) {
            String salesforceFieldName = FIELD_MAP.get(fieldKey);
            Object fieldValue = getFieldValue(data, fieldKey);

            // Check if field value exists and is not null/empty
            if (fieldValue != null && String.valueOf(fieldValue) != '') {
                record.put(salesforceFieldName, fieldValue);
            }
        }

        return record;
    }

    private static Object getFieldValue(RI_SFObjectDTO.PLCoverageDTO data, String fieldKey) {
        switch on fieldKey {
            when 'autoCoverage' {
                return data.autoCoverage;
            }
            when 'homeownersCoverage' {
                return data.homeownersCoverage;
            }
            when 'dwellingLimit' {
                return data.dwellingLimit;
            }
            when 'otherStructureLimit' {
                return data.otherStructureLimit;
            }
            when 'personalPropertyLimit' {
                return data.personalPropertyLimit;
            }
            when 'lossOfUseLimit' {
                return data.lossOfUseLimit;
            }
            when 'personalLiability' {
                return data.personalLiability;
            }
            when 'medicalPayment' {
                return data.medicalPayment;
            }
            when 'windHailDeductible' {
                return data.windHailDeductible;
            }
            when 'annualHurricaneDeductible' {
                return data.annualHurricaneDeductible;
            }
            when else {
                return null;
            }
        }
    }
}
