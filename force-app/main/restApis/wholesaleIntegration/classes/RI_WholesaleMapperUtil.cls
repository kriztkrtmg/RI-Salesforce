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
}
