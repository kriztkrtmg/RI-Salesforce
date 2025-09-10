/**
 * @description
 *   Service class for handling underwriter status counting operations.
 *   Extracted from RI_UnderwriterPipelineController to reduce complexity.
 */
public with sharing class RI_UnderwriterStatusService {
    // Status constants for easier maintenance
    private static final List<String> STATUS_UNDER_REVIEW = new List<String>{ 'Reviewing' };
    private static final List<String> STATUS_PRESENTED = new List<String>{ 'Presented' };
    private static final List<String> STATUS_NEEDS_INFO = new List<String>{ 'Needs Info' };
    private static final List<String> STATUS_QUOTING = new List<String>{ 'Quoting' };
    private static final String STATUS_WON = 'Won';
    private static final String STATUS_LOST = 'Lost';

    // Status to count key mapping
    private static final Map<String, String> STATUS_TO_COUNT_KEY = new Map<String, String>{
        'Reviewing' => 'underReview',
        'Quoting' => 'quoting',
        'Won' => 'won',
        'Lost' => 'lost',
        'Presented' => 'presented',
        'Needs Info' => 'needsInfo'
    };

    /**
     * @description
     *   Gets the ID of the RNG_Underwriters_Queue group.
     *   @return The ID of the RNG_Underwriters_Queue group.
     */
    public static Id getUnderwritersQueueId() {
        if (!Schema.sObjectType.Group.isAccessible()) {
            return null;
        }
        List<Group> underwritersQueue = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ];
        if (!underwritersQueue.isEmpty()) {
            return underwritersQueue[0].Id;
        }
        // If queue not found, return null (this will cause the query to fail gracefully)
        return null;
    }

    /**
     * @description
     *   Validates CRUD access for Underwriting_Submission__c object.
     */
    public static void validateCRUDAccess() {
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            RI_ExceptionUtils.throwAuraHandledException(
                'You do not have permission to access Underwriting Submissions.'
            );
        }
    }

    /**
     * @description
     *   Gets status counts based on user permissions.
     * @param userId The current user's Id.
     * @param underwritersQueueId The ID of the underwriters queue.
     * @return AggregateResult array with status counts.
     */
    public static AggregateResult[] getStatusCountsForUser(Id userId, Id underwritersQueueId) {
        Boolean hasUWAdminAccess = RI_UnderwriterPipelineController.checkUWAdminAccess();

        if (hasUWAdminAccess) {
            return getStatusCountsForAll();
        } else {
            return getStatusCountsForRegularUser(userId, underwritersQueueId);
        }
    }

    /**
     * @description
     *   Gets status counts for all submissions (UW Admin view).
     *   Note: Intentionally no WHERE clause as UW Admins need to see ALL records.
     * @return AggregateResult array with status counts.
     */
    public static AggregateResult[] getStatusCountsForAll() {
        // PMD Warning: This query intentionally has no WHERE clause for UW Admin functionality
        // UW Admins need to see ALL submissions regardless of ownership
        // LIMIT 1000 is reasonable for status counts (typically 10-20 statuses max)
        return [
            SELECT Status__c, COUNT(Id) cnt
            FROM Underwriting_Submission__c
            GROUP BY Status__c
            LIMIT 1000
        ];
    }

    /**
     * @description
     *   Gets status counts for regular user (their submissions + unclaimed).
     * @param userId The current user's Id.
     * @param underwritersQueueId The ID of the underwriters queue.
     * @return AggregateResult array with status counts.
     */
    public static AggregateResult[] getStatusCountsForRegularUser(Id userId, Id underwritersQueueId) {
        return [
            SELECT Status__c, COUNT(Id) cnt
            FROM Underwriting_Submission__c
            WHERE
                (OwnerId = :userId
                AND Status__c != 'Unclaimed')
                OR (OwnerId = :underwritersQueueId
                AND Status__c = 'Unclaimed')
            GROUP BY Status__c
        ];
    }

    /**
     * @description
     *   Processes aggregate results and updates status counts.
     * @param allResults The aggregate results from SOQL.
     * @param counts The map to update with status counts.
     * @return The total count of records.
     */
    public static Integer processStatusCounts(AggregateResult[] allResults, Map<String, Integer> counts) {
        Integer total = 0;
        for (AggregateResult ar : allResults) {
            String status = (String) ar.get('Status__c');
            Integer cnt = (Integer) ar.get('cnt');
            total += cnt;
            updateStatusCounts(status, cnt, counts);
        }
        return total;
    }

    /**
     * @description
     *   Updates status-specific counts based on status value.
     *   Maps status values to their corresponding count keys and updates the counts map.
     * @param status The status value to map.
     * @param cnt The count for this status.
     * @param counts The map to update with status counts.
     */
    public static void updateStatusCounts(String status, Integer cnt, Map<String, Integer> counts) {
        // Handle null counts map gracefully
        if (counts == null) {
            return;
        }

        String countKey = STATUS_TO_COUNT_KEY.get(status);
        if (countKey != null) {
            counts.put(countKey, counts.get(countKey) + cnt);
        } else {
            // Log unmapped statuses for debugging - these are the missing records
            Logger.debug('Unmapped status found: "' + status + '" with count: ' + cnt);
        }
    }

    /**
     * @description
     *   Aggregates status counts for the current user's pipeline.
     *   Counts submissions owned by the user and unclaimed submissions in the queue.
     * @param userId The current user's Id.
     * @param counts The map to update with status counts.
     * @param underwritersQueueId The ID of the underwriters queue.
     * @return The total count of records.
     */
    public static Integer aggregateStatusCounts(Id userId, Map<String, Integer> counts, Id underwritersQueueId) {
        validateCRUDAccess();

        AggregateResult[] allResults = getStatusCountsForUser(userId, underwritersQueueId);
        return processStatusCounts(allResults, counts);
    }

    /**
     * @description
     *   Aggregates status counts for ALL submissions (UW Admin view).
     *   Counts all submissions regardless of ownership.
     * @param counts The map to update with status counts.
     * @return The total count of records.
     */
    public static Integer aggregateStatusCountsForAll(Map<String, Integer> counts) {
        validateCRUDAccess();

        AggregateResult[] allResults = getStatusCountsForAll();
        return processStatusCounts(allResults, counts);
    }
}
