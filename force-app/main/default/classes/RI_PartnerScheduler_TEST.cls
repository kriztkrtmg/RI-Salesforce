/*
 * @date: 2025-08-20
 * @description: Test class for RI_PartnerScheduler
 */
@IsTest
public class RI_PartnerScheduler_TEST {
    /**
     * @description : Setup test data
     */
    @TestSetup
    static void setupTestData() {
        // Create test partners
        List<Partner__c> testPartners = new List<Partner__c>();

        Partner__c partner1 = RI_TestUtility.createPartner();
        partner1.Name = 'Test Partner Nurturing';
        partner1.Stage__c = 'Nurturing';
        testPartners.add(partner1);

        Partner__c partner2 = RI_TestUtility.createPartner();
        partner2.Name = 'Test Partner Inactive';
        partner2.Stage__c = 'Inactive';
        partner2.Partner_Bank__c = true;
        testPartners.add(partner2);

        Partner__c partner3 = RI_TestUtility.createPartner();
        partner3.Name = 'Test Partner Dropped';
        partner3.Stage__c = 'Dropped';
        partner3.Reason__c = 'Consistently Low-Quality Referrals';
        testPartners.add(partner3);

        Partner__c partner4 = RI_TestUtility.createPartner();
        partner4.Name = 'Test Partner Active';
        partner4.Stage__c = 'Active';
        partner4.Partner_Bank__c = true;
        testPartners.add(partner4);

        insert testPartners;

        List<Partner__c> partners = [
            SELECT Id, Name
            FROM Partner__c
            LIMIT 10
        ];

        List<Account> testAccounts = new List<Account>();
        for (Partner__c partner : partners) {
            Account testAccount = RI_TestUtility.createAccount('Test Account for ' + partner.Name);
            testAccount.Partner__c = partner.Id;
            testAccounts.add(testAccount);
        }
        insert testAccounts;

        List<Account> accounts = [
            SELECT Id
            FROM Account
            WHERE Partner__c IN :partners
        ];

        List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
        for (Account account : accounts) {
            VRNA__Policy__c testPolicy = RI_TestUtility.createWrittenPolicy(account.Id, false);
            testPolicy.Date_Bound__c = Date.today().addDays(-7);
            testPolicies.add(testPolicy);
        }
        insert testPolicies;

        List<Event> testEvents = new List<Event>();
        for (Partner__c partner : partners) {
            Event testEvent = RI_TestUtility.createEvent(partner.Id);
            testEvents.add(testEvent);
        }
        insert testEvents;

        List<Task> testTasks = new List<Task>();
        for (Partner__c partner : partners) {
            Task testTask = RI_TestUtility.createTask(partner.Id);
            testTasks.add(testTask);
        }
        insert testTasks;
    }

    /**
     * @description : Test batch execution scheduler
     */
    @IsTest
    static void testBatchExecutionScheduler() {
        Test.startTest();
        RI_PartnerScheduler scheduler = new RI_PartnerScheduler();
        Database.executeBatch(scheduler);
        Test.stopTest();

        List<Partner__c> partners = [
            SELECT Id, Total_Accounts_Referred__c, Total_Activities_Done__c, Total_Referred_Policies_Bound__c
            FROM Partner__c
            WHERE Stage__c IN ('Nurturing', 'Active')
        ];

        System.assertEquals(2, partners.size(), 'There should be 2 partners');
        for (Partner__c partner : partners) {
            System.assertEquals(1, partner.Total_Accounts_Referred__c, 'Total Accounts Referred should be 1');
            System.assertEquals(2, partner.Total_Activities_Done__c, 'Total Activities Done should be 2');
            System.assertEquals(
                1,
                partner.Total_Referred_Policies_Bound__c,
                'Total Referred Policies Bound should be 1'
            );
        }
    }

    /**
     * @description : Test schedulable execution
     */
    @IsTest
    static void testSchedulableExecution() {
        Test.startTest();

        RI_PartnerScheduler scheduler = new RI_PartnerScheduler();
        String cronExpression = '0 0 2 * * ?'; // Daily at 2 AM

        String jobId = System.schedule('Test Partner Scheduler', cronExpression, scheduler);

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
}
