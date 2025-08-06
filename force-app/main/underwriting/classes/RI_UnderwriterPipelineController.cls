/**
 * @description
 *   Controller for Underwriter Pipeline operations. Provides methods for retrieving pipeline data,
 *   counts, and handling claim actions for Underwriting_Submission__c records. Includes FLS/CRUD checks
 *   and supports filtering, pagination, and secure query construction.
 *   VRNA-7374: Enhanced ownership filtering logic - "In My Queue" shows only user's claimed submissions
 *   (excluding "Submitted" status), "Unclaimed" shows only unclaimed submissions with "Submitted" status.
 */

@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_UnderwriterPipelineController {
    // Status constants for easier maintenance
    private static final List<String> STATUS_UNDER_REVIEW = new List<String>{ 'In Progress', 'Needs Info' };
    private static final List<String> STATUS_WORK_IN_PROGRESS = new List<String>{ 'Quoted', 'Decision Pending' };
    private static final String STATUS_CLOSED = 'Closed';
    private static final String STATUS_NOT_PROCEEDING = 'Declined';

    /**
     * @description
     *   Query parameter wrapper for pipeline data retrieval. Used for passing filter and pagination options from LWC.
     *   Contains search term, ownership, statuses, page size, and page number.
     */
    public class UnderwriterPipelineQueryParams {
        /** @description Search term to filter records by name or policy name */
        @AuraEnabled
        public String searchTerm { get; set; }
        /** @description Ownership filter (e.g., 'myQueue', 'unclaimed') */
        @AuraEnabled
        public String ownership { get; set; }
        /** @description List of status values to filter records */
        @AuraEnabled
        public List<String> statuses { get; set; }
        /** @description Number of records per page for pagination */
        @AuraEnabled
        public Integer pageSize { get; set; }
        /** @description Current page number for pagination */
        @AuraEnabled
        public Integer pageNumber { get; set; }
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
            RI_ExceptionUtils.throwAuraHandledException(
                'No parameters provided to getUnderwriterPipelineData. Please contact your administrator.'
            );
        }

        RI_UnderwriterPipelineUtil.checkFLS();
        Integer limitVal = params.pageSize != null && params.pageSize > 0 ? params.pageSize : 50;
        Integer offsetVal = (params.pageNumber != null &&
            params.pageNumber > 0
            ? (params.pageNumber - 1) * limitVal
            : 0);

        List<Underwriting_Submission__c> records = runPipelineQuery(params, limitVal, offsetVal);
        List<Map<String, Object>> mappedResults = RI_UnderwriterPipelineUtil.mapResults(records);

        return mappedResults;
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
    private static List<Underwriting_Submission__c> runPipelineQuery(
        UnderwriterPipelineQueryParams params,
        Integer limitVal,
        Integer offsetVal
    ) {
        // Build where clauses for both search and non-search scenarios
        RI_UnderwriterPipelineUtil.WhereClauseResult whereResult = buildWhereClauses(
            params.searchTerm,
            params.ownership,
            params.statuses
        );

        // Construct the base query with all required fields
        String baseQuery =
            'SELECT Id, Name,' +
            ' Policy__c, Policy__r.Name, Policy__r.VRNA__Target_Premium__c, Policy__r.VRNA__Expiration_Date__c,' +
            ' Status__c, Reason_for_Submitting_to_Underwriter__c, Policy__r.VRNA__Effective_Date__c,' +
            ' Submitted_By__c, Submitted_By__r.Name, OwnerId, Owner.Name' +
            ' FROM Underwriting_Submission__c';

        if (!whereResult.clauses.isEmpty()) {
            baseQuery += ' WHERE ' + String.join(whereResult.clauses, ' AND ');
        }

        baseQuery += ' ORDER BY CreatedDate DESC LIMIT ' + limitVal + ' OFFSET ' + offsetVal;

        List<Underwriting_Submission__c> result = Database.query(baseQuery);
        return result;
    }

    /**
     * @description
     *   Builds the WHERE clause for dynamic SOQL based on search term, ownership, and statuses.
     *   VRNA-7374: Enhanced ownership logic - "In My Queue" shows only user's claimed submissions
     *   (excluding "Submitted" status), "Unclaimed" shows only unclaimed submissions with "Submitted" status.
     *   Escapes user input to prevent SOQL injection.
     * @param searchTerm The search string to filter by name or policy name.
     * @param ownership The ownership filter (e.g., 'myQueue', 'unclaimed').
     * @param statuses List of statuses to filter.
     * @return WhereClauseResult containing the clause and bind variables.
     */
    private static RI_UnderwriterPipelineUtil.WhereClauseResult buildWhereClauses(
        String searchTerm,
        String ownership,
        List<String> statuses
    ) {
        List<String> whereClauses = new List<String>();

        // Handle ownership-based filtering
        if (String.isNotBlank(ownership)) {
            if (ownership == 'myQueue') {
                // "In My Queue" - only show user's claimed submissions (excluding "Submitted" status)
                whereClauses.add('OwnerId = \'' + UserInfo.getUserId() + '\'');
                whereClauses.add('Status__c != \'Submitted\'');
            } else if (ownership == 'unclaimed') {
                // "Unclaimed" - only show unclaimed submissions with "Submitted" status
                whereClauses.add('Claimed__c = false');
                whereClauses.add('Status__c = \'Submitted\'');
            }
            // If ownership is blank/null, don't apply any ownership filters (show all records)
        }

        // Handle status filtering (only apply if ownership is not specified or for additional filtering)
        if (statuses != null && !statuses.isEmpty() && String.isBlank(ownership)) {
            List<String> quotedStatuses = RI_UnderwriterPipelineUtil.quoteStatuses(statuses);
            whereClauses.add('Status__c IN (' + String.join(quotedStatuses, ',') + ')');
        }

        // Handle search term
        if (String.isNotBlank(searchTerm)) {
            String safeSearchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
            whereClauses.add(
                '(Name LIKE \'' + safeSearchPattern + '\' OR Policy__r.Name LIKE \'' + safeSearchPattern + '\')'
            );
        }

        return new RI_UnderwriterPipelineUtil.WhereClauseResult(whereClauses, new Map<String, Object>());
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
            RI_ExceptionUtils.throwAuraHandledException(
                'You do not have permission to access Underwriting Submissions.'
            );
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

        // Separate query for openForClaim - only unclaimed records
        counts.put('openForClaim', [SELECT COUNT() FROM Underwriting_Submission__c WHERE Claimed__c = FALSE]);
        return counts;
    }

    /**
     * @description
     *   Helper to aggregate status counts for getUnderwriterPipelineCounts.
     *   VRNA-7374: Updated to align with business requirements - status counts are independent of ownership.
     *   Total includes all records (claimed + unclaimed), status counts include all records with those statuses.
     * @param userId The current user's Id.
     * @param counts The map to update with status counts.
     * @return The total count of records.
     */
    private static Integer aggregateStatusCounts(Id userId, Map<String, Integer> counts) {
        // CRUD check for query
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            RI_ExceptionUtils.throwAuraHandledException(
                'You do not have permission to access Underwriting Submissions.'
            );
        }

        // Query for ALL submissions to get total count and status-based counts
        AggregateResult[] allResults = [
            SELECT Status__c, COUNT(Id) cnt
            FROM Underwriting_Submission__c
            WHERE Id != NULL
            GROUP BY Status__c
        ];

        Integer total = 0;
        for (AggregateResult ar : allResults) {
            String status = (String) ar.get('Status__c');
            Integer cnt = (Integer) ar.get('cnt');
            total += cnt;

            // Status-based counts are independent of ownership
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
     *   VRNA-7375: Enhanced FLS checks to include update permissions for claim operations.
     * @param submissionId The Id of the submission to claim.
     */
    @AuraEnabled
    public static void claimSubmission(Id submissionId) {
        RI_UnderwriterPipelineUtil.checkFLS();
        RI_UnderwriterPipelineUtil.checkUpdateFLS();
        try {
            Underwriting_Submission__c rec = [
                SELECT OwnerId, Owner.Name, Claimed__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];

            // Get the queue ID
            Id queueId = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
                LIMIT 1
            ]
            .Id;

            if (rec.OwnerId == queueId) {
                if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
                    RI_ExceptionUtils.throwAuraHandledException(
                        'You do not have update access to Underwriting_Submission__c.'
                    );
                }
                //below lines added to fix ownership assignment as a part of VRNA-7373
                rec.OwnerId = UserInfo.getUserId();
                rec.Claimed__c = true;
                update rec;
            } else {
                RI_ExceptionUtils.throwAuraHandledException('Submission already claimed.');
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException(
                'An unexpected error occurred while claiming the submission: ' + e.getMessage()
            );
        }
    }
}
