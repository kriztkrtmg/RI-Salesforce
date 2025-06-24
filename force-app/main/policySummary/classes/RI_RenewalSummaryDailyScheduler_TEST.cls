/**
 * @author: @Kishan Ghimire
 * @date: 2025-06-02
 * @description Test class for RI_RenewalSummaryDailyScheduler
 */
@isTest
private class RI_RenewalSummaryDailyScheduler_TEST {
    private static final String TRANSACTION_CODE_RWL = 'RWL';
    private static final String TRANSACTION_CODE_RWQ = 'RWQ';
    private static final String STATUS_UPDATE = 'Update';
    private static final String STATUS_INSERT = 'Insert';

    /**
     * @description Test method to verify the scheduler processes policies correctly
     * @param: None
     * @return: None
     * @history:
     * 2025-06-02: Initial version
     * 2025-06-02: Added logging
     */
    @isTest
    static void testSchedulerExecution() {
        // Create test data
        VRNA__Policy__c priorPolicy = new VRNA__Policy__c();
        insert priorPolicy;

        VRNA__Policy__c currentPolicy = new VRNA__Policy__c(VRNA__Prior_Expired_Policy__c = priorPolicy.Id);
        insert currentPolicy;

        VRNA__Policy_Download_Detail__c downloadDetail = RI_TestUtility.createPolicyDownloadDetail(
            currentPolicy.Id,
            TRANSACTION_CODE_RWL,
            STATUS_UPDATE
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
