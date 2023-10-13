/**
 * Phone number helper functions
 */
public without sharing class RI_PhoneUtility {

    public static String stripFormatting(String phoneNumber){
        return phoneNumber
                .replaceAll('[^0-9]', '') // replace all non 0-9 characters
                .left(10); // take the left most 10 characters
    }

    public static String formatPhoneNumber(String phoneNumber){
        String temp = phoneNumber.replaceAll('[^0-9]', '');
        if(temp.length() == 10){
            return '(' + temp.subString(0,3) + ') ' + temp.subString(3,6) + '-' + temp.subString(6,10);
        }else if(temp.length() == 11){
            return '+' + temp.subString(0,1) + ' (' + temp.subString(1,4) + ') ' + temp.subString(4,7) + '-' + temp.subString(7,11);
        }
        return phoneNumber;
    }
}