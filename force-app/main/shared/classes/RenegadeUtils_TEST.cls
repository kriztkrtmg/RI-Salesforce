@IsTest
private class RenegadeUtils_TEST {

    @IsTest
    private static void testConvertEpochStringToDatetimeStringSuccess() {
        String epochDateString = '1668098546000';
        Test.startTest();
        String convertedDateString = RenegadeUtils.convertEpochStringToDatetimeString(epochDateString);
        Test.stopTest();

        System.assertEquals(true, convertedDateString.contains('2022-11-10'), 'Datetime converted did not match epoch');
    }

    @IsTest
    private static void testConvertEpochStringToDatetimeSuccess() {
        String epochDateString = '1668098546000';

        Test.startTest();
        Datetime convertedDatetime = RenegadeUtils.convertEpochStringToDatetime(epochDateString);
        Test.stopTest();

        System.assertEquals(Long.valueOf(epochDateString), convertedDatetime.getTime(), 'Datetime converted did not match epoch');
    }

    @IsTest
    private static void testConvertEpochLongToDatetimeSuccess() {
        Long epochLong = Long.valueOf('1668098546000');

        Test.startTest();
        Datetime convertedDatetime = RenegadeUtils.convertEpochLongToDatetime(epochLong);
        Test.stopTest();

        System.assertEquals(epochLong, convertedDatetime.getTime(), 'Datetime converted did not match epoch');
    }

    @IsTest
    private static void testConvertDatetimeToEpochLongSuccess() {
        Datetime dt = Datetime.now();

        Test.startTest();
        Long epochLong = RenegadeUtils.convertDatetimeToEpochLong(dt);
        Test.stopTest();

        System.assertEquals(dt, Datetime.newInstance(epochLong), 'Long converted did not match datetime');
    }

    @IsTest
    private static void testConvertDateTimeStringToEpochLong(){
        String dateString = '2022-11-14';

        Test.startTest();
            Long epochLong = RenegadeUtils.convertDateStringToEpochLong(dateString);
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
        Date actualDate = RenegadeUtils.convertEpochStringToDateWithTimeReset(epochString);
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
        String result = RenegadeUtils.convertDateAndTimeToDate(inputDateTime, format);
        // Assertion
        System.assertEquals(expectedDate, result, 'Conversion of date and time to date failed.');
		Test.stopTest();
    }
    
    @IsTest
    static void testConvertYearToDate() {
        Test.startTest();
        Date expectedDate = DateTime.newInstance(2000, 1, 1).date();
		// Actual output
        Date result = RenegadeUtils.convertYearToDate(2000);
        // Assertion
        System.assertEquals(expectedDate, result, 'Conversion of year to date failed.');
		Test.stopTest();
    }
}