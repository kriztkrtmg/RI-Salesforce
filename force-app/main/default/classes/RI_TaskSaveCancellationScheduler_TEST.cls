/**
 * @description       : Test for RI_TaskSaveCancellationScheduler
 * @author            : Prakash
 * @last modified on  : 02-06-2025
**/
@isTest
public class RI_TaskSaveCancellationScheduler_TEST {
	@isTest
	static void testScheduleJob() {
		Test.startTest();
		RI_TaskSaveCancellationScheduler.scheduleJob();
		Test.stopTest();
		List<CronTrigger> scheduledJobs = [
			SELECT Id, CronExpression, State, NextFireTime
			FROM CronTrigger
			WHERE CronJobDetail.Name = 'RI_TaskSaveCancellation_Job'
		];

		System.assertEquals(1, scheduledJobs.size(), 'The job should be scheduled once.');
		System.assertEquals('0 50 08 * * ?', scheduledJobs[0].CronExpression, 'The cron expression should match.');
		System.assertEquals('WAITING', scheduledJobs[0].State, 'The job should be in a waiting state.');
		Datetime expectedNextFireTime = Datetime.newInstance(
			System.today().year(),
			System.today().month(),
			System.today().day(),
			08,
			50,
			0
		);
		if (System.now() >= expectedNextFireTime) {
			expectedNextFireTime = expectedNextFireTime.addDays(1);
		}
		System.assertEquals(
			expectedNextFireTime,
			scheduledJobs[0].NextFireTime,
			'The next fire time should match 8:50 AM.'
		);
	}
}
