/**
 * @description Test class for RI_WebsiteLeadAssignmentSelector.
 *              Covers getWebsiteLeadAssignmentByState with positive, negative,
 *              and mocked-data scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_WebsiteLeadAssignmentSelector_TEST {
    @TestSetup
    static void setup() {
        User testUser = RI_TestUtility.createAdminUser();

        Website_Lead_Assignment__c assignment = new Website_Lead_Assignment__c(
            Insured_State__c = 'GA',
            Lead_Assignee__c = testUser.Id
        );
        insert assignment;
    }

    @isTest
    static void testGetWebsiteLeadAssignmentByStatePositive() {
        Test.startTest();
        List<Website_Lead_Assignment__c> result = RI_WebsiteLeadAssignmentSelector.getWebsiteLeadAssignmentByState(
            'GA'
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 assignment for GA state');
        System.assertEquals('GA', result[0].Insured_State__c, 'State mismatch');
    }

    @isTest
    static void testGetWebsiteLeadAssignmentByStateNotFound() {
        Test.startTest();
        List<Website_Lead_Assignment__c> result = RI_WebsiteLeadAssignmentSelector.getWebsiteLeadAssignmentByState(
            'ZZ'
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 assignments for unknown state');
    }

    @isTest
    static void testGetWebsiteLeadAssignmentByStateWithMockedData() {
        Website_Lead_Assignment__c mockAssignment = new Website_Lead_Assignment__c(Insured_State__c = 'TX');
        RI_WebsiteLeadAssignmentSelector.mockedData = new List<Website_Lead_Assignment__c>{ mockAssignment };

        Test.startTest();
        List<Website_Lead_Assignment__c> result = RI_WebsiteLeadAssignmentSelector.getWebsiteLeadAssignmentByState(
            'TX'
        );
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked assignment');
        System.assertEquals('TX', result[0].Insured_State__c, 'Mocked state mismatch');
    }

    @isTest
    static void testGetWebsiteLeadAssignmentByStateNullState() {
        RI_WebsiteLeadAssignmentSelector.mockedData = new List<Website_Lead_Assignment__c>();

        Test.startTest();
        List<Website_Lead_Assignment__c> result = RI_WebsiteLeadAssignmentSelector.getWebsiteLeadAssignmentByState(
            null
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 assignments for null state');
    }
}
