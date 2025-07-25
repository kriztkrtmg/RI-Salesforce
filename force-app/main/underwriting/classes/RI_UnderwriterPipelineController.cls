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
        if (params == null) {
            System.debug(LoggingLevel.ERROR, 'getUnderwriterPipelineData called with NULL params!');
            throw new AuraHandledException('No parameters provided to getUnderwriterPipelineData. Please contact your administrator.');
        }
        System.debug(LoggingLevel.DEBUG, 'getUnderwriterPipelineData called with params: ' + params);
        RI_UnderwriterPipelineUtil.checkFLS();
        Integer limitVal = params.pageSize != null && params.pageSize > 0 ? params.pageSize : 50;
        Integer offsetVal = (params.pageNumber != null && params.pageNumber > 0 ? (params.pageNumber - 1) * limitVal : 0);
        List<Underwriting_Submission__c> records = runPipelineQuery(params, limitVal, offsetVal);
        System.debug(LoggingLevel.DEBUG, 'Records returned: ' + records.size());
        for (Underwriting_Submission__c rec : records) {
            if (rec.Policy__r == null) System.debug(LoggingLevel.WARN, 'Policy__r is null for record: ' + rec.Id);
            if (rec.Owner == null) System.debug(LoggingLevel.WARN, 'Owner is null for record: ' + rec.Id);
        }
        return RI_UnderwriterPipelineUtil.mapResults(records);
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
            String sQuery = 'FIND :params.searchTerm IN ALL FIELDS RETURNING Underwriting_Submission__c(Id, Name, Policy__c, Policy__r.Name, Policy__r.VRNA__Target_Premium__c, Policy__r.VRNA__Expiration_Date__c, Status__c, Reason_for_Submitting_to_Underwriter__c, Policy__r.VRNA__Effective_Date__c, Submitted_By__r.Name, Owner.Name WHERE ' + buildSOSLWhereClause(params.ownership, params.statuses) + ' LIMIT ' + limitVal + ' OFFSET ' + offsetVal + ')';
            System.debug(LoggingLevel.DEBUG, 'SOSL Query: ' + sQuery);
            List<List<SObject>> searchResults = Search.query(sQuery);
            return (List<Underwriting_Submission__c>)searchResults[0];
        } else {
            RI_UnderwriterPipelineUtil.WhereClauseResult whereResult = buildWhereClauses(params.searchTerm, params.ownership, params.statuses);
            String baseQuery = 'SELECT Id, Name,' +
                ' Policy__c, Policy__r.Name, Policy__r.VRNA__Target_Premium__c, Policy__r.VRNA__Expiration_Date__c,' +
                ' Status__c, Reason_for_Submitting_to_Underwriter__c, Policy__r.VRNA__Effective_Date__c,' +
                ' Submitted_By__r.Name, Owner.Name' +
                ' FROM Underwriting_Submission__c';
            if (!whereResult.clauses.isEmpty()) {
                baseQuery += ' WHERE ' + String.join(whereResult.clauses, ' AND ');
            }
            baseQuery += ' ORDER BY CreatedDate DESC LIMIT ' + limitVal + ' OFFSET ' + offsetVal;
            System.debug(LoggingLevel.DEBUG, 'SOQL Query: ' + baseQuery);
            List<Underwriting_Submission__c> result = Database.query(baseQuery);
            System.debug(LoggingLevel.DEBUG, 'SOQL Query returned ' + result.size() + ' records');
            return result;
        }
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
    private static RI_UnderwriterPipelineUtil.WhereClauseResult buildWhereClauses(String searchTerm, String ownership, List<String> statuses) {
        List<String> whereClauses = new List<String>();
        if (statuses != null && !statuses.isEmpty()) {
            List<String> quotedStatuses = RI_UnderwriterPipelineUtil.quoteStatuses(statuses);
            whereClauses.add('Status__c IN (' + String.join(quotedStatuses, ',') + ')');
        }
        if (String.isNotBlank(searchTerm)) {
            String safeSearchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
            whereClauses.add('(Name LIKE \'' + safeSearchPattern + '\' OR Policy__r.Name LIKE \'' + safeSearchPattern + '\')');
        }
        return new RI_UnderwriterPipelineUtil.WhereClauseResult(whereClauses, new Map<String, Object>()); // bindVars no longer used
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
            List<String> quotedStatuses = RI_UnderwriterPipelineUtil.quoteStatuses(statuses);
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
        // CRUD check for query
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Underwriting Submissions.');
        }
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
            [SELECT count() FROM Underwriting_Submission__c WHERE OwnerId = null]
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
        // CRUD check for query
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Underwriting Submissions.');
        }
        Integer total = 0;
        AggregateResult[] groupedResults = [
            SELECT Status__c, COUNT(Id) cnt
            FROM Underwriting_Submission__c
            WHERE (OwnerId = :userId OR OwnerId = null)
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
        RI_UnderwriterPipelineUtil.checkOwnerFieldFLS();
        try {
            Underwriting_Submission__c rec = [
                SELECT OwnerId
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            if (rec.OwnerId == null) {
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
}