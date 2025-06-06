/**
 * @description Utility class for transforming and mapping account values in the Quote Rush process.
 * This class provides methods to normalize and validate account-related data fields
 * to ensure consistency across the Quote Rush workflow.
 */
public class RI_QuoteRushAccountValueMapper {
    /**
     * @description Static map containing valid gender value mappings
     */
    private static final Map<String, String> GENDER_VALUE_MAP = new Map<String, String>{
        'Male' => 'Male',
        'Female' => 'Female'
    };

    /**
     * @description Transforms and validates gender values using predefined mappings.
     * This method ensures that only valid gender values are processed and returned.
     *
     * @param gender The input gender value to be transformed
     * @return String The mapped gender value if valid, null if input is blank or invalid
     *
     * @example
     * String result = RI_QuoteRushAccountValueMapper.transformGender('Male'); // Returns 'Male'
     * String nullResult = RI_QuoteRushAccountValueMapper.transformGender(''); // Returns null
     */
    public static String transformGender(String gender) {
        if (String.isBlank(gender)) {
            return null;
        }
        return GENDER_VALUE_MAP.get(gender);
    }

    /**
     * @description Normalizes phone numbers by removing non-numeric characters and standardizing format.
     * This method strips all non-numeric characters and truncates to the last 10 digits
     * to ensure consistent phone number formatting across the system.
     *
     * @param phoneNumber The input phone number string to be normalized
     * @return String The normalized 10-digit phone number, or null if input is blank
     *
     * @example
     * String result = RI_QuoteRushAccountValueMapper.normalizePhoneNumber('(555) 123-4567'); // Returns '5551234567'
     * String result2 = RI_QuoteRushAccountValueMapper.normalizePhoneNumber('+1-555-123-4567'); // Returns '5551234567'
     * String nullResult = RI_QuoteRushAccountValueMapper.normalizePhoneNumber(''); // Returns null
     */
    public static String normalizePhoneNumber(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            return null;
        }
        String normalizedPhone = phoneNumber.replaceAll('[^0-9]', '');
        if (normalizedPhone.length() > 10) {
            normalizedPhone = normalizedPhone.substring(normalizedPhone.length() - 10);
        }
        return normalizedPhone;
    }
}
