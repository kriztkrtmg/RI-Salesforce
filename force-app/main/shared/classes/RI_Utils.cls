/**
 * @description       : Generic Utils class for shared Utility Methods
 * @author            : Binod M
 * @last modified by  : Sandeep
 * @group             : Shared Utilities
 * @last modified on  : 2025-01-27
 **/
@SuppressWarnings('PMD.ExcessivePublicCount')
// Generic Utils class for shared Utility Methods
public with sharing class RI_Utils {
    //Matches 0000-00-00 00:00:00
    public static final String DATE_TIME_REGEX_PATTERN = '^((?:([0-9]{4}-[0-9]{2}-[0-9]{2}) ([0-9]{2}:[0-9]{2}:[0-9]{2}(?:[0-9]+)?))(Z|[0-9]{2}:[0-9]{2})?)$';

    @TestVisible
    public static String convertEpochStringToDatetimeString(String epochString) {
        Long dateLong = Long.valueOf(epochString);
        Datetime dt = Datetime.newInstance(dateLong);
        return String.valueOf(dt);
    }

    @TestVisible
    public static Date convertEpochStringToDate(String epochString) {
        Long dateLong = (Long) Long.valueOf(epochString);
        Datetime dt = Datetime.newInstance(dateLong);
        Date dateToReturn = Date.newInstance(dt.year(), dt.month(), dt.day());
        return dateToReturn;
    }

    @TestVisible
    public static Date convertEpochStringToDateWithTimeReset(String epochString) {
        if (String.isBlank(epochString)) {
            return null;
        }
        Long epochValue = Long.valueOf(epochString);
        // since there is no Apex method to convert the millisSinceEpoch into a UTC Equivalent date
        DateTime dt = DateTime.newInstance(epochValue);
        Integer timeZoneOffset = UserInfo.getTimeZone().getOffset(dt);
        //Adjusts the DateTime object by subtracting the user's time zone offset to convert it to UTC.
        DateTime dtWithOffset = dt.addSeconds(-timeZoneOffset / 1000);
        Date dateToReturn = dtWithOffset.date();
        return dateToReturn;
    }

    @TestVisible
    public static Datetime convertEpochStringToDatetime(String epochString) {
        Long dateLong = Long.valueOf(epochString);
        Datetime dt = Datetime.newInstance(dateLong);
        return dt;
    }

    @TestVisible
    public static Datetime convertEpochLongToDatetime(Long epochLong) {
        Datetime dt = Datetime.newInstance(epochLong);
        return dt;
    }

    @TestVisible
    public static Long convertDatetimeToEpochLong(Datetime dt) {
        Long epochLong = dt.getTime();
        return epochLong;
    }

    @TestVisible
    public static Long convertDateStringToEpochLong(String formattedDate) {
        Date d = Date.valueOf((String) formattedDate);
        return convertDatetimeToEpochLong(DateTime.newInstance(d, DateTime.now().time()));
    }

    @TestVisible
    //converts a given string to Title Case where the
    //first letter of every word is capitalised and the rest are small
    public static String toTitleCase(String phrase) {
        String titlePhrase = '';
        //a set of words that should always (or at least, almost always) be in lower case when in Title Case
        //eg The Day of the Jackal.  First and last word of a phrase should always be Capped though.
        Set<String> forceLower = new Set<String>{
            'of',
            'the',
            'for',
            'and',
            'a',
            'to',
            'at',
            'an',
            'but',
            'if',
            'or',
            'nor'
        };

        if (phrase != null && phrase.length() > 0) {
            String[] splitPhrase = phrase.trim().split(' ');
            for (integer i = 0; i < splitPhrase.size(); i++) {
                if (!forceLower.contains(splitPhrase[i].toLowerCase()) || i == 0 || i == (splitPhrase.size() - 1)) {
                    titlePhrase +=
                        (splitPhrase[i].substring(0, 1).toUpperCase()) +
                        (splitPhrase[i].substring(1).toLowerCase()) +
                        ' ';
                } else {
                    titlePhrase += splitPhrase[i].toLowerCase() + ' ';
                }
            }
        }
        return titlePhrase.trim();
    }

    public static String convertDateAndTimeToDate(DateTime dateAndTime, String format) {
        if (dateAndTime == null) {
            return null;
        }
        Integer timeZoneOffset = UserInfo.getTimeZone().getOffset(dateAndTime);
        //Adjusts the DateTime object by subtracting the user's time zone offset to convert it to UTC.
        DateTime dtWithOffset = dateAndTime.addSeconds(-timeZoneOffset / 1000);
        return DateTime.newInstance(dtWithOffset.year(), dtWithOffset.month(), dtWithOffset.day(), 0, 0, 0)
            .format(format);
    }

    public static Date convertYearToDate(Integer year) {
        if (year == null) {
            return null;
        }
        Integer month = 1;
        Integer day = 1;
        return Date.newInstance(year, month, day);
    }

    public static String convertDateToStringMMYYYY(Date inputDate) {
        return (inputDate != null)
            ? DateTime.newInstance(inputDate.year(), inputDate.month(), 1, 0, 0, 0).format('MM/yyyy')
            : null;
    }

    public static Date convertStringMMYYYYToDate(String input) {
        if (String.isBlank(input)) {
            return null;
        }
        List<String> parts = input.split('/');
        if (parts.size() != 2) {
            return null;
        }
        try {
            Integer month = Integer.valueOf(parts[0]);
            Integer year = Integer.valueOf(parts[1]);
            return Date.newInstance(year, month, 1);
        } catch (Exception ex) {
            Logger.error('Invalid MM/yyyy format: ' + input, ex);
            return null;
        }
    }

    public static String convertDateToStringDDMMYYYY(Date inputDate) {
        if (inputDate != null) {
            Datetime dateTimeValue = Datetime.newInstance(inputDate.year(), inputDate.month(), inputDate.day());
            return dateTimeValue.format('dd/MM/yyyy');
        }
        return null;
    }

    public static boolean isPastDate(Date inputDate) {
        return inputDate != null && inputDate < Date.today();
    }

    public static Long epochLongNow() {
        return DateTime.now().getTime();
    }

    @AuraEnabled
    public static String encryptString(String plainText) {
        Blob key = EncodingUtil.base64Decode(RI_Crypto_Key__c.getOrgDefaults().Key__c);
        Blob data = Blob.valueOf(plainText);
        Blob encryptedData = Crypto.encryptWithManagedIV('AES256', key, data);

        return EncodingUtil.base64Encode(encryptedData);
    }

    @AuraEnabled
    public static String decryptString(String encryptedBase64) {
        RI_Crypto_Key__c setting;
        Blob decodedData = EncodingUtil.base64Decode(encryptedBase64);
        Blob key = EncodingUtil.base64Decode(RI_Crypto_Key__c.getOrgDefaults().Key__c);
        Blob decryptedData = Crypto.decryptWithManagedIV('AES256', key, decodedData);

        return decryptedData.toString();
    }

    // Helper method to get the next working day, skipping weekends
    public static DateTime getNextWorkingDay(Date currentDate) {
        Date nextDate = currentDate.addDays(1);
        while (isWeekend(nextDate)) {
            nextDate = nextDate.addDays(1);
        }
        return DateTime.newInstance(nextDate, Time.newInstance(0, 0, 0, 0));
    }

    // Helper method to check if a date is on a weekend
    public static Boolean isWeekend(Date currentDate) {
        Integer dayOfWeek = currentDate.toStartOfWeek().daysBetween(currentDate) + 1;
        // Saturday = 7, Sunday = 1
        return dayOfWeek == 1 || dayOfWeek == 7;
    }

    public static Date convertToSalesforceDate(String dateString) {
        if (String.isBlank(dateString) || !dateString.contains('/')) {
            return null;
        }

        try {
            List<String> dateParts = dateString.split('/');

            if (dateParts.size() != 3) {
                System.debug('Date string does not have the correct format: ' + dateString);
                return null;
            }

            Integer month = Integer.valueOf(dateParts[0]);
            Integer day = Integer.valueOf(dateParts[1]);
            Integer year = Integer.valueOf(dateParts[2]);

            Date convertedDate = Date.newInstance(year, month, day);
            return convertedDate;
        } catch (Exception e) {
            System.debug('Error while parsing date string: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Converts a string to a URL-encodable format by removing invalid characters.
     *              The method performs the following sanitization steps:
     *              1. Removes all characters except alphanumeric, hyphen, period, tilde, underscore, and forward slash
     *              2. Replaces invalid characters with spaces
     *              3. Trims leading and trailing whitespace
     *              4. Replaces multiple consecutive spaces with a single space
     *
     * @param inputString The string to be sanitized for URL encoding
     * @return String A sanitized string suitable for use in URLs, or null if the input is null
     */
    @AuraEnabled
    public static String getSanitizedFileName(String inputString) {
        if (inputString == null) {
            return null;
        }
        final String INVALID_URL_CHARS = '[^a-zA-Z0-9\\-\\.~_/]';

        // Replace invalid characters with whitespace
        String sanitizedString = inputString.replaceAll(INVALID_URL_CHARS, ' ');

        // Trim leading and trailing whitespace
        sanitizedString = sanitizedString.trim();

        // Replace multiple whitespace with single space
        sanitizedString = sanitizedString.replaceAll('\\s+', ' ');

        return sanitizedString;
    }

    /**
     * Retrieves the RecordTypeId for a given sObject type and record type **developer name**.
     * This version uses the getRecordTypeInfosByDeveloperName() method available from API v58.0+.
     *
     * @param sObjectType The API name of the sObject (e.g., 'Account', 'VRNA__PL_Schedule__c')
     * @param developerName The developer name of the record type (e.g., 'PL_Additional_Interest')
     * @return The RecordTypeId for the specified sObject and developer name, or null if not found
     * @example
     * Id rtId = RI_Utils.getRecordTypeIdByDevName('VRNA__PL_Schedule__c', 'PL_Additional_Interest');
     *
     * @note This uses schema describe calls, which are governor-limited. Cache if needed.
     * @apiNote Requires API version 58.0 or higher
     */
    @AuraEnabled(cacheable=true)
    public static Id getRecordTypeIdByDevName(String sObjectType, String developerName) {
        // Get the global map of all sObjects
        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();

        // Validate the provided sObjectType
        if (!globalDescribe.containsKey(sObjectType)) {
            Logger.error('getRecordTypeIdByDevName: sObject type not found: ' + sObjectType);
            Logger.saveLog(); // Persist the log
            return null;
        }

        // Describe the sObject
        Schema.DescribeSObjectResult describeResult = globalDescribe.get(sObjectType).getDescribe();

        // Get map of record type infos by DeveloperName
        Map<String, Schema.RecordTypeInfo> rtMap = describeResult.getRecordTypeInfosByDeveloperName();

        // Validate and return record type ID
        if (!rtMap.containsKey(developerName)) {
            Logger.error(
                'getRecordTypeIdByDevName: RecordType developer name not found: ' +
                    developerName +
                    ' for sObject: ' +
                    sObjectType
            );
            Logger.saveLog(); // Persist the log
            return null;
        }

        return rtMap.get(developerName).getRecordTypeId();
    }

    /**
     * @description Retrieves picklist labels for specified fields of an sObject
     * @param sObjectName The API name of the sObject (e.g., 'Account', 'VRNA__Policy__c')
     * @param fieldApiNames List of field API names to get picklist labels for
     * @return Map<String, Map<String, String>> A map where the outer key is the field API name and the inner map contains value to label mappings
     * @example
     * Map<String, Map<String, String>> labels = RI_Utils.getPicklistLabels('VRNA__Policy__c', new List<String>{'Status__c', 'Type__c'});
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Map<String, String>> getPicklistLabels(String sObjectName, List<String> fieldApiNames) {
        Map<String, Map<String, String>> result = new Map<String, Map<String, String>>();
        Schema.SObjectType sType = Schema.getGlobalDescribe().get(sObjectName);
        if (sType == null) {
            return result;
        }
        Schema.DescribeSObjectResult describeResult = sType.getDescribe();

        for (String fieldApiName : fieldApiNames) {
            Map<String, String> valueToLabel = new Map<String, String>();
            Schema.DescribeFieldResult fieldDescribe = describeResult.fields.getMap().get(fieldApiName).getDescribe();
            for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
                valueToLabel.put(entry.getValue(), entry.getLabel());
            }
            result.put(fieldApiName, valueToLabel);
        }
        return result;
    }

    /**
     * @description Retrieves the name of the current user
     * @return String The name of the current user
     */
    @AuraEnabled(cacheable=true)
    public static String getUserName() {
        return UserInfo.getName();
    }

    /**
     * @description Retrieves the name of the current user's profile
     * @return String The name of the current user's profile
     */
    public static String getUserProfileName() {
        return [SELECT Name FROM Profile WHERE Id = :UserInfo.getProfileId()].Name;
    }

    /**
     * @description Retrieves all record type developer names for a given SObject type using schema cache
     * @param sObjectType The API name of the sObject (e.g., 'Account', 'VRNA__Policy__c')
     * @return Map<Id, String> Map of record type IDs to developer names for all record types
     * @example
     * Map<Id, String> allDevNames = RI_Utils.getAllRecordTypeDeveloperNames('VRNA__Policy__c');
     *
     * @note This uses schema describe calls, which are governor-limited. Cache if needed.
     */
    @AuraEnabled(cacheable=true)
    public static Map<Id, String> getAllRecordTypeDeveloperNames(String sObjectType) {
        Map<Id, String> recordTypeDeveloperNames = new Map<Id, String>();

        try {
            // Get the global map of all sObjects
            Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();

            // Validate the provided sObjectType
            if (!globalDescribe.containsKey(sObjectType)) {
                Logger.error('getAllRecordTypeDeveloperNames: sObject type not found: ' + sObjectType);
                Logger.saveLog();
                return recordTypeDeveloperNames;
            }

            // Get all record type infos by ID using schema cache
            Map<Id, Schema.RecordTypeInfo> recordTypeInfosById = globalDescribe.get(sObjectType)
                .getDescribe()
                .getRecordTypeInfosById();

            // Build the result map for all record types
            for (Id recordTypeId : recordTypeInfosById.keySet()) {
                Schema.RecordTypeInfo recordTypeInfo = recordTypeInfosById.get(recordTypeId);
                if (recordTypeInfo != null && recordTypeInfo.isActive()) {
                    recordTypeDeveloperNames.put(recordTypeId, recordTypeInfo.getDeveloperName());
                }
            }
        } catch (Exception e) {
            Logger.error(
                'getAllRecordTypeDeveloperNames: Error retrieving record type information: ' + e.getMessage(),
                e
            );
            Logger.saveLog();
        }

        return recordTypeDeveloperNames;
    }
}
