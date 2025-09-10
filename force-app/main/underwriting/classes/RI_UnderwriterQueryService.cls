/**
 * @description
 *   Service class for handling underwriter query building operations.
 *   Extracted from RI_UnderwriterPipelineController to reduce complexity.
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_UnderwriterQueryService {
    /**
     * @description
     *   Runs the main pipeline query using either SOSL (if search term is present) or SOQL.
     *   Handles pagination and uses secure query construction.
     * @param params Query parameters.
     * @param limitVal Page size limit.
     * @param offsetVal Offset for pagination.
     * @return List of Underwriting_Submission__c records matching the filters.
     */
    public static List<Underwriting_Submission__c> runPipelineQuery(
        RI_UnderwriterPipelineController.UnderwriterPipelineQueryParams params,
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
            ' Policy__r.VRNA__Policy_Type__c, Policy__r.VRNA__Policy_Issuing_State_picklist__c,' +
            ' Status__c, Reason_for_Submitting_to_Underwriter__c, Policy__r.VRNA__Effective_Date__c,' +
            ' Submitted_By__c, Submitted_By__r.Name, OwnerId, Owner.Name,' +
            ' Policy__r.VRNA__Account__c, Policy__r.VRNA__Account__r.Name, Policy__r.VRNA__Account__r.Business_NAICS_Code__c, Policy__r.VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c' +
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
     *   Added "All" ownership filter for UW Admins to view all submissions regardless of ownership.
     *   Escapes user input to prevent SOQL injection.
     * @param searchTerm The search string to filter by name or policy name.
     * @param ownership The ownership filter (e.g., 'all', 'myQueue', 'unclaimed').
     * @param statuses List of statuses to filter.
     * @return WhereClauseResult containing the clause and bind variables.
     */
    public static RI_UnderwriterPipelineUtil.WhereClauseResult buildWhereClauses(
        String searchTerm,
        String ownership,
        List<String> statuses
    ) {
        List<String> whereClauses = new List<String>();
        Id userId = UserInfo.getUserId();

        // Handle ownership-based filtering
        if (String.isNotBlank(ownership)) {
            addOwnershipWhereClauses(ownership, userId, whereClauses);
        } else {
            // Default to "myQueue" when no ownership filter is selected - only show user's claimed submissions
            whereClauses.add(
                '(OwnerId = \'' + String.escapeSingleQuotes(String.valueOf(userId)) + '\' OR Status__c = \'Unclaimed\')'
            );
        }

        // Handle status filtering
        if (statuses != null && !statuses.isEmpty()) {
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
     *   Helper method to add ownership-based WHERE clauses to reduce nesting
     * @param ownership The ownership filter value
     * @param userId The current user's ID
     * @param whereClauses The list of WHERE clauses to add to
     */
    private static void addOwnershipWhereClauses(String ownership, Id userId, List<String> whereClauses) {
        switch on ownership {
            when 'myQueue' {
                addMyQueueWhereClauses(userId, whereClauses);
            }
            when 'unclaimed' {
                addUnclaimedWhereClauses(whereClauses);
            }
            // Note: 'all' ownership filter intentionally has no WHERE clause
            // This allows UW Admins to see ALL submissions regardless of ownership
        }
    }

    /**
     * @description
     *   Adds WHERE clauses for 'myQueue' ownership filter
     * @param userId The current user's ID
     * @param whereClauses The list of WHERE clauses to add to
     */
    private static void addMyQueueWhereClauses(Id userId, List<String> whereClauses) {
        Boolean hasUWAdminAccess = RI_UnderwriterPipelineController.checkUWAdminAccess();

        if (hasUWAdminAccess) {
            // For UW Admins, "myQueue" shows ALL claimed submissions (not just current user's)
            whereClauses.add('Status__c != \'Unclaimed\'');
        } else {
            // For regular users, "myQueue" shows only their claimed submissions
            whereClauses.add('OwnerId = \'' + String.escapeSingleQuotes(String.valueOf(userId)) + '\'');
            whereClauses.add('Status__c != \'Unclaimed\'');
        }
    }

    /**
     * @description
     *   Adds WHERE clauses for 'unclaimed' ownership filter
     * @param whereClauses The list of WHERE clauses to add to
     */
    private static void addUnclaimedWhereClauses(List<String> whereClauses) {
        // "Unclaimed" - only show unclaimed submissions with "Unclaimed" status
        whereClauses.add('Claimed__c = false');
        whereClauses.add('Status__c = \'Unclaimed\'');
    }
}
