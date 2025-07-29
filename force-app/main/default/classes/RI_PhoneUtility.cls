/**
 * @description Utility class for phone number formatting and normalization operations.
 * This class provides methods to strip formatting from phone numbers and format them
 * in a standardized way for display purposes.
 */
public without sharing class RI_PhoneUtility {
    /**
     * @description Removes all non-numeric characters from a phone number and normalizes it to 10 digits.
     * If the phone number has more than 10 digits, it takes the last 10 digits (removes country code).
     * This method is useful for standardizing phone numbers for storage or comparison.
     *
     * @param phoneNumber The phone number string to strip formatting from
     * @return String The normalized phone number with only digits (10 characters max), or null if input is blank
     */
    public static String stripFormatting(String phoneNumber) {
        if (String.isBlank(phoneNumber)) {
            return null;
        }
        String normalizedPhone = phoneNumber.replaceAll('[^0-9]', '');
        if (normalizedPhone.length() > 10) {
            normalizedPhone = normalizedPhone.substring(normalizedPhone.length() - 10);
        }
        return normalizedPhone;
    }

    /**
     * @description Formats a phone number string for display purposes.
     * Accepts 10-digit or 11-digit phone numbers and formats them with parentheses and dashes.
     * For 10-digit numbers: (XXX) XXX-XXXX
     * For 11-digit numbers: +X (XXX) XXX-XXXX
     *
     * @param phoneNumber The phone number string to format (should contain only digits or will be stripped)
     * @return String The formatted phone number, or the original string if it doesn't match expected lengths
     */
    public static String formatPhoneNumber(String phoneNumber) {
        String temp = phoneNumber.replaceAll('[^0-9]', '');
        if (temp.length() == 10) {
            return '(' + temp.subString(0, 3) + ') ' + temp.subString(3, 6) + '-' + temp.subString(6, 10);
        } else if (temp.length() == 11) {
            return '+' +
                temp.subString(0, 1) +
                ' (' +
                temp.subString(1, 4) +
                ') ' +
                temp.subString(4, 7) +
                '-' +
                temp.subString(7, 11);
        }
        return phoneNumber;
    }
}
