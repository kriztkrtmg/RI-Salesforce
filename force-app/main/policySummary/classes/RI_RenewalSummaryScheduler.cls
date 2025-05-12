/**
 * Start method for batch processing. It returns a query locator to fetch the list of policies.
 *
 * @param batchableContext - Context for the batch job execution.
 * @return Database.QueryLocator - The query locator used to fetch the data.
 */
public class RI_RenewalSummaryScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable, Database.AllowsCallouts {
	List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
	private Set<Id> policyIds;
	public static final String ERROR_MESSAGE = 'Token could not be generated';

	/**
	 * Constructor to accept a Set of Policy Ids
	 * @param policyIds Set of VRNA__Policy__c Ids to include in the batch processing
	 */
	public RI_RenewalSummaryScheduler(Set<Id> policyIds) {
		this.policyIds = policyIds;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		System.debug('Batch Start Method Invoked');
		return Database.getQueryLocator(
			[
				SELECT Id, VRNA__Prior_Expired_Policy__c
				FROM VRNA__Policy__c
				WHERE Id IN :policyIds AND VRNA__Prior_Expired_Policy__c != NULL
			]
		);
	}

	/**
	 * Executes the batch process. This method will be called after fetching the data in the start method.
	 *
	 * @param bc - The context of the batch execution.
	 * @param policies - The list of policies to be processed.
	 */
	public void execute(Database.BatchableContext bc, List<SObject> policies) {
		System.debug('Executing batch for ' + policies.size() + ' policies');

		Map<String, List<String>> requestBody = new Map<String, List<String>>();

		RI_Kaleidoscope_Creds__c settings = RI_Kaleidoscope_Creds__c.getOrgDefaults();
		if (
			settings == null ||
			String.isBlank(settings.username__c) ||
			String.isBlank(settings.password__c) ||
			String.isBlank(settings.url__c)
		) {
			Logger.error(
				'Missing credentials in RI_Kaleidoscope_Creds__c. username__c=' +
					settings?.username__c +
					', password__c=' +
					settings?.password__c
			);
			throw new AuraHandledException(ERROR_MESSAGE);
		}

		for (VRNA__Policy__c policy : (List<VRNA__Policy__c>) policies) {
			if (policy.Id != policy.VRNA__Prior_Expired_Policy__c) {
				List<String> policyList = new List<String>();
				policyList.add(policy.VRNA__Prior_Expired_Policy__c);
				policyList.add(policy.Id);
				requestBody.put('policy_ids', policyList);
				String requestBodyString = JSON.serializePretty(requestBody);

				RI_KaleidoscopeSummaryResponse.Data response = RI_RenewalSummaryCalloutService.callOut(
					requestBodyString,
					settings
				);
				Logger.info('RI_PolicySummaryScheduler: Received ' + response + ' response(s) from Kaleidoscope.');

				if (response != null) {
					policiesToUpdate.add(
						new VRNA__Policy__c(Id = policy.Id, Renewal_Summary__c = response.comparison_result)
					);
				}
			}
		}
	}

	/**
	 * Final method executed after all batches have been processed.
	 *
	 * This method logs the summary request payloads, performs an external callout to the Kaleidoscope
	 * API to retrieve policy summaries, and updates the corresponding policy records in Salesforce
	 * with the retrieved human-readable summaries.
	 *
	 * @param BC Database.BatchableContext object that provides context about the batch job.
	 */
	public void finish(Database.BatchableContext bc) {
		// Perform DML update on valid policy records
		if (!policiesToUpdate.isEmpty()) {
			Logger.info('RI_RenewalSummaryScheduler: Updating ' + policiesToUpdate.size() + ' policy record(s).');
			Database.update(policiesToUpdate, false);
		} else {
			Logger.info('RI_RenewalSummaryScheduler: No valid policies to update.');
		}

		// Persist the log entry
		Logger.saveLog();
	}

	// Schedulable method
	public void execute(SchedulableContext sc) {
		Database.executeBatch(this, 100);
	}
}
