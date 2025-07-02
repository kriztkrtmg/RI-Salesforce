/**
 * @description Test class for RI_PartnerBankScheduler
 * @author Sushant Babu Luitel
 * @group
 * @last modified on 07-01-2025
 * @last modified by Sushant Babu Luitel
 */
@IsTest
public class RI_PartnerBankScheduler_TEST {
    /**
     * @description Test data setup method
     */
    @TestSetup
    static void setupTestData() {
        // Create test partners
        List<Partner__c> testPartners = new List<Partner__c>();
        List<Partner__c> partnersToUpdate = new List<Partner__c>();

        // Partner in Nurturing stage with no recent activity (should be returned to Bank)
        Partner__c partner1 = RI_TestUtility.createPartner();
        partner1.Name = 'Test Partner Nurturing';
        partner1.Stage__c = 'Nurturing';
        partner1.Partner_Bank__c = true;
        testPartners.add(partner1);

        // Partner in Inactive stage with no recent activity (should be returned to Bank)
        Partner__c partner2 = RI_TestUtility.createPartner();
        partner2.Name = 'Test Partner Inactive';
        partner2.Stage__c = 'Inactive';
        partner2.Partner_Bank__c = true;
        testPartners.add(partner2);

        // Partner in Nurturing stage with recent activity (should NOT be returned to Bank)
        Partner__c partner3 = RI_TestUtility.createPartner();
        partner3.Name = 'Test Partner Nurturing Active';
        partner3.Stage__c = 'Nurturing';
        partner3.Partner_Bank__c = true;
        testPartners.add(partner3);

        // Partner in Active stage (should NOT be processed)
        Partner__c partner4 = RI_TestUtility.createPartner();
        partner4.Name = 'Test Partner Active';
        partner4.Stage__c = 'Active';
        partner4.Partner_Bank__c = true;
        testPartners.add(partner4);

        // Partner not claimed (should NOT be processed)
        Partner__c partner5 = RI_TestUtility.createPartner();
        partner5.Name = 'Test Partner Unclaimed';
        partner5.Stage__c = 'Nurturing';
        partner5.Claim_Status__c = 'Unclaimed';
        partner5.Partner_Bank__c = true;
        testPartners.add(partner5);

        insert testPartners;

        partner1.Claim_Status__c = 'Claimed';
        partnersToUpdate.add(partner1);
        partner2.Claim_Status__c = 'Claimed';
        partnersToUpdate.add(partner2);
        partner3.Claim_Status__c = 'Claimed';
        partnersToUpdate.add(partner3);
        partner4.Claim_Status__c = 'Claimed';
        partnersToUpdate.add(partner4);

        update partnersToUpdate;

        // add a recent lead for one partner to simulate activity
        Partner__c partnerWithActivity = [
            SELECT Id
            FROM Partner__c
            WHERE Name = 'Test Partner Nurturing Active'
            LIMIT 1
        ];

        Account testLead = new Account(Name = 'Test Lead', Partner__c = partnerWithActivity.Id);
        insert testLead;
    }

    /**
     * @description Test the batch execution with partners that should be returned to Bank
     */
    @IsTest
    static void testBatchExecuteReturnsPartnersToBank() {
        Test.startTest();

        RI_PartnerBankScheduler scheduler = new RI_PartnerBankScheduler();
        Database.executeBatch(scheduler);

        Test.stopTest();

        // Verify that partners in Nurturing/Inactive with no activity were returned to Bank
        List<Partner__c> returnedPartners = [
            SELECT Id, Name, Claim_Status__c, Stage__c, OwnerId
            FROM Partner__c
            WHERE Name IN ('Test Partner Nurturing', 'Test Partner Inactive')
        ];
        User systemUser = [
            SELECT Id, ProfileId, Profile.Name, Name
            FROM User
            WHERE Profile.Name = 'System Administrator' AND Name = 'Renegade System'
            LIMIT 1
        ];

        System.assertEquals(2, returnedPartners.size(), 'Expected 2 partners to be returned to Bank');

        for (Partner__c partner : returnedPartners) {
            System.assertEquals(
                'Unclaimed',
                partner.Claim_Status__c,
                'Partner should be returned to Bank with Unclaimed status'
            );
            System.assertEquals(systemUser.Id, partner.OwnerId, 'Partner owner should be set to Renegade System');
        }

        // Verify that partner with recent activity was NOT returned to Bank
        Partner__c activePartner = [
            SELECT Id, Claim_Status__c, OwnerId
            FROM Partner__c
            WHERE Name = 'Test Partner Nurturing Active'
            LIMIT 1
        ];

        System.assertEquals(
            'Claimed',
            activePartner.Claim_Status__c,
            'Partner with recent activity should remain claimed'
        );
    }

