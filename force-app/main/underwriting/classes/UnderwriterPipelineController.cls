public with sharing class UnderwriterPipelineController {
    public class UnderwriterPipelineQueryParams {
        @AuraEnabled public String searchTerm;
        @AuraEnabled public String ownership;
        @AuraEnabled public List<String> statuses;
        @AuraEnabled public Integer pageSize;
        @AuraEnabled public Integer pageNumber;
    }

    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getUnderwriterPipelineData(UnderwriterPipelineQueryParams params) {
        checkFLS();
        Integer limitVal = params.pageSize != null && params.pageSize > 0 ? params.pageSize : 50;
        Integer offsetVal = (params.pageNumber != null && params.pageNumber > 0 ? (params.pageNumber - 1) * limitVal : 0);
        List<Underwriting_Submission__c> records = runPipelineQuery(params, limitVal, offsetVal);
        return mapResults(records);
    }

    // Helper: FLS/CRUD checks
    private static void checkFLS() {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            throw new AuraHandledException('You do not have access to Underwriting_Submission__c.');
        }
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Underwriting_Submission__c.fields.getMap();
        for (String fieldName : new List<String>{'Id','Name','Policy__c','Status__c','Reason_for_Submitting_to_Underwriter__c','Effective_Date__c'}) {
            if (!fieldMap.get(fieldName).getDescribe().isAccessible()) {
                throw new AuraHandledException('You do not have access to field: ' + fieldName);
            }
        }
        // Related fields FLS checks can be added if needed
    }

    // Helper method to build where clauses and bind variables
    private class WhereClauseResult {
        public List<String> clauses;
        public Map<String, Object> bindVars;
        public WhereClauseResult(List<String> clauses, Map<String, Object> bindVars) {
            this.clauses = clauses;
            this.bindVars = bindVars;
        }
    }

    private static WhereClauseResult buildWhereClauses(String searchTerm, String ownership, List<String> statuses) {
        List<String> whereClauses = new List<String>();
        if (statuses != null && !statuses.isEmpty()) {
            List<String> quotedStatuses = new List<String>();
            for (String s : statuses) {
                quotedStatuses.add('\'' + String.escapeSingleQuotes(s) + '\'');
            }
            whereClauses.add('Status__c IN (' + String.join(quotedStatuses, ',') + ')');
        }
        if (String.isNotBlank(searchTerm)) {
            String safeSearchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
            whereClauses.add('(Name LIKE \'' + safeSearchPattern + '\' OR Policy__r.Name LIKE \'' + safeSearchPattern + '\')');
        }
        return new WhereClauseResult(whereClauses, new Map<String, Object>()); // bindVars no longer used
    }

    // Update runPipelineQuery to use inlined, escaped variables
    private static List<Underwriting_Submission__c> runPipelineQuery(UnderwriterPipelineQueryParams params, Integer limitVal, Integer offsetVal) {
        if (String.isNotBlank(params.searchTerm)) {
            // Escaped for SOSL injection
            String searchPattern = String.escapeSingleQuotes(params.searchTerm) + '*';
            List<List<SObject>> searchResults = Search.query('FIND :searchPattern IN ALL FIELDS RETURNING Underwriting_Submission__c(Id, Name, Policy__c, Policy__r.Name, Policy__r.VRNA__Target_Premium__c, Policy__r.VRNA__Expiration_Date__c, Status__c, Reason_for_Submitting_to_Underwriter__c, Effective_Date__c, Submitted_By__r.Name, Owner_Name__r.Name WHERE ' + buildSOSLWhereClause(params.ownership, params.statuses) + ' LIMIT ' + limitVal + ' OFFSET ' + offsetVal + ')');
            return (List<Underwriting_Submission__c>)searchResults[0];
        } else {
            WhereClauseResult whereResult = buildWhereClauses(params.searchTerm, params.ownership, params.statuses);
            String baseQuery = 'SELECT Id, Name,' +
                ' Policy__c, Policy__r.Name, Policy__r.VRNA__Target_Premium__c, Policy__r.VRNA__Expiration_Date__c,' +
                ' Status__c, Reason_for_Submitting_to_Underwriter__c, Effective_Date__c,' +
                ' Submitted_By__r.Name, Owner_Name__r.Name' +
                ' FROM Underwriting_Submission__c';
            if (!whereResult.clauses.isEmpty()) {
                baseQuery += ' WHERE ' + String.join(whereResult.clauses, ' AND ');
            }
            baseQuery += ' ORDER BY CreatedDate DESC LIMIT ' + limitVal + ' OFFSET ' + offsetVal;
            return Database.query(baseQuery);
        }
    }

    // Helper: Map SObjects to List<Map<String, Object>>
    private static List<Map<String, Object>> mapResults(List<Underwriting_Submission__c> records) {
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
        return result;
    }

    // Helper for SOSL where clause
    private static String buildSOSLWhereClause(String ownership, List<String> statuses) {
        List<String> clauses = new List<String>();
        if (statuses != null && !statuses.isEmpty()) {
            // Properly join statuses for SOSL IN clause
            List<String> quotedStatuses = new List<String>();
            for (String s : statuses) {
                quotedStatuses.add('\'' + String.escapeSingleQuotes(s) + '\'');
            }
            String statusList = String.join(quotedStatuses, ', ');
            clauses.add('Status__c IN (' + statusList + ')');
        }
        // Ownership logic can be added here if needed
        return String.join(clauses, ' AND ');
    }

    // Status constants for easier maintenance
    private static final List<String> STATUS_UNDER_REVIEW = new List<String>{'In Progress','Needs Info'};
    private static final List<String> STATUS_WORK_IN_PROGRESS = new List<String>{'Quoted','Decision Pending'};
    private static final String STATUS_CLOSED = 'Closed';
    private static final String STATUS_NOT_PROCEEDING = 'Declined';

    @AuraEnabled(cacheable=true)
    public static Map<String, Integer> getUnderwriterPipelineCounts() {
        Id userId = UserInfo.getUserId();
        System.debug(LoggingLevel.DEBUG, 'getUnderwriterPipelineCounts called for userId=' + userId);

        Map<String, Integer> counts = new Map<String, Integer>{
            'total' => 0,
            'openForClaim' => 0,
            'underReview' => 0,
            'workInProgress' => 0,
            'closed' => 0,
            'notProceeding' => 0
        };

        // Aggregate query for all statuses except openForClaim
        AggregateResult[] groupedResults = [
            SELECT Status__c, COUNT(Id) cnt
            FROM Underwriting_Submission__c
            WHERE (Owner_Name__c = :userId OR Owner_Name__c = null)
            GROUP BY Status__c
        ];

        Integer total = 0;
        for (AggregateResult ar : groupedResults) {
            String status = (String)ar.get('Status__c');
            Integer cnt = (Integer)ar.get('cnt');
            total += cnt;
            if (STATUS_UNDER_REVIEW.contains(status)) {
                counts.put('underReview', counts.get('underReview') + cnt);
            }
            if (STATUS_WORK_IN_PROGRESS.contains(status)) {
                counts.put('workInProgress', counts.get('workInProgress') + cnt);
            }
            if (status == STATUS_CLOSED) {
                counts.put('closed', counts.get('closed') + cnt);
            }
            if (status == STATUS_NOT_PROCEEDING) {
                counts.put('notProceeding', counts.get('notProceeding') + cnt);
            }
        }
        counts.put('total', total);

        // Separate query for openForClaim
        counts.put(
            'openForClaim',
            [SELECT count() FROM Underwriting_Submission__c WHERE Owner_Name__c = null]
        );
        System.debug(LoggingLevel.DEBUG, 'Counts: ' + counts);
        return counts;
    }

    @AuraEnabled
    public static void claimSubmission(Id submissionId) {
        System.debug(LoggingLevel.DEBUG, 'claimSubmission called for submissionId=' + submissionId);
        // Field-level security checks
        Schema.DescribeFieldResult ownerNameDescribe = Schema.SObjectType.Underwriting_Submission__c.fields.getMap().get('Owner_Name__c').getDescribe();
        if (!ownerNameDescribe.isAccessible()) {
            throw new AuraHandledException('You do not have read access to the Owner field.');
        }
        if (!ownerNameDescribe.isUpdateable()) {
            throw new AuraHandledException('You do not have update access to the Owner field.');
        }
        try {
            Underwriting_Submission__c rec = [
                SELECT Owner_Name__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            System.debug(LoggingLevel.DEBUG, 'Current Owner_Name__c: ' + rec.Owner_Name__c);
            if (rec.Owner_Name__c == null) {
                if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
                    throw new AuraHandledException('You do not have update access to Underwriting_Submission__c.');
                }
                update rec;
                System.debug(LoggingLevel.DEBUG, 'Submission claimed by: ' + rec.Owner_Name__c);
            } else {
                System.debug(LoggingLevel.WARN, 'Attempt to claim already owned submission');
                throw new AuraHandledException('Submission already claimed.');
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in claimSubmission: ' + e.getMessage());
            throw new AuraHandledException('An unexpected error occurred while claiming the submission: ' + e.getMessage());
        }
    }
}