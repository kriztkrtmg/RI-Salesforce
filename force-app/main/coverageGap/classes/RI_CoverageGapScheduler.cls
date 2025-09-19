/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description This class is used to process coverage gap analysis for policies in batches.
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public class RI_CoverageGapScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable, Database.AllowsCallouts {
	private Set<Id> policyIds;
	public static final String ERROR_MESSAGE = 'Coverage gap analysis API settings not configured';

	/**
	 * @description Constructor to accept a Set of Policy Ids
	 * @param policyIds Set of VRNA__Policy__c Ids to include in the batch processing
	 */
	public RI_CoverageGapScheduler(Set<Id> policyIds) {
		this.policyIds = policyIds;
	}

	/**
	 * @description Start method to fetch the policy details
	 * @param batchableContext - The context of the batch execution.
	 * @return Database.QueryLocator - The query locator for the policy details.
	 */
	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		Logger.info('Coverage Gap Analysis Batch Start Method Invoked');
		if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
			return null;
		}
		return Database.getQueryLocator(
			[
				SELECT
					Id,
					CCV_Policy__c,
					VRNA__Account__c,
					VRNA__Status__c,
					VRNA__Policy_Number__c,
					VRNA__Account__r.VRNA__First_Name__c,
					VRNA__Account__r.VRNA__Last_Name__c,
					VRNA__Account__r.BillingStreet,
					VRNA__Account__r.BillingCity,
					VRNA__Account__r.BillingState,
					VRNA__Account__r.BillingPostalCode,
					Name,
					VRNA__Account__r.Name,
					VRNA__Department__c,
					VRNA__Policy_Type__c,
					VRNA__Effective_Date__c,
					VRNA__Expiration_Date__c,
					VRNA__Account__r.ShippingStreet,
					VRNA__Account__r.ShippingCity,
					VRNA__Account__r.ShippingState,
					VRNA__Account__r.ShippingPostalCode,
					Pay_Mode__c,
					Payment_Type__c,
					VRNA__Billing_Frequency__c,
					VRNA__Billing_Type__c,
					VRNA__Target_Premium__c,
					Owner.Name,
					VRNA__Primary_Producer__r.Name,
					VRNA__Primary_Producer__r.Email,
					VRNA__Primary_Producer__r.Phone,
					VRNA__Account_Manager__r.Name,
					VRNA__Account_Manager__r.Email,
					VRNA__Account_Manager__r.Phone,
					VRNA__Account_Manager__r.IsActive,
					VRNA__Cancellation_Reason__c,
					VRNA__Cancellation_Date__c,
					VRNA__Billing_Company__r.Name,
					VRNA__Billing_Company__r.BillingStreet,
					VRNA__Billing_Company__r.BillingCity,
					VRNA__Billing_Company__r.BillingState,
					VRNA__Billing_Company__r.BillingPostalCode,
					VRNA__Billing_Company__r.ShippingStreet,
					VRNA__Billing_Company__r.ShippingCity,
					VRNA__Billing_Company__r.ShippingState,
					VRNA__Billing_Company__r.ShippingPostalCode,
					VRNA__Billing_Company__r.Mailing_Address__Street__s,
					VRNA__Billing_Company__r.Mailing_Address__PostalCode__s,
					VRNA__Billing_Company__r.Mailing_Address__StateCode__s,
					VRNA__Billing_Company__r.Mailing_Address__City__s,
					VRNA__Billing_Company__r.Payment_Link__c,
					RecordType.Name,
					RecordType.DeveloperName,
					Policy_Term__c,
					VRNA__Issuing_Carrier__r.Name,
					VRNA__Address_1__c,
					VRNA__Address_2__c,
					VRNA__City__c,
					VRNA__State_txt__c,
					VRNA__Postal_Code__c,
					VRNA__Annualized_Premium__c,
					Customer_Service_Representative__r.Name,
					Customer_Service_Representative__r.IsActive
				FROM VRNA__Policy__c
				WHERE Id IN :policyIds
			]
		);
	}

	/**
	 * @description Executes the batch process. This method will be called after fetching the data in the start method.
	 *
	 * @param bc - The context of the batch execution.
	 * @param policyList - The list of policies to be processed.
	 */
	public void execute(Database.BatchableContext bc, List<SObject> policyList) {
		Logger.info('Executing coverage gap analysis batch for ' + policyList.size() + ' policies');
		List <VRNA__Policy__c> policies = (List<VRNA__Policy__c>) policyList;
		

		RI_CoverageQueryService queryService = new RI_CoverageQueryService();

		Map<Id, String> coverageRequestBodies = new Map<Id, String>();
		for (VRNA__Policy__c p : policies) {
            RI_PolicyDetailsResponse details = queryService.getPolicyDetails(p);
            String jsonBody = RI_CoverageMapper.buildCoverageJson(details);
            coverageRequestBodies.put(p.Id, jsonBody);
        }

		if (coverageRequestBodies.size() > 0) {
			performCallouts(coverageRequestBodies);
		}
	}

	/**
	 * @description Performs coverage gap analysis callouts for the given request bodies.
	 * This method calls the coverage gap analysis API and updates the corresponding policy records
	 * with the retrieved coverage gap analysis responses.
	 *
	 * @param coverageRequestBodies The map of policy Ids to their coverage gap analysis request bodies.
	*/
	public void performCallouts(Map<Id, String> coverageRequestBodies) {
		Logger.info('Calling coverage gap analysis for ' + coverageRequestBodies.size() + ' policies.');

		RI_Kaleidoscope_Creds__c settings = validateSettings();
		List<RI_CoverageGapResponse.Data> responses = RI_CoverageGapCalloutService.callOut(coverageRequestBodies, settings);

		if (responses == null || responses.isEmpty()) {
			Logger.warn('No responses received from Kaleidoscope.');
			Logger.saveLog();
			return;
		}

		List<VRNA__Policy__c> policiesToUpdate = processResponses(responses);

		if (policiesToUpdate.isEmpty()) {
			Logger.info('No valid policies to update.');
			Logger.saveLog();
			return;
		}

		Logger.info('Updating ' + policiesToUpdate.size() + ' policy record(s).');
		List<Database.SaveResult> results = Database.update(policiesToUpdate, false);
		handleSaveResults(results);

		Logger.saveLog();
	}

	/**
	 * @description Validates that Kaleidoscope settings are configured.
	 * @return RI_Kaleidoscope_Creds__c The validated settings.
	 * @throws AuraHandledException if settings are missing or invalid.
	*/
	private RI_Kaleidoscope_Creds__c validateSettings() {
		RI_Kaleidoscope_Creds__c settings = RI_Kaleidoscope_Creds__c.getOrgDefaults();
		if (settings == null || 
			String.isBlank(settings.username__c) || 
			String.isBlank(settings.password__c) || 
			String.isBlank(settings.url__c)) {
			Logger.error(
				'Missing credentials in RI_Kaleidoscope_Creds__c. username__c=' +
					settings?.username__c +
					', password__c=' +
					settings?.password__c
			);
			throw new AuraHandledException(ERROR_MESSAGE);
		}
		return settings;
	}

	/**
	 * @description Processes API responses and builds policy update list.
	 * @param responses List of coverage gap analysis responses.
	 * @return List of VRNA__Policy__c records ready to update.
	*/
	private List<VRNA__Policy__c> processResponses(List<RI_CoverageGapResponse.Data> responses) {
		List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

		for (RI_CoverageGapResponse.Data response : responses) {
			if (String.isBlank(response.policy_id)) {
				Logger.warn('Skipped response due to missing policy_id: ' + JSON.serialize(response));
				continue;
			}
			policiesToUpdate.add(new VRNA__Policy__c(
				Id = response.policy_id,
				Coverage_Gap_Analysis_Response__c = JSON.serialize(response)
			));
			Logger.info('Prepared update for Policy ID: ' + response.policy_id);
		}
		return policiesToUpdate;
	}

	/**
	 * @description Handles the save results of the policy updates.
	 * @param results - The list of save results.
	 */
	private void handleSaveResults(List<Database.SaveResult> results) {
		for (Database.SaveResult result : results) {
			if (!result.isSuccess()) {
				Logger.error('RI_CoverageGapScheduler: Failed to save record. Errors: ' + result.getErrors());
			}
		}
	}

	/**
	 * @description Finishes the batch execution.
	 * @param bc - The context of the batch execution.
	 */
	public void finish(Database.BatchableContext bc) {
		Logger.info('RI_CoverageGapScheduler: Finished batch execution.');
		Logger.saveLog();
	}

	/**	
	 * @description Schedulable method to execute the batch.
	 * @param sc - The context of the schedulable execution.
	 */
	public void execute(SchedulableContext sc) {
		Database.executeBatch(this, 100);
	}
}
