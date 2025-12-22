/**
 * @description Utility helpers for Wholesale mapping.
 * Extracted from RI_WholesaleMapper to keep the mapper focused on field mapping
 * and to reduce cyclomatic complexity in that class.
 */
public class RI_WholesaleMapperUtil {
    /**
     * @description Safely converts a string to a date
     * @param value The string to convert
     * @return The date or null if the string is blank or invalid
     */
    public static Date safeToDate(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            return Date.valueOf(value);
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Safely converts a string to an integer
     * @param value The string to convert
     * @return The integer or null if the string is blank or invalid
     */
    public static Integer safeToInteger(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            return Integer.valueOf(value);
        } catch (Exception e) {
            Logger.warn('RI_WholesaleMapperUtil.safeToInteger: invalid integer value="' + value + '"');
            return null;
        }
    }

    /**
     * @description Safely converts a string to a decimal
     * @param value The string to convert
     * @return The decimal or null if the string is blank or invalid
     */
    public static Decimal safeToDecimal(String value) {
        if (String.isBlank(value)) {
            return null;
        }
        try {
            return Decimal.valueOf(value);
        } catch (Exception e) {
            Logger.warn('RI_WholesaleMapperUtil.safeToDecimal: invalid decimal value="' + value + '"');
            return null;
        }
    }

    /**
     * @description Validates that all required fields are present in a Policy DTO
     * @param policyDto The Policy DTO to validate
     * @throws RI_MissingParamException if any required field is missing or invalid
     */
    public static void validateRequiredPolicyFields(RI_WholesaleDTO.Policy policyDto) {
        if (policyDto == null) {
            throw new RI_MissingParamException('Policy DTO cannot be null');
        }

        List<String> missingFields = new List<String>();

        validateRequiredPolicyCoreFields(policyDto, missingFields);
        validateRequiredPolicyDateFields(policyDto, missingFields);
        validateRequiredAgencyFields(policyDto.agency, missingFields);

        if (!missingFields.isEmpty()) {
            String errorMessage = 'Missing required Policy fields: ' + String.join(missingFields, ', ');
            Logger.error('RI_WholesaleMapperUtil.validateRequiredPolicyFields: ' + errorMessage);
            throw new RI_MissingParamException(errorMessage);
        }
    }

    /**
     * @description Validates required core policy fields
     * @param policyDto The Policy DTO to validate
     * @param missingFields The list to add missing field names to
     */
    private static void validateRequiredPolicyCoreFields(RI_WholesaleDTO.Policy policyDto, List<String> missingFields) {
        if (String.isBlank(policyDto.policyId)) {
            missingFields.add('policyId');
        }
        if (String.isBlank(policyDto.policyType)) {
            missingFields.add('policyType');
        }
        if (String.isBlank(policyDto.firstNamedInsured)) {
            missingFields.add('firstNamedInsured');
        }
        if (String.isBlank(policyDto.policyDepartment)) {
            missingFields.add('policyDepartment');
        }
    }

    /**
     * @description Validates required date fields for a Policy
     * @param policyDto The Policy DTO to validate
     * @param missingFields The list to add missing field names to
     */
    private static void validateRequiredPolicyDateFields(RI_WholesaleDTO.Policy policyDto, List<String> missingFields) {
        if (String.isBlank(policyDto.effectiveDate)) {
            missingFields.add('effectiveDate');
        } else {
            Date effectiveDate = safeToDate(policyDto.effectiveDate);
            if (effectiveDate == null) {
                missingFields.add('effectiveDate (invalid format)');
            }
        }
    }

    /**
     * @description Validates required agency fields for a Policy
     * @param agency The Agency DTO to validate
     * @param missingFields The list to add missing field names to
     */
    private static void validateRequiredAgencyFields(RI_WholesaleDTO.Agency agency, List<String> missingFields) {
        if (agency == null) {
            missingFields.add('agency');
            return;
        }

        if (String.isBlank(agency.agencyName)) {
            missingFields.add('agency.agencyName');
        }
        if (String.isBlank(agency.branchName)) {
            missingFields.add('agency.branchName');
        }
    }

    /**
     * @description Validates that all required fields are present in a CommercialInsured DTO
     * @param insured The CommercialInsured DTO to validate
     * @throws RI_MissingParamException if any required field is missing
     */
    public static void validateRequiredCommercialInsuredFields(RI_WholesaleDTO.CommercialInsured insured) {
        if (insured == null) {
            throw new RI_MissingParamException('CommercialInsured DTO cannot be null');
        }

        List<String> missingFields = new List<String>();

        if (String.isBlank(insured.insuredId)) {
            missingFields.add('insuredId');
        }
        if (String.isBlank(insured.businessName)) {
            missingFields.add('businessName');
        }
        if (String.isBlank(insured.fein)) {
            missingFields.add('fein');
        }
        if (String.isBlank(insured.entityType)) {
            missingFields.add('entityType');
        }

        if (!missingFields.isEmpty()) {
            String errorMessage = 'Missing required CommercialInsured fields: ' + String.join(missingFields, ', ');
            Logger.error('RI_WholesaleMapperUtil.validateRequiredCommercialInsuredFields: ' + errorMessage);
            throw new RI_MissingParamException(errorMessage);
        }
    }

    /**
     * @description Maps NAICS code fields from CommercialInsured DTO to Account record.
     * Uses getOrCreateNaicsCode to retrieve or create the NAICS code, and applies
     * the same field-setting logic as updateAccountWithNaics.
     * @param acc The Account record to populate
     * @param insured The CommercialInsured DTO containing NAICS data
     */
    public static void mapNaicsFieldsToAccount(Account acc, RI_WholesaleDTO.CommercialInsured insured) {
        Logger.info('RI_WholesaleMapperUtil.mapNaicsFieldsToAccount: start');
        if (String.isBlank(insured.naicsCode)) {
            Logger.info('RI_WholesaleMapperUtil.mapNaicsFieldsToAccount: naicsCode is blank, skipping');
            return;
        }

        // Create NaicsUpdateRequest from DTO fields
        RI_NaicsLookupController.NaicsUpdateRequest naicsRequest = new RI_NaicsLookupController.NaicsUpdateRequest();
        naicsRequest.naicsCode = insured.naicsCode;
        naicsRequest.naicsDescription = insured.naicsDescription;
        naicsRequest.sicCode = insured.naicsSicCode;
        naicsRequest.nationalIndustryTitle = insured.naicsIndustryTitle;

        Business_NAICS_Code__c naicsCode = RI_NaicsLookupHelper.getOrCreateNaicsCode(naicsRequest);

        // Build the naics text for inserting into Account
        String naicsText = naicsRequest.naicsCode;
        if (String.isNotBlank(naicsRequest.naicsDescription)) {
            naicsText += ' - ' + naicsRequest.naicsDescription;
        }
        if (String.isNotBlank(naicsRequest.nationalIndustryTitle)) {
            naicsText += ' - ' + naicsRequest.nationalIndustryTitle;
        }

        acc.Business_NAICS_Code__c = naicsCode.Id;
        acc.Business_NAICS_Text__c = naicsText.left(255);

        Logger.info(
            'RI_WholesaleMapperUtil.mapNaicsFieldsToAccount: mapped naics code=' +
                naicsCode.Id +
                ' naicsText=' +
                naicsText
        );
    }
}
