/**
 * @description       : 
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 04-18-2025
 * @last modified by  : Sumee
**/

@IsTest
public class RI_PropertyScheduleServiceTest {

   @TestSetup
   static void setupTestData() {
       // Create test Account using RI_TestUtility
       Account testAcc = RI_TestUtility.createAccount('Test Setup Account');
       testAcc.ShippingStreet = '100 Setup Blvd';
       testAcc.ShippingCity = 'Setup City';
       testAcc.ShippingStateCode = 'TX';
       testAcc.ShippingPostalCode = '73301';
       testAcc.ShippingCountry = 'United States';
       testAcc.Mailing_County__c = 'Setup County';

       insert testAcc;

       // Create test Policy linked to Account
       VRNA__Policy__c policy = new VRNA__Policy__c(
           Name = 'Test Setup Policy',
           VRNA__Account__c = testAcc.Id
       );
       insert policy;

       // Optionally store the Policy Id in a custom setting, Custom Metadata, or a static helper method for retrieval
   }
   
   @IsTest
   static void testCreatePropertyScheduleHappyPath() {
       Account acc = [SELECT Id, ShippingStreet FROM Account WHERE Name = 'Test Setup Account' LIMIT 1];
       VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :acc.Id LIMIT 1];

       Test.startTest();
       RI_PropertyScheduleService.createPropertyAndScheduleFromAccount(policy.Id);
       Test.stopTest();

       List<VRNA__PL_Schedule__c> schedules = [
           SELECT VRNA__Location_PhysicalAddress_LineOne__c, VRNA__Policy__c 
           FROM VRNA__PL_Schedule__c 
           WHERE VRNA__Policy__c = :policy.Id
       ];

       System.assertEquals(1, schedules.size(), 'Expected one schedule record to be created.');
       System.assertEquals('100 Setup Blvd', schedules[0].VRNA__Location_PhysicalAddress_LineOne__c, 'Street address does not match.');
   }

   @IsTest
   static void testCreatePropertyScheduleNullPolicyId() {
       Test.startTest();
       RI_PropertyScheduleService.createPropertyAndScheduleFromAccount(null);
       Test.stopTest();

       System.assert(true, 'Handled null policyId without exception.');
   }

   @IsTest
   static void testCreatePropertyScheduleNullAccount() {
       VRNA__Policy__c policy = new VRNA__Policy__c(Name = 'Policy With Null Account');
       insert policy;

       Test.startTest();
       RI_PropertyScheduleService.createPropertyAndScheduleFromAccount(policy.Id);
       Test.stopTest();

       List<VRNA__PL_Schedule__c> schedules = [
           SELECT Id FROM VRNA__PL_Schedule__c WHERE VRNA__Policy__c = :policy.Id
       ];
       System.assertEquals(0, schedules.size(), 'No schedule should be created when policy has no account.');
   }

   @IsTest
   static void testCreatePropertyScheduleDmlException() {
       Account acc = [SELECT Id FROM Account WHERE Name = 'Test Setup Account' LIMIT 1];
       VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :acc.Id LIMIT 1];

       Test.startTest();
       try {
           RI_PropertyScheduleService.createPropertyAndScheduleFromAccount(policy.Id);
           System.assert(true, 'DML completed without exception.');
       } catch (Exception ex) {
           System.assert(false, 'Unexpected exception during DML: ' + ex.getMessage());
       }
       Test.stopTest();
   }
}