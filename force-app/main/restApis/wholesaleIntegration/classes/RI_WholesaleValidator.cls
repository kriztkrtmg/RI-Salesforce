/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 12-23-2025
 * @last modified by  : Sankalpa KC
 **/
public class RI_WholesaleValidator {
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
        // if (String.isBlank(insured.fein)) {
        //     missingFields.add('fein');
        // }
        validateEntityTypeFields(insured, missingFields);

        if (!missingFields.isEmpty()) {
            String errorMessage = 'Missing required CommercialInsured fields: ' + String.join(missingFields, ', ');
            Logger.error('RI_WholesaleMapperUtil.validateRequiredCommercialInsuredFields: ' + errorMessage);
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
            Date effectiveDate = RI_WholesaleMapperUtil.safeToDate(policyDto.effectiveDate);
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
     * @description Validates entity type fields for a CommercialInsured DTO
     * @param insured The CommercialInsured DTO to validate
     * @param missingFields The list to add missing field names to
     */
    private static void validateEntityTypeFields(
        RI_WholesaleDTO.CommercialInsured insured,
        List<String> missingFields
    ) {
        if (String.isBlank(insured.entityType)) {
            missingFields.add('entityType');
        }
        if (insured.entityType == 'Other' && String.isBlank(insured.otherEntityType)) {
            missingFields.add('otherEntityType (required when entityType is Other)');
        }
    }
}
