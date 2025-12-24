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
