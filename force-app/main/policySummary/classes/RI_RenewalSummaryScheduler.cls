/**
 * @description Batch class to process policy renewal or comparison summaries
 * This class handles both renewal and comparison summary generation by calling an external API
 * and updating policy records with the results
 */
public class RI_RenewalSummaryScheduler implements Database.Batchable<SObject>, Database.Stateful, Schedulable, Database.AllowsCallouts {
    private Set<Id> policyIds;
    private String summaryType;
    private List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();

    // Constants for summary types
    private static final String TYPE_RENEWAL = 'RENEWAL';
    private static final String TYPE_COMPARE = 'COMPARE';

    /**
     * @description Constructor to initialize batch with policy IDs and summary type
     * @param policyIds Set of policy IDs to be processed
     * @param summaryType Type of summary to generate (RENEWAL or COMPARE)
     */
    public RI_RenewalSummaryScheduler(Set<Id> policyIds, String summaryType) {
        this.policyIds = policyIds;
        this.summaryType = summaryType;
    }

    /**
     * @description Start method for batch processing
     * Returns a query locator to fetch policies with prior expired policies
     *
     * @param bc Batchable context
     * @return Database.QueryLocator Query locator for policies that need processing
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Logger.info('Batch Start Method Invoked');

        if (summaryType == TYPE_RENEWAL || summaryType == TYPE_COMPARE) {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                return null;
            }
            return Database.getQueryLocator(
                [
                    SELECT Id, VRNA__Prior_Expired_Policy__c
                    FROM VRNA__Policy__c
                    WHERE Id IN :policyIds AND VRNA__Prior_Expired_Policy__c != NULL
                ]
            );
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return null;
        }
        return Database.getQueryLocator('SELECT Id FROM VRNA__Policy__c WHERE Id = null'); // Avoid returning null
    }

    /**
     * @description Execute method to process a batch of policies
     * Processes each policy by making callouts to external service
     *
     * @param bc Batchable context
     * @param scope List of policies to process in this batch
     */
    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        Logger.info('Executing batch for ' + scope.size() + ' policies');
        if (scope == null || scope.isEmpty()) {
            return;
        }

        RI_Kaleidoscope_Creds__c settings = getCredentials();
        if (settings == null) {
            return;
        }

        for (VRNA__Policy__c policy : (List<VRNA__Policy__c>) scope) {
            processPolicy(policy, settings);
        }
    }

    /**
     * @description Final method to update records after batch completes
     * Updates all policies with the generated summaries and logs results
     *
     * @param bc Batchable context
     */
    public void finish(Database.BatchableContext bc) {
        if (!policiesToUpdate.isEmpty()) {
            Logger.info('Updating ' + policiesToUpdate.size() + ' policy record(s).');
            Database.update(policiesToUpdate, false);
        } else {
            Logger.info('No valid policies to update.');
        }
        Logger.saveLog();
    }

    /**
     * @description Schedulable entry point for scheduled execution
     * Implements the Schedulable interface to allow scheduling of this batch
     *
     * @param sc Schedulable context
     */
    public void execute(SchedulableContext sc) {
        Database.executeBatch(this, 100);
    }

    /**
     * @description Retrieves API credentials from custom settings
     * Validates that all required fields are present
     *
     * @return RI_Kaleidoscope_Creds__c Credential settings object or null if invalid
     */
    private RI_Kaleidoscope_Creds__c getCredentials() {
        RI_Kaleidoscope_Creds__c creds = RI_Kaleidoscope_Creds__c.getOrgDefaults();

        if (
            creds == null ||
            String.isBlank(creds.username__c) ||
            String.isBlank(creds.password__c) ||
            String.isBlank(creds.url__c)
        ) {
            Logger.error(
                'Missing credentials: username=' +
                    creds?.username__c +
                    ', password=' +
                    creds?.password__c +
                    ', url=' +
                    creds?.url__c
            );
            return null;
        }
        return creds;
    }

    /**
     * @description Processes an individual policy by making a callout to external service
     * Builds the request body, makes the callout, and prepares the policy for update
     * Skips self-referential policies (where policy ID equals prior policy ID)
     *
     * @param policy The policy to process
     * @param creds API credentials to use for the callout
     */
    private void processPolicy(VRNA__Policy__c policy, RI_Kaleidoscope_Creds__c creds) {
        if (policy.Id == policy.VRNA__Prior_Expired_Policy__c) {
            return;
        }

        Map<String, List<String>> requestBody = new Map<String, List<String>>{
            'policy_ids' => new List<String>{ policy.VRNA__Prior_Expired_Policy__c, policy.Id }
        };

        String requestBodyString = JSON.serializePretty(requestBody);
        RI_KaleidoscopeSummaryResponse.Data response = RI_RenewalSummaryCalloutService.callOut(
            requestBodyString,
            creds,
            summaryType
        );

        Logger.info('Received response: ' + response);

        if (response != null) {
            VRNA__Policy__c updatePolicy = new VRNA__Policy__c(Id = policy.Id);
            if (summaryType == TYPE_RENEWAL) {
                updatePolicy.Renewal_Summary__c = response.comparison_result;
            } else {
                updatePolicy.Comparison_Summary__c = response.comparison_result;
                updatePolicy.Renewal_Summary_Received__c = true;
            }
            policiesToUpdate.add(updatePolicy);
        }
    }
}
