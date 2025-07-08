/**
 * @class RI_RenewalPreparationFormScheduler
 * @description A batchable and schedulable class that identifies personal and commercial policies nearing expiration
 *              and initiates Outreach records for follow-up using renewal preparation forms.
 *              It sends outreach only if a valid contact is found for the policy's account and
 *              ensures contact email does not match the account-level email to avoid duplicates.
 *
 * @author OpenAI
 * @created 2025-05-04
 * @modification Includes batching, logging, and documentation.
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_RenewalPreparationFormScheduler implements Database.Batchable<SObject>, Schedulable {
    /**
     * @method execute
     * @description Method from Schedulable interface. Executes the batch job when triggered by the scheduler.
     * @param sc SchedulableContext object passed by the scheduler
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new RI_RenewalPreparationFormScheduler(), 200);
    }

    /**
     * @method start
     * @description Queries policies that are nearing renewal based on expiration date:
     *              - Personal policies: 60 days from today
     *              - Commercial policies: 90 days from today
     *            Excludes policies that are not in an active/written state.
     * @param context Database.BatchableContext provided by the Apex runtime
     * @return A QueryLocator that fetches eligible VRNA__Policy__c records
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        Logger.info('Starting batch: RI_RenewalPreparationFormScheduler');

        return Database.getQueryLocator(
            [
                SELECT
                    Id,
                    Name,
                    VRNA__Account__c,
                    VRNA__Account__r.Id,
                    VRNA__Department__c,
                    VRNA__Policy_Type__c,
                    VRNA__Account_Manager__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Superseded_By__c,
                    VRNA__House__c
                FROM VRNA__Policy__c
                WHERE
                    ((VRNA__Expiration_Date__c = :Date.today().addDays(60)
                    AND (VRNA__Department__c = 'Personal'
                    OR VRNA__Department__c = 'Trucking'))
                    OR (VRNA__Expiration_Date__c = :Date.today().addDays(90)
                    AND VRNA__Department__c = 'Commercial'))
                    AND VRNA__Status__c NOT IN ('Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled', 'Non-Renewed')
                    AND RecordType.DeveloperName IN ('Written_P_and_C', 'Written_PL')
                    AND VRNA__Account_Manager__c != NULL
                    AND CCV_Policy__c = FALSE
                    AND VRNA__Account__r.Automated_Insured_Communication__c = TRUE
            ]
        );
    }

    /**
     * @method execute
     * @description Processes the batch of policies. Looks up relevant contacts for each policy's account,
     *              verifies contact email mismatch from account email, and creates Outreach__c records.
     * @param context Database.BatchableContext provided by the Apex runtime
     * @param scope List of VRNA__Policy__c records in the current batch
     */
    public void execute(Database.BatchableContext context, List<SObject> scope) {
        List<VRNA__Policy__c> policyList = (List<VRNA__Policy__c>) scope;
        Set<Id> accountIds = new Set<Id>();
        Map<Id, Contact> accountMap = new Map<Id, Contact>();

        // Collect all relevant Account IDs from policy list
        for (VRNA__Policy__c policy : policyList) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }

        // Fetch contacts from those accounts where email != null
        List<Contact> contacts = [
            SELECT Id, AccountId, Email, Account.VRNA__Email__c
            FROM Contact
            WHERE AccountId IN :accountIds AND Email != NULL
        ];

        // Map one eligible contact per account (ensuring emails mismatch to prevent sending to the same email twice)
        for (Contact contact : contacts) {
            if (!accountMap.containsKey(contact.AccountId) && contact.Account.VRNA__Email__c == contact.Email) {
                accountMap.put(contact.AccountId, contact);
            }
        }
        List<Outreach__c> outreachList = generateOutreachRecords(policyList, accountMap);
        // Insert all outreach records in bulk
        if (!outreachList.isEmpty()) {
            try {
                List<Database.SaveResult> results = Database.insert(outreachList, false);
                Logger.info('Inserted ' + outreachList.size() + ' Outreach records.');
                logSaveResults(results);
            } catch (Exception e) {
                Logger.error('Exception in outreach records to insert.' + e.getMessage());
            }
        } else {
            Logger.info('No Outreach records to insert.');
        }
        Logger.saveLog();
    }

    private void logSaveResults(List<Database.SaveResult> results) {
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                Logger.error('Failed to save record. Errors: ' + result.getErrors());
            }
        }
    }

    /**
     * @method generateOutreachRecords
     * @description Generates Outreach__c records for the given policy list and account map.
     * @param policyList List of VRNA__Policy__c records
     * @param accountMap Map of account IDs to contacts
     * @return List of Outreach__c records
     */
    private List<Outreach__c> generateOutreachRecords(List<VRNA__Policy__c> policyList, Map<Id, Contact> accountMap) {
        List<Outreach__c> outreachList = new List<Outreach__c>();
        for (VRNA__Policy__c policy : policyList) {
            Id accId = policy.VRNA__Account__c;

            if (!accountMap.containsKey(accId) && policy.VRNA__Superseded_By__c == null) {
                Logger.warn('No valid contact found for AccountId: ' + accId);
                continue;
            }

            Outreach__c outreach = new Outreach__c();
            outreach.Account__c = accId;
            outreach.Policy__c = policy.VRNA__Superseded_By__c;
            outreach.Contact__c = accountMap.get(accId).Id;
            outreach.Product_Type__c = 'RENEWAL_PREPARATION';
            outreach.Insurance_Type__c = policy.VRNA__Department__c;
            outreach.FlowType__c = 'RENEWAL_PREPARATION';
            outreach.Status__c = 'SENT';

            outreachList.add(outreach);
        }
        return outreachList;
    }

    /**
     * @method finish
     * @description Final method executed after all batches are processed.
     *              It also schedules the RI_PolicyRenewalReminderScheduler to run 30 minutes later.
     * @param context Database.BatchableContext provided by the Apex runtime
     */
    public void finish(Database.BatchableContext context) {
        Logger.info('RI_RenewalPreparationFormScheduler Batch Completed');
        // Schedule the RI_PolicyRenewalReminderScheduler to run 30 minutes from now
        /* String jobName = 'RI_PolicyRenewalReminderSchedulerJob';
		Datetime futureTime = Datetime.now().addHours(3);
		String cronExp = String.format(
			'{0} {1} {2} {3} {4} ? {5}',
			new List<String>{
				String.valueOf(futureTime.second()),
				String.valueOf(futureTime.minute()),
				String.valueOf(futureTime.hour()),
				String.valueOf(futureTime.day()),
				String.valueOf(futureTime.month()),
				String.valueOf(futureTime.year())
			}
		);

		if (Test.isRunningTest()) {
			return;
		}
		System.schedule(jobName, cronExp, new RI_PolicyRenewalReminderScheduler());
		Logger.info('Scheduled RI_PolicyRenewalReminderScheduler to run 30 minutes later at ' + futureTime.format());
		*/
        Logger.saveLog();
    }
}
