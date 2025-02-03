public class RI_TaskSaveCancellationScheduler {
    public static void scheduleJob() {
        String cronExpression = '0 50 08 * * ?'; 
        String jobName = 'RI_TaskSaveCancellation_Job';
        System.schedule(jobName, cronExpression, new RI_TaskSaveCancellation());
    }
}