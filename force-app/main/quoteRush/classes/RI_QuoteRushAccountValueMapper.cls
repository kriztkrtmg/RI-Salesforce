/**
 * @description Utility class for transforming and mapping account values in the Quote Rush process.
 * This class provides methods to normalize and validate account-related data fields
 * to ensure consistency across the Quote Rush workflow.
 */
public class RI_QuoteRushAccountValueMapper {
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
