@IsTest
public without sharing class RI_PhoneUtility_TEST {
    @IsTest
    static void stripformat() {
        String phoneNumber = '+1 (555) 333-4444';
        Test.startTest();
        System.assertEquals(
            '5553334444',
            RI_PhoneUtility.stripFormatting(phoneNumber),
            'The formatting should be removed from the phone number'
        );
        Test.stopTest();
    }

    @IsTest
    static void addformat() {
        String phoneNumber = '5553334444';
        Test.startTest();
        System.assertEquals(
            '(555) 333-4444',
            RI_PhoneUtility.formatPhoneNumber(phoneNumber),
            'The formatting should be added to the phone number'
        );
        Test.stopTest();
    }

    @IsTest
    static void international() {
        String phoneNumber = '15553334444';
        Test.startTest();
        System.assertEquals(
            '+1 (555) 333-4444',
            RI_PhoneUtility.formatPhoneNumber(phoneNumber),
            'The formatting should be added to the phone number'
        );
        Test.stopTest();
    }

    @IsTest
    static void numberTooLong() {
        String phoneNumber = '125553334444';
        Test.startTest();
        System.assertEquals(
            phoneNumber,
            RI_PhoneUtility.formatPhoneNumber(phoneNumber),
            'The formatting should be added to the phone number'
        );
        Test.stopTest();
    }

    @IsTest
    static void stripformatEmpty() {
        Test.startTest();
        System.assertEquals(null, RI_PhoneUtility.stripFormatting(null), 'The formatting should be null');
        Test.stopTest();
    }
}
