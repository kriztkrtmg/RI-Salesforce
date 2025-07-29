/**
 * Phone number helper functions
 */
public without sharing class RI_PhoneUtility {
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
