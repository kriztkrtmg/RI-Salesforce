@IsTest
public with sharing class RI_AddressUtility_TEST {
    @IsTest
    private static void testGetStateNameFromCode() {
        System.assertEquals('Georgia', RI_AddressUtility.getStateNameFromCode('GA'), 'State code should match its associated name');
    }
}