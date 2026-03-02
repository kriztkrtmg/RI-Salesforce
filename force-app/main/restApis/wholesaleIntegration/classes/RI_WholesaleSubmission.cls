/**
 * @description Service class for handling wholesale submission records creation
 * @author Sankalpa KC
 * @date 2025
 */
public with sharing class RI_WholesaleSubmission {
    /**
     * @description Creates submission records for multiple policies
     * @param policies List of policy records to create submissions for
     * @param account The account record associated with the policies
     * @return List of maps containing policyId and submissionId
     */
    public static List<Map<String, String>> createSubmissionRecordsForPolicies(
        List<VRNA__Policy__c> policies,
        Account account
    ) {
        Id queueId = validateAndGetQueueId();
        List<Underwriting_Submission__c> submissionsToInsert = buildSubmissions(policies, account, queueId);

        if (submissionsToInsert.isEmpty()) {
            throw new CalloutException('No submissions to insert');
        }

        insertSubmissions(submissionsToInsert);
        return buildSubmissionList(submissionsToInsert, policies);
    }

    /**
     * @description Validates and retrieves the underwriters queue ID
     * @return The queue ID
     * @throws CalloutException if queue is not found
     */
    private static Id validateAndGetQueueId() {
        Id queueId = RI_WholesaleSelector.getUnderwritersQueueId();
        if (queueId == null) {
            throw new CalloutException('Underwriters queue not found. Please ensure RNG_Underwriters_Queue exists.');
        }
        return queueId;
    }

    /**
     * @description Builds submission records from policies
     * @param policies List of policy records
     * @param account The account record
     * @param queueId The queue ID for ownership
     * @return List of submission records to insert
     */
    private static List<Underwriting_Submission__c> buildSubmissions(
        List<VRNA__Policy__c> policies,
        Account account,
        Id queueId
    ) {
        Id submittedById = UserInfo.getUserId();
        List<Underwriting_Submission__c> submissionsToInsert = new List<Underwriting_Submission__c>();

        for (VRNA__Policy__c policy : policies) {
            if (policy == null || policy.Id == null) {
                continue;
            }

            submissionsToInsert.add(
                new Underwriting_Submission__c(
                    Policy__c = policy.Id,
                    Account__c = account.Id,
                    Status__c = 'Unclaimed',
                    Submitted_By__c = submittedById,
                    Email__c = account.VRNA__Email__c,
                    Phone__c = account.Phone,
                    OwnerId = queueId
                )
            );
        }

        return submissionsToInsert;
    }

    /**
     * @description Inserts submission records and validates results
     * @param submissionsToInsert List of submission records to insert
     * @throws CalloutException if any insert fails
     */
    private static void insertSubmissions(List<Underwriting_Submission__c> submissionsToInsert) {
        List<Database.SaveResult> results = Database.insert(submissionsToInsert, AccessLevel.USER_MODE);
        logSaveResultsOrThrow('Underwriting_Submission__c', results);
    }

    /**
     * @description Builds a list of maps containing policy ID and submission ID
     * @param submissions List of inserted submission records
     * @param policies List of policy records
     * @return List of maps with 'policyId', 'underwritingSubmissionId' and 'legacyPolicyId' keys
     */
    private static List<Map<String, String>> buildSubmissionList(
        List<Underwriting_Submission__c> submissions,
        List<VRNA__Policy__c> policies
    ) {
        List<Map<String, String>> submissionList = new List<Map<String, String>>();

        Map<Id, String> policyLegacyIdMap = new Map<Id, String>();
        for (VRNA__Policy__c policy : policies) {
            if (policy != null && policy.Id != null) {
                policyLegacyIdMap.put(policy.Id, policy.Legacy_PolicyId__c);
            }
        }

        for (Underwriting_Submission__c submission : submissions) {
            Map<String, String> submissionMap = new Map<String, String>();
            submissionMap.put('policyId', submission.Policy__c);
            submissionMap.put('underwritingSubmissionId', submission.Id);
            submissionMap.put('legacyPolicyId', policyLegacyIdMap.get(submission.Policy__c));
            submissionList.add(submissionMap);
        }
        return submissionList;
    }

    /**
     * @description Logs the save results or throws an exception
     * @param recordLabel The label of the record
     * @param results The save results
     */
    public static void logSaveResultsOrThrow(String recordLabel, List<Database.SaveResult> results) {
        if (results == null) {
            return;
        }

        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult sr = results[i];
            if (sr.isSuccess()) {
                Logger.info(recordLabel + ' inserted idx=' + i + ' id=' + sr.getId());
                continue;
            }

            String msg = (sr.getErrors() != null && !sr.getErrors().isEmpty())
                ? sr.getErrors()[0].getMessage()
                : 'Unknown error';
            Logger.error(recordLabel + ' insert failed idx=' + i + ' msg=' + msg);
            throw new CalloutException(recordLabel + ' insert failed: ' + msg);
        }
    }
}
