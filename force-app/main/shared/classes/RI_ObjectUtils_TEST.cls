/**
 * @description       : Test class for RI_ObjectUtils that verifies object-related utility methods
 * @author            : Sandeep
 * @group             : Test Classes
 * @last modified on  : 2025-01-27
 * @last modified by  : Sandeep
 **/
@IsTest
public with sharing class RI_ObjectUtils_TEST {
    @IsTest
    static void testGetAllRecordTypeDeveloperNames_Valid() {
        // Act
        Test.startTest();
        Map<Id, String> result = RI_ObjectUtils.getAllRecordTypeDeveloperNames('Account');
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
        Map<Id, String> result = RI_ObjectUtils.getAllRecordTypeDeveloperNames('Invalid_Object__c');

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty map for invalid sObject');
    }

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_PolicyObject() {
        // Act
        Test.startTest();
        Map<Id, String> result = RI_ObjectUtils.getAllRecordTypeDeveloperNames('VRNA__Policy__c');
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

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_TaskObject() {
        // Act
        Test.startTest();
        Map<Id, String> result = RI_ObjectUtils.getAllRecordTypeDeveloperNames('Task');
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one record type developer name for Task object');

        // Verify that we get developer names for Task object
        Boolean hasFollowUpRecordType = false;
        for (String developerName : result.values()) {
            if (developerName == 'Follow_Up') {
                hasFollowUpRecordType = true;
                break;
            }
        }
        System.assert(hasFollowUpRecordType, 'Should contain Follow_Up record type developer name');
    }

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_ContactObject() {
        // Act
        Test.startTest();
        Map<Id, String> result = RI_ObjectUtils.getAllRecordTypeDeveloperNames('Contact');
        Test.stopTest();

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assert(result.size() > 0, 'Should return at least one record type developer name for Contact object');

        // Verify that we get developer names for Contact object
        Boolean hasLeadRecordType = false;
        for (String developerName : result.values()) {
            if (developerName == 'Lead') {
                hasLeadRecordType = true;
                break;
            }
        }
        System.assert(hasLeadRecordType, 'Should contain Lead record type developer name');
    }

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_EmptyString() {
        // Act
        Map<Id, String> result = RI_ObjectUtils.getAllRecordTypeDeveloperNames('');

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty map for empty string');
    }

    @IsTest
    static void testGetAllRecordTypeDeveloperNames_NullString() {
        // Act
        Map<Id, String> result = RI_ObjectUtils.getAllRecordTypeDeveloperNames(null);

        // Assert
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty map for null string');
    }
}
