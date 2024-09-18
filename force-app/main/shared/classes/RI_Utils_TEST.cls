@IsTest
private class RI_Utils_TEST {

    @isTest
    static void testTitleCaseConversion() {
        String phrase = 'the quick brown fox';
        String expectedTitleCase = 'The Quick Brown Fox';

        String result = RI_Utils.toTitleCase(phrase);

        System.assertEquals(expectedTitleCase, result, 'Title case conversion is incorrect');
    }

    @isTest
    static void testTitleCaseWithForceLowerWords() {
        String phrase = 'the day of the jackal';
        String expectedTitleCase = 'The Day of the Jackal';

        String result = RI_Utils.toTitleCase(phrase);

        System.assertEquals(expectedTitleCase, result, 'Title case conversion with force-lower words is incorrect');
    }

    @isTest
    static void testEmptyInput() {
        String phrase = '';
        String expectedTitleCase = '';

        String result = RI_Utils.toTitleCase(phrase);

        System.assertEquals(expectedTitleCase, result, 'Title case conversion for empty input is incorrect');
    }

    @IsTest
    private static void testConvertEpochStringToDate() {
        // Define an epoch timestamp string (e.g., "1640966400000" for January 1, 2022)
        String epochString = '1640966400000';

        // Call the method for conversion
        Test.startTest();
        Date convertedDate = RI_Utils.convertEpochStringToDate(epochString);
        Test.stopTest();

        // Verify that the conversion is correct
        System.assertEquals(Date.newInstance(2021, 12, 31), convertedDate, 'Datetime converted did not match');
    }

    @IsTest
    private static void testConvertEpochStringToDatetimeStringSuccess() {
        String epochDateString = '1668098546000';
        Test.startTest();
        String convertedDateString = RI_Utils.convertEpochStringToDatetimeString(epochDateString);
        Test.stopTest();

        System.assertEquals(true, convertedDateString.contains('2022-11-10'), 'Datetime converted did not match epoch');
    }

    @IsTest
    private static void testConvertEpochStringToDatetimeSuccess() {
        String epochDateString = '1668098546000';

        Test.startTest();
        Datetime convertedDatetime = RI_Utils.convertEpochStringToDatetime(epochDateString);
        Test.stopTest();

        System.assertEquals(Long.valueOf(epochDateString), convertedDatetime.getTime(), 'Datetime converted did not match epoch');
    }

    @IsTest
    private static void testConvertEpochLongToDatetimeSuccess() {
        Long epochLong = Long.valueOf('1668098546000');

        Test.startTest();
        Datetime convertedDatetime = RI_Utils.convertEpochLongToDatetime(epochLong);
        Test.stopTest();

        System.assertEquals(epochLong, convertedDatetime.getTime(), 'Datetime converted did not match epoch');
    }

    @IsTest
    private static void testConvertDatetimeToEpochLongSuccess() {
        Datetime dt = Datetime.now();

        Test.startTest();
        Long epochLong = RI_Utils.convertDatetimeToEpochLong(dt);
        Test.stopTest();

        System.assertEquals(dt, Datetime.newInstance(epochLong), 'Long converted did not match datetime');
    }

    @IsTest
    private static void testConvertDateTimeStringToEpochLong(){
        String dateString = '2022-11-14';

        Test.startTest();
            Long epochLong = RI_Utils.convertDateStringToEpochLong(dateString);
        Test.stopTest();
        //We have to test this way and not for a specific value, since we use Time.Now in the conversion
        //Depending on how long the test takes to run the seconds could be off throwing an incorrect failure.
        System.assert(epochLong != null && epochLong > 0, 'The epoch time should be returned.');
    }

    @IsTest
    private static void testConvertEpochStringToDateWithTimeReset() {
        // Test input
        String epochString = '1025136000000'; // Example epoch timestamp: June 27, 2002 00:00:00 UTC
        Test.startTest();
        // Expected output
        Date expectedDate = DateTime.newInstance(2002, 6, 27).date(); // June 27, 2002

        // Actual output
        Date actualDate = RI_Utils.convertEpochStringToDateWithTimeReset(epochString);
        Test.stopTest();
        // Assertion
        System.assertEquals(expectedDate, actualDate);
    }
    
    @IsTest
    static void testConvertDateAndTimeToDate() {
        Test.startTest();
        // Test input
        DateTime inputDateTime = DateTime.newInstance(2023, 7, 13, 15, 30, 0);
        // Expected output
        String expectedDate = '07/13/2023';
        String format = 'MM/dd/yyyy';
		// Actual output
        String result = RI_Utils.convertDateAndTimeToDate(inputDateTime, format);
        // Assertion
        System.assertEquals(expectedDate, result, 'Conversion of date and time to date failed.');
		Test.stopTest();
    }
    
    @IsTest
    static void testConvertYearToDate() {
        Test.startTest();
        Date expectedDate = DateTime.newInstance(2000, 1, 1).date();
		// Actual output
        Date result = RI_Utils.convertYearToDate(2000);
        // Assertion
        System.assertEquals(expectedDate, result, 'Conversion of year to date failed.');
		Test.stopTest();
    }
    
    @IsTest
    static void testConvertDateToMMYYYY() {
        // Create a test date
        Date testDate = Date.newInstance(2023, 11, 21);
        // Actual output
        String formattedDate = RI_Utils.convertDateToStringMMYYYY(testDate);
        // Verify the result
        System.assertEquals('11/2023', formattedDate, 'Conversion to MM/YYYY failed');
    }
    
    @IsTest
    static void testConvertDateToDDMMYYYY() {
        // Create a test date
        Date testDate = Date.newInstance(2023, 11, 21);
        // Actual output
        String formattedDate = RI_Utils.convertDateToStringDDMMYYYY(testDate);
        // Verify the result
        System.assertEquals('21/11/2023', formattedDate, 'Conversion to dd/MM/yyyy failed');
    }
    
    @IsTest
    static void testEncryptionDecryption() {
        String plainText = 'Hello, World!';
        String encryptedString = RI_Utils.encryptString(plainText);
        
        String decryptedString = RI_Utils.decryptString(encryptedString);
        
        System.assertEquals(plainText,decryptedString , 'The plain text should be equal to the decrypted text.');

    }
    

}