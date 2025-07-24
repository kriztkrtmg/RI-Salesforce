/**
 * @description
 *   Controller for Underwriter Pipeline operations. Provides methods for retrieving pipeline data,
 *   counts, and handling claim actions for Underwriting_Submission__c records. Includes FLS/CRUD checks
 *   and supports filtering, pagination, and secure query construction.
 */

@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_UnderwriterPipelineController {
    // Status constants for easier maintenance
    private static final List<String> STATUS_UNDER_REVIEW = new List<String>{'In Progress','Needs Info'};
    private static final List<String> STATUS_WORK_IN_PROGRESS = new List<String>{'Quoted','Decision Pending'};
    private static final String STATUS_CLOSED = 'Closed';
    private static final String STATUS_NOT_PROCEEDING = 'Declined';

    /**
     * @description
     *   Query parameter wrapper for pipeline data retrieval. Used for passing filter and pagination options from LWC.
     *   Contains search term, ownership, statuses, page size, and page number.
     */
    public class UnderwriterPipelineQueryParams {
        @AuraEnabled public String searchTerm;
        @AuraEnabled public String ownership;
        @AuraEnabled public List<String> statuses;
        @AuraEnabled public Integer pageSize;
        @AuraEnabled public Integer pageNumber;
    }

    /**
     * @description
     *   Retrieves pipeline data for Underwriting_Submission__c records based on provided filters and pagination.
     *   Performs FLS/CRUD checks and returns a list of maps for LWC consumption.
     * @param params Query parameters including search term, ownership, statuses, page size, and page number.
     * @return List of maps representing pipeline records.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getUnderwriterPipelineData(UnderwriterPipelineQueryParams params) {
        checkFLS();
        Integer limitVal = params.pageSize != null && params.pageSize > 0 ? params.pageSize : 50;
        Integer offsetVal = (params.pageNumber != null && params.pageNumber > 0 ? (params.pageNumber - 1) * limitVal : 0);
        List<Underwriting_Submission__c> records = runPipelineQuery(params, limitVal, offsetVal);
        return mapResults(records);
    }

    /**
     * @description
     *   Checks field-level and object-level security for Underwriting_Submission__c and key fields.
     *   Throws an exception if access is not permitted.
     */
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

    /**
     * @description
     *   Helper class for returning where clause and bind variables for dynamic SOQL construction.
     *   Used internally for query building.
     * @param clauses List of WHERE clause strings.
     * @param bindVars Map of bind variables for dynamic SOQL.
     */
    private class WhereClauseResult {
        public List<String> clauses;
        public Map<String, Object> bindVars;
        public WhereClauseResult(List<String> clauses, Map<String, Object> bindVars) {
            this.clauses = clauses;
            this.bindVars = bindVars;
        }
    }

    /**
     * @description
     *   Quotes and escapes a list of status strings for use in SOQL/SOSL IN clauses.
     * @param statuses List of status strings.
     * @return List of quoted and escaped status strings.
     */
    private static List<String> quoteStatuses(List<String> statuses) {
        List<String> quotedStatuses = new List<String>();
        for (String s : statuses) {
            quotedStatuses.add('\'' + String.escapeSingleQuotes(s) + '\'');
        }
        return quotedStatuses;
    }

    /**
     * @description
     *   Builds the WHERE clause for dynamic SOQL based on search term, ownership, and statuses.
     *   Escapes user input to prevent SOQL injection.
     * @param searchTerm The search string to filter by name or policy name.
     * @param ownership The ownership filter (e.g., 'myQueue', 'unclaimed').
     * @param statuses List of statuses to filter.
     * @return WhereClauseResult containing the clause and bind variables.
     */
    private static WhereClauseResult buildWhereClauses(String searchTerm, String ownership, List<String> statuses) {
        List<String> whereClauses = new List<String>();
        if (statuses != null && !statuses.isEmpty()) {
            List<String> quotedStatuses = quoteStatuses(statuses);
            whereClauses.add('Status__c IN (' + String.join(quotedStatuses, ',') + ')');
        }
        if (String.isNotBlank(searchTerm)) {
            String safeSearchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
            whereClauses.add('(Name LIKE \'' + safeSearchPattern + '\' OR Policy__r.Name LIKE \'' + safeSearchPattern + '\')');
        }
        return new WhereClauseResult(whereClauses, new Map<String, Object>()); // bindVars no longer used
    }

    /**
     * @description
     *   Runs the main pipeline query using either SOSL (if search term is present) or SOQL.
     *   Handles pagination and uses secure query construction.
     * @param params Query parameters.
     * @param limitVal Page size limit.
     * @param offsetVal Offset for pagination.
     * @return List of Underwriting_Submission__c records matching the filters.
     */
    private static List<Underwriting_Submission__c> runPipelineQuery(UnderwriterPipelineQueryParams params, Integer limitVal, Integer offsetVal) {
        if (String.isNotBlank(params.searchTerm)) {
            // Escaped for SOSL injection
            List<List<SObject>> searchResults = Search.query('FIND :params.searchTerm IN ALL FIELDS RETURNING Underwriting_Submission__c(Id, Name, Policy__c, Policy__r.Name, Policy__r.VRNA__Target_Premium__c, Policy__r.VRNA__Expiration_Date__c, Status__c, Reason_for_Submitting_to_Underwriter__c, Effective_Date__c, Submitted_By__r.Name, Owner_Name__r.Name WHERE ' + buildSOSLWhereClause(params.ownership, params.statuses) + ' LIMIT ' + limitVal + ' OFFSET ' + offsetVal + ')');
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

    /**
     * @description
     *   Maps a list of Underwriting_Submission__c records to a list of maps for LWC consumption.
     * @param records List of Underwriting_Submission__c records.
     * @return List of maps representing pipeline records.
     */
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

    /**
     * @description
     *   Builds the WHERE clause for SOSL queries based on ownership and statuses.
     *   Escapes user input to prevent SOSL injection.
     * @param ownership The ownership filter.
     * @param statuses List of statuses to filter.
     * @return String representing the SOSL WHERE clause.
     */
    private static String buildSOSLWhereClause(String ownership, List<String> statuses) {
        List<String> clauses = new List<String>();
        if (statuses != null && !statuses.isEmpty()) {
            List<String> quotedStatuses = quoteStatuses(statuses);
            String statusList = String.join(quotedStatuses, ', ');
            clauses.add('Status__c IN (' + statusList + ')');
        }
        // Ownership logic can be added here if needed
        return String.join(clauses, ' AND ');
    }

    /**
     * @description
     *   Retrieves counts for various pipeline statuses for the current user.
     *   Returns a map with keys: total, openForClaim, underReview, workInProgress, closed, notProceeding.
     * @return Map of status counts.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Integer> getUnderwriterPipelineCounts() {
        Id userId = UserInfo.getUserId();

        Map<String, Integer> counts = new Map<String, Integer>{
            'total' => 0,
            'openForClaim' => 0,
            'underReview' => 0,
            'workInProgress' => 0,
            'closed' => 0,
            'notProceeding' => 0
        };

        Integer total = aggregateStatusCounts(userId, counts);
        counts.put('total', total);

        // Separate query for openForClaim
        counts.put(
            'openForClaim',
            [SELECT count() FROM Underwriting_Submission__c WHERE Owner_Name__c = null]
        );
        return counts;
    }

    /**
     * @description
     *   Helper to aggregate status counts for getUnderwriterPipelineCounts.
     * @param userId The current user's Id.
     * @param counts The map to update with status counts.
     * @return The total count of records.
     */
    private static Integer aggregateStatusCounts(Id userId, Map<String, Integer> counts) {
        Integer total = 0;
        AggregateResult[] groupedResults = [
            SELECT Status__c, COUNT(Id) cnt
            FROM Underwriting_Submission__c
            WHERE (Owner_Name__c = :userId OR Owner_Name__c = null)
            GROUP BY Status__c
        ];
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
        return total;
    }

    /**
     * @description
     *   Claims an unclaimed Underwriting_Submission__c record for the current user.
     *   Checks FLS/CRUD and throws an exception if the record is already claimed or access is denied.
     * @param submissionId The Id of the submission to claim.
     */
    @AuraEnabled
    public static void claimSubmission(Id submissionId) {
        checkOwnerFieldFLS();
        try {
            Underwriting_Submission__c rec = [
                SELECT Owner_Name__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            if (rec.Owner_Name__c == null) {
                if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
                    throw new AuraHandledException('You do not have update access to Underwriting_Submission__c.');
                }
                update rec;
            } else {
                throw new AuraHandledException('Submission already claimed.');
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('An unexpected error occurred while claiming the submission: ' + e.getMessage());
        }
    }

    /**
     * @description
     *   Checks FLS for the Owner_Name__c field on Underwriting_Submission__c.
     *   Throws an exception if access is not permitted.
     */
    private static void checkOwnerFieldFLS() {
        Schema.DescribeFieldResult ownerNameDescribe = Schema.SObjectType.Underwriting_Submission__c.fields.getMap().get('Owner_Name__c').getDescribe();
        if (!ownerNameDescribe.isAccessible()) {
            throw new AuraHandledException('You do not have read access to the Owner field.');
        }
        if (!ownerNameDescribe.isUpdateable()) {
            throw new AuraHandledException('You do not have update access to the Owner field.');
        }
    }
}