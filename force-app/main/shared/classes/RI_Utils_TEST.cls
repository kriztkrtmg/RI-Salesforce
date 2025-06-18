/**
 * @description       : Test class for RI_Utils utility methods
 * @author            : Binod M
 * @last modified by  : Sandeep
 * @group             : Test Classes
 * @last modified on  : 2025-01-27
 **/
@SuppressWarnings('PMD.MethodNamingConventions')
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

        System.assertEquals(
            Long.valueOf(epochDateString),
            convertedDatetime.getTime(),
            'Datetime converted did not match epoch'
        );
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
    private static void testConvertDateTimeStringToEpochLong() {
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

    @testSetup
    static void setup() {
        RI_Crypto_Key__c setting = new RI_Crypto_Key__c();
        setting.Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=';
        insert setting;
    }

    @IsTest
    static void testEncryptionDecryption() {
        String plainText = 'Hello, World!';
        String encryptedString = RI_Utils.encryptString(plainText);

        String decryptedString = RI_Utils.decryptString(encryptedString);

        System.assertEquals(plainText, decryptedString, 'The plain text should be equal to the decrypted text.');
    }

    @IsTest
    private static void testGetNextWorkingDayWeekday() {
        // Given
        Date currentDate = Date.newInstance(2023, 1, 1); // Monday
        Date expectedNextWorkingDay = Date.newInstance(2023, 1, 2); // Tuesday

        // When
        DateTime nextWorkingDay = RI_Utils.getNextWorkingDay(currentDate);

        // Then
        System.assertEquals(expectedNextWorkingDay, nextWorkingDay.date(), 'The next working day should be a weekday.');
    }

    @isTest
    static void testGetNextWorkingDaySkipsWeekends() {
        // Given
        Date currentDate = Date.newInstance(2024, 9, 7); // Saturday
        Date expectedNextWorkingDay = Date.newInstance(2024, 9, 9); // Monday

        // When
        DateTime nextWorkingDay = RI_Utils.getNextWorkingDay(currentDate);

        // Then
        System.assertEquals(expectedNextWorkingDay, nextWorkingDay.date(), 'The next working day should be a weekday.');
    }

    @isTest
    static void testGetNextWorkingDaySkipsWeekdays() {
        // Given
        Date currentDate = Date.newInstance(2023, 1, 1); // Monday
        Date expectedNextWorkingDay = Date.newInstance(2023, 1, 2); // Tuesday

        // When
        DateTime nextWorkingDay = RI_Utils.getNextWorkingDay(currentDate);

        // Then
        System.assertEquals(expectedNextWorkingDay, nextWorkingDay.date(), 'The next working day should be a weekday.');
    }

    @isTest
    static void testIsWeekendForWeekdays() {
        // Given
        Date monday = Date.newInstance(2024, 9, 2); // Monday
        Date wednesday = Date.newInstance(2024, 9, 4); // Wednesday
        Date friday = Date.newInstance(2024, 9, 6); // Friday

        // When
        Boolean isMondayWeekend = RI_Utils.isWeekend(monday);
        Boolean isWednesdayWeekend = RI_Utils.isWeekend(wednesday);
        Boolean isFridayWeekend = RI_Utils.isWeekend(friday);

        // Then
        System.assertEquals(false, isMondayWeekend, 'Monday should not be a weekend.');
        System.assertEquals(false, isWednesdayWeekend, 'Wednesday should not be a weekend.');
        System.assertEquals(false, isFridayWeekend, 'Friday should not be a weekend.');
    }

    @isTest
    static void testIsWeekend() {
        // Given
        Date weekendDay = Date.newInstance(2024, 9, 7); // Saturday
        Date weekday = Date.newInstance(2024, 9, 9); // Monday

        // When
        Boolean isWeekendSaturday = RI_Utils.isWeekend(weekendDay);
        Boolean isWeekendMonday = RI_Utils.isWeekend(weekday);

        // Then
        System.assertEquals(true, isWeekendSaturday, 'Saturday should be identified as a weekend.');
        System.assertEquals(false, isWeekendMonday, 'Monday should not be identified as a weekend.');
    }

    @IsTest
    static void testGetSanitizedFileName_NullInput() {
        // Test with null input
        String result = RI_Utils.getSanitizedFileName(null);
        System.assertEquals(null, result, 'Null input should return null');
    }

    @IsTest
    static void testGetSanitizedFileName_EmptyString() {
        // Test with empty string
        String result = RI_Utils.getSanitizedFileName('');
        System.assertEquals('', result, 'Empty string should return empty string');
    }

    @IsTest
    static void testGetSanitizedFileName_ValidCharacters() {
        // Test with string containing only valid characters
        String input = 'abcABC123-._~/';
        String result = RI_Utils.getSanitizedFileName(input);
        System.assertEquals(input, result, 'String with only valid characters should remain unchanged');
    }

    @IsTest
    static void testGetSanitizedFileName_InvalidCharacters() {
        // Test with string containing invalid characters
        String input = 'Hello World! @#$%^&*()';
        String expected = 'Hello World';
        String result = RI_Utils.getSanitizedFileName(input);
        System.assertEquals(expected, result, 'Invalid characters should be removed');
    }

    @IsTest
    static void testGetSanitizedFileName_MultipleSpaces() {
        // Test with string containing multiple spaces
        String input = 'Hello   World   Test';
        String expected = 'Hello World Test';
        String result = RI_Utils.getSanitizedFileName(input);
        System.assertEquals(expected, result, 'Multiple spaces should be condensed to single space');
    }

    @IsTest
    static void testGetSanitizedFileName_LeadingTrailingSpaces() {
        // Test with string containing leading and trailing spaces
        String input = '  Hello World  ';
        String expected = 'Hello World';
        String result = RI_Utils.getSanitizedFileName(input);
        System.assertEquals(expected, result, 'Leading and trailing spaces should be removed');
    }

    @IsTest
    static void testGetSanitizedFileName_MixedScenario() {
        // Test with a mix of scenarios
        String input = '  Hello @#$% World!   123  ';
        String expected = 'Hello World 123';
        String result = RI_Utils.getSanitizedFileName(input);
        System.assertEquals(expected, result, 'Mixed scenario should be handled correctly');
    }

    @IsTest
    static void testConvertStringMMYYYYToDate_Valid() {
        Date result = RI_Utils.convertStringMMYYYYToDate('04/2025');
        System.assertEquals(Date.newInstance(2025, 4, 1), result, 'Expected April 1st, 2025');
    }

    @IsTest
    static void testConvertStringMMYYYYToDate_Invalid() {
        Date result = RI_Utils.convertStringMMYYYYToDate('invalid');
        System.assertEquals(null, result, 'Expected null for invalid format');
    }

    /*
    Retrieve the Record Type Id based on record type api name and object api name
    */
    @IsTest
    static void testgetRecordTypeIdByDevName_Valid() {
        // Arrange
        String sObjectType = 'VRNA__PL_Schedule__c';
        String recordTypeName = 'PL_Additional_Interest';

        // Act
        Id rtId = RI_Utils.getRecordTypeIdByDevName(sObjectType, recordTypeName);

        // Assert
        System.assertNotEquals(
            null,
            rtId,
            'RecordTypeId should not be null for valid sObject and record type developer name.'
        );
    }

    @IsTest
    static void testgetRecordTypeIdByDevName_InvalidSObject() {
        // Arrange
        String sObjectType = 'Invalid_Object';
        String recordTypeName = 'PL_Additional_Interest';
        // Act
        Id rtId = RI_Utils.getRecordTypeIdByDevName(sObjectType, recordTypeName);

        // Assert
        System.assertEquals(null, rtId, 'Expected null for an invalid sObject type.');
    }

    @IsTest
    static void testgetRecordTypeIdByDevName_InvalidRecordTypeDevName() {
        // Arrange
        String sObjectType = 'VRNA__PL_Schedule__c';
        String recordTypeName = 'Nonexistent_RT';

        // Act
        Id rtId = RI_Utils.getRecordTypeIdByDevName(sObjectType, recordTypeName);

        // Assert
        System.assertEquals(null, rtId, 'Expected null for an invalid record type developer name.');
    }

    @IsTest
    static void testgetRecordTypeIdByDevName_BothInvalid() {
        // Arrange
        String sObjectType = 'DoesNotExist__c';
        String recordTypeName = 'NoSuchRT';

        // Act
        Id rtId = RI_Utils.getRecordTypeIdByDevName(sObjectType, recordTypeName);

        // Assert
        System.assertEquals(null, rtId, 'Expected null when both sObject and record type name are invalid.');
    }

    @IsTest
    static void testGetPicklistLabels() {
        // Test with Account object and standard picklist fields
        List<String> fieldApiNames = new List<String>{ 'Type', 'Industry' };

        // Call the method
        Test.startTest();
        Map<String, Map<String, String>> result = RI_Utils.getPicklistLabels('Account', fieldApiNames);
        Test.stopTest();

        // Assert the result is not null and has the correct number of fields
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(fieldApiNames.size(), result.size(), 'Should return a map entry for each field');

        // Check that each field has a map (even if empty)
        for (String fieldApi : fieldApiNames) {
            System.assert(result.containsKey(fieldApi), 'Result should contain field: ' + fieldApi);
            System.assertNotEquals(null, result.get(fieldApi), 'Field map should not be null for: ' + fieldApi);
        }
    }

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_Valid() {
        // Act
        Test.startTest();
        Map<Id, String> result = RI_Utils.getAllRecordTypeDeveloperNames('Account');
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one record type developer name');

        // Verify that we get developer names (not display names)
        for (String developerName : result.values()) {
            System.assertNotEquals(null, developerName, 'Developer name should not be null');
            System.assert(developerName.length() > 0, 'Developer name should not be empty');
        }
    }

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_InvalidSObject() {
        // Act
        Map<Id, String> result = RI_Utils.getAllRecordTypeDeveloperNames('Invalid_Object__c');

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty map for invalid sObject');
    }

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_PolicyObject() {
        // Act
        Test.startTest();
        Map<Id, String> result = RI_Utils.getAllRecordTypeDeveloperNames('VRNA__Policy__c');
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one record type developer name for Policy object');

        // Verify that we get developer names for Policy object
        Boolean hasWrittenRecordType = false;
        for (String developerName : result.values()) {
            if (developerName.startsWith('Written')) {
                hasWrittenRecordType = true;
                break;
            }
        }
        System.assert(hasWrittenRecordType, 'Should contain at least one Written record type developer name');
    }
}
