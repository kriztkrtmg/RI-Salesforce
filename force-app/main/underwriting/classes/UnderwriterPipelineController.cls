public with sharing class UnderwriterPipelineController {
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getUnderwriterPipelineData(
        String searchTerm,
        String ownership,
        List<String> statuses
    ) {
        Id userId = UserInfo.getUserId();
        System.debug(LoggingLevel.DEBUG, 'getUnderwriterPipelineData called with searchTerm=' + searchTerm + ', ownership=' + ownership + ', statuses=' + statuses);

        // build our WHERE clauses using helper
        List<String> whereClauses = buildWhereClauses(searchTerm, ownership, statuses);
        System.debug(LoggingLevel.DEBUG, 'After building whereClauses: ' + whereClauses);

        // assemble the dynamic SOQL
        String baseQuery = 'SELECT Id, Name,' +
            ' Policy__c, Policy__r.Name, Policy__r.VRNA__Target_Premium__c, Policy__r.VRNA__Expiration_Date__c,' +
            ' Status__c, Reason_for_Submitting_to_Underwriter__c, Effective_Date__c,' +
            ' Submitted_By__r.Name, Owner_Name__r.Name' +
            ' FROM Underwriting_Submission__c';

        if (!whereClauses.isEmpty()) {
            baseQuery += ' WHERE ' + String.join(whereClauses, ' AND ');
        }
        baseQuery += ' ORDER BY CreatedDate DESC LIMIT 1000';

        System.debug(LoggingLevel.DEBUG, 'Final SOQL Query: ' + baseQuery);

        // run it
        List<Underwriting_Submission__c> records = Database.query(baseQuery);
        System.debug(LoggingLevel.DEBUG, 'Number of records retrieved: ' + records.size());

        // map to a List<Map<String,Object>> for LWC
        List<Map<String,Object>> result = new List<Map<String, Object>>();
        for (Underwriting_Submission__c rec : records) {
            Map<String, Object> row = new Map<String, Object>{
                'Id'                => rec.Id,
                'Name'              => rec.Name,
                'policyName'        => rec.Policy__r  != null ? rec.Policy__r.Name : '',
                'Status__c'         => rec.Status__c,
                'Reason_for_Submitting_to_Underwriter__c'            => rec.Reason_for_Submitting_to_Underwriter__c,
                'estimatedPremium'  => rec.Policy__r  != null ? rec.Policy__r.VRNA__Target_Premium__c : null,
                'Effective_Date__c'     => rec.Effective_Date__c,
                'expirationDate'    => rec.Policy__r  != null ? rec.Policy__r.VRNA__Expiration_Date__c : null,
                'submitterName'     => rec.Submitted_By__r != null ? rec.Submitted_By__r.Name : '',
                'ownerName'         => rec.Owner_Name__r   != null ? rec.Owner_Name__r.Name : ''
            };
            result.add(row);
        }
        System.debug(LoggingLevel.DEBUG, 'Result map size: ' + result.size() + ', data: ' + result);
        return result;
    }

    // Helper method to build where clauses
    private static List<String> buildWhereClauses(String searchTerm, String ownership, List<String> statuses) {
        List<String> whereClauses = new List<String>();
        //if (ownership == 'myQueue') {
        //    whereClauses.add('Owner_Name__c = :userId');
        //} else if (ownership == 'unclaimed') {
        //    whereClauses.add('Owner_Name__c = null');
        //}
        if (statuses != null && !statuses.isEmpty()) {
            whereClauses.add('Status__c IN :statuses');
        }
        if (String.isNotBlank(searchTerm)) {
            String searchPattern = '%' + searchTerm + '%';
            whereClauses.add('(Name LIKE :searchPattern OR Policy__r.Name LIKE :searchPattern)');
        }
        return whereClauses;
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, Integer> getUnderwriterPipelineCounts() {
        Id userId = UserInfo.getUserId();
        System.debug(LoggingLevel.DEBUG, 'getUnderwriterPipelineCounts called for userId=' + userId);

        Map<String, Integer> counts = new Map<String, Integer>();
        counts.put(
            'total',
            [SELECT count() FROM Underwriting_Submission__c
             WHERE Owner_Name__c = :userId OR Owner_Name__c = null]
        );
        System.debug(LoggingLevel.DEBUG, 'Total submissions: ' + counts.get('total'));

        counts.put(
            'openForClaim',
            [SELECT count() FROM Underwriting_Submission__c
             WHERE Owner_Name__c = null]
        );
        System.debug(LoggingLevel.DEBUG, 'Open for claim: ' + counts.get('openForClaim'));

        counts.put(
            'underReview',
            [SELECT count() FROM Underwriting_Submission__c
             WHERE Status__c IN ('In Progress','Needs Info')
               AND (Owner_Name__c = :userId OR Owner_Name__c = null)]
        );
        System.debug(LoggingLevel.DEBUG, 'Under review: ' + counts.get('underReview'));

        counts.put(
            'workInProgress',
            [SELECT count() FROM Underwriting_Submission__c
             WHERE Status__c IN ('Quoted','Decision Pending')
               AND (Owner_Name__c = :userId OR Owner_Name__c = null)]
        );
        System.debug(LoggingLevel.DEBUG, 'Work in progress: ' + counts.get('workInProgress'));

        counts.put(
            'closed',
            [SELECT count() FROM Underwriting_Submission__c
             WHERE Status__c = 'Closed'
               AND (Owner_Name__c = :userId OR Owner_Name__c = null)]
        );
        System.debug(LoggingLevel.DEBUG, 'Closed: ' + counts.get('closed'));

        counts.put(
            'notProceeding',
            [SELECT count() FROM Underwriting_Submission__c
             WHERE Status__c IN ('Declined')
               AND (Owner_Name__c = :userId OR Owner_Name__c = null)]
        );
        System.debug(LoggingLevel.DEBUG, 'Not proceeding: ' + counts.get('notProceeding'));

        return counts;
    }

    @AuraEnabled
    public static void claimSubmission(Id submissionId) {
        System.debug(LoggingLevel.DEBUG, 'claimSubmission called for submissionId=' + submissionId);
        Underwriting_Submission__c rec = [
            SELECT Owner_Name__c
            FROM Underwriting_Submission__c
            WHERE Id = :submissionId
            LIMIT 1
        ];
        System.debug(LoggingLevel.DEBUG, 'Current Owner_Name__c: ' + rec.Owner_Name__c);
        if (rec.Owner_Name__c == null) {
            rec.Owner_Name__c = UserInfo.getUserId();
            update rec;
            System.debug(LoggingLevel.DEBUG, 'Submission claimed by: ' + rec.Owner_Name__c);
        } else {
            System.debug(LoggingLevel.WARN, 'Attempt to claim already owned submission');
            throw new AuraHandledException('Submission already claimed.');
        }
    }
}