    /**
     * @description Test the start method query
     */
    @IsTest
    static void testStartMethodQuery() {
        Test.startTest();

        RI_PartnerBankScheduler scheduler = new RI_PartnerBankScheduler();
        Database.QueryLocator queryLocator = scheduler.start(null);

        Test.stopTest();

        // Execute the query to verify it returns the correct records
        List<Partner__c> queriedPartners = Database.query(queryLocator.getQuery());

        // Should return 3 partners: 2 in Nurturing, 1 in Inactive (all claimed and Partner_Bank__c = true)
        System.assertEquals(
            3,
            queriedPartners.size(),
            'Query should return partners in Nurturing or Inactive stages that are claimed'
        );

        for (Partner__c partner : queriedPartners) {
            System.assertEquals('Claimed', partner.Claim_Status__c, 'All queried partners should be claimed');
            System.assertEquals(true, partner.Partner_Bank__c, 'All queried partners should be Partner Bank partners');
            System.assert(
                partner.Stage__c == 'Nurturing' || partner.Stage__c == 'Inactive',
                'All queried partners should be in Nurturing or Inactive stage'
            );
        }
    }

    /**
     * @description Test the schedulable execution
     */
    @IsTest
    static void testSchedulableExecution() {
        Test.startTest();

        RI_PartnerBankScheduler scheduler = new RI_PartnerBankScheduler();
        String cronExpression = '0 0 2 * * ?'; // Daily at 2 AM

        String jobId = System.schedule('Test Partner Bank Scheduler', cronExpression, scheduler);

        Test.stopTest();

        // Verify the job was scheduled
        System.assertNotEquals(null, jobId, 'Job should be scheduled successfully');

        // Verify the scheduled job exists
        List<CronTrigger> scheduledJobs = [
            SELECT Id, CronExpression, State
            FROM CronTrigger
            WHERE Id = :jobId
        ];

        System.assertEquals(1, scheduledJobs.size(), 'Scheduled job should exist');
        System.assertEquals(cronExpression, scheduledJobs[0].CronExpression, 'Cron expression should match');
    }

    /**
     * @description Test edge case with empty partner list
     */
    @IsTest
    static void testEmptyPartnerList() {
        // Delete all test data to create empty scenario
        delete [SELECT Id FROM Partner__c];
        delete [SELECT Id FROM Account];

        Test.startTest();

        RI_PartnerBankScheduler scheduler = new RI_PartnerBankScheduler();
        Database.executeBatch(scheduler);

        Test.stopTest();

        // No exceptions should be thrown, and no records should be updated
        System.assertEquals(0, [SELECT COUNT() FROM Partner__c], 'No partners should exist after cleanup');
    }

    /**
     * @description Test partner with old lead activity (30+ days ago)
     */
    @IsTest
    static void testPartnerWithOldActivity() {
        // Create a partner
        Partner__c testPartner = new Partner__c(
            Name = 'Test Partner Old Activity',
            Stage__c = 'Nurturing',
            Claim_Status__c = 'Claimed',
            Partner_Bank__c = true
        );
        insert testPartner;

        // Create an old lead (simulate activity from 35 days ago)
        Account oldLead = new Account(Name = 'Old Test Lead', Partner__c = testPartner.Id);
        insert oldLead;

        // Update the lead's created date to 35 days ago using Test.setCreatedDate
        Test.setCreatedDate(oldLead.Id, Date.today().addDays(-35));

        Test.startTest();

        RI_PartnerBankScheduler scheduler = new RI_PartnerBankScheduler();
        Database.executeBatch(scheduler);

        Test.stopTest();

        // Partner should be returned to Bank since lead is older than 30 days
        Partner__c updatedPartner = [
            SELECT Id, Claim_Status__c, OwnerId, Last_Claimed_Date__c
            FROM Partner__c
            WHERE Id = :testPartner.Id
            LIMIT 1
        ];

        User systemUser = [
            SELECT Id, ProfileId, Profile.Name, Name
            FROM User
            WHERE Profile.Name = 'System Administrator' AND Name = 'Renegade System'
            LIMIT 1
        ];

        System.assertEquals(
            'Unclaimed',
            updatedPartner.Claim_Status__c,
            'Partner with old activity should be returned to Bank'
        );
        System.assertEquals(systemUser.Id, updatedPartner.OwnerId, 'Partner owner should be set to Renegade System');
        System.assertEquals(null, updatedPartner.Last_Claimed_Date__c, 'Last claimed date should be cleared');
    }
}
