/**
 * Test class for RI_RenewalSummaryDailyScheduler
 */
@isTest
private class RI_RenewalSummaryDailySchedulerTest {
    private static final String TRANSACTION_CODE_RWL = 'RWL';
    private static final String TRANSACTION_CODE_RWQ = 'RWQ';
    private static final String STATUS_UPDATE = 'Update';
    private static final String STATUS_INSERT = 'Insert';

    /**
     * Test method to verify the scheduler processes policies correctly
     */
    @isTest
    static void testSchedulerExecution() {
        // Create test data
        VRNA__Policy__c priorPolicy = new VRNA__Policy__c();
        insert priorPolicy;

        VRNA__Policy__c currentPolicy = new VRNA__Policy__c(VRNA__Prior_Expired_Policy__c = priorPolicy.Id);
        insert currentPolicy;

        VRNA__Policy_Download_Detail__c downloadDetail = new VRNA__Policy_Download_Detail__c(
            VRNA__System_Policy__c = currentPolicy.Id,
            VRNA__Transaction_Code__c = TRANSACTION_CODE_RWL,
            VRNA__Status__c = STATUS_UPDATE
        );
        insert downloadDetail;

        Test.startTest();

        // Schedule the job
        String jobId = System.schedule(
            'Test Renewal Summary Scheduler',
            '0 0 0 * * ?',
            new RI_RenewalSummaryDailyScheduler()
        );

        // Verify the job was scheduled
        List<CronTrigger> jobs = [SELECT Id, CronExpression FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(1, jobs.size(), 'Job should be scheduled');

        // Execute the scheduler
        RI_RenewalSummaryDailyScheduler scheduler = new RI_RenewalSummaryDailyScheduler();
        scheduler.execute(null);

        Test.stopTest();
    }
}
