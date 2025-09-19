/**
 * @description
 *   Controller for Underwriter Pipeline operations. Provides methods for retrieving pipeline data,
 *   counts, and handling claim actions for Underwriting_Submission__c records. Includes FLS/CRUD checks
 *   and supports filtering, pagination, and secure query construction.
 *   VRNA-7374: Enhanced ownership filtering logic - "In My Queue" shows only user's claimed submissions
 *   (excluding "Submitted" status), "Unclaimed" shows only unclaimed submissions with "Submitted" status.
 *   Added "All" ownership filter for UW Admins to view all submissions regardless of ownership.
 */

@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_UnderwriterPipelineController {
    /**
     * @description
     *   Query parameter wrapper for pipeline data retrieval. Used for passing filter and pagination options from LWC.
     *   Contains search term, ownership, statuses, page size, and page number.
     */
    public class UnderwriterPipelineQueryParams {
        /** @description Search term to filter records by name or policy name */
        @AuraEnabled
        public String searchTerm { get; set; }
        /** @description Ownership filter (e.g., 'all', 'myQueue', 'unclaimed') */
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
    @AuraEnabled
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

        List<Underwriting_Submission__c> records = RI_UnderwriterQueryService.runPipelineQuery(
            params,
            limitVal,
            offsetVal
        );
        List<Map<String, Object>> mappedResults = RI_UnderwriterPipelineUtil.mapResults(records);

        return mappedResults;
    }

    /**
     * @description
     *   Retrieves counts for various pipeline statuses for the current user.
     *   Returns a map with keys: total, openForClaim, underReview, workInProgress, closed, notProceeding.
     * @return Map of status counts.
     */
    @AuraEnabled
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
            'myQueue' => 0,
            'underReview' => 0,
            'quoting' => 0,
            'won' => 0,
            'lost' => 0,
            'presented' => 0,
            'needsInfo' => 0
        };

        // Check if user has UW Admin Access
        Boolean hasUWAdminAccess = checkUWAdminAccess();

        if (hasUWAdminAccess) {
            // UW Admins see counts for ALL submissions
            Integer total = RI_UnderwriterStatusService.aggregateStatusCountsForAll(counts);
            counts.put('total', total);

            // For UW Admins, "myQueue" represents ALL claimed submissions (not just current user's)
            // This ensures the "All" count remains consistent when ownership changes
            counts.put('myQueue', [SELECT COUNT() FROM Underwriting_Submission__c WHERE Status__c != 'Unclaimed']);

            // Query for "Unclaimed" - submissions with status "Unclaimed" and Claimed__c = false
            counts.put(
                'openForClaim',
                [SELECT COUNT() FROM Underwriting_Submission__c WHERE Status__c = 'Unclaimed' AND Claimed__c = FALSE]
            );
        } else {
            // Regular users see only their submissions + unclaimed
            Id underwritersQueueId = RI_UnderwriterStatusService.getUnderwritersQueueId();
            Integer total = RI_UnderwriterStatusService.aggregateStatusCounts(userId, counts, underwritersQueueId);
            counts.put('total', total);

            // Query for "In My Queue" - submissions owned by current user (excluding Unclaimed)
            counts.put(
                'myQueue',
                [SELECT COUNT() FROM Underwriting_Submission__c WHERE OwnerId = :userId AND Status__c != 'Unclaimed']
            );

            // Query for "Unclaimed" - submissions with status "Unclaimed" and Claimed__c = false
            counts.put(
                'openForClaim',
                [SELECT COUNT() FROM Underwriting_Submission__c WHERE Status__c = 'Unclaimed' AND Claimed__c = FALSE]
            );
        }

        return counts;
    }

    /**
     * @description
     *   Checks if the current user has UW Admin Access permission.
     * @return Boolean indicating if user has UW Admin Access.
     */
    @AuraEnabled
    public static Boolean checkUWAdminAccess() {
        // CRUD check for PermissionSetAssignment
        if (!Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
            return false;
        }

        try {
            List<PermissionSetAssignment> assignments = [
                SELECT Id
                FROM PermissionSetAssignment
                WHERE
                    AssigneeId = :UserInfo.getUserId()
                    AND PermissionSet.Name = 'RNG_UW_Admin_Access'
                    AND IsActive = TRUE
                LIMIT 1
            ];
            return !assignments.isEmpty();
        } catch (Exception e) {
            // Log error for troubleshooting but avoid debug statements for performance
            // Error details: ' + e.getMessage()
            return false;
        }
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
            // CRUD check for query
            if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
                RI_ExceptionUtils.throwAuraHandledException(
                    'You do not have permission to access Underwriting Submissions.'
                );
            }

            Underwriting_Submission__c rec = [
                SELECT OwnerId, Owner.Name, Claimed__c, Status__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];

            // Get the queue ID
            if (!Schema.sObjectType.Group.isAccessible()) {
                RI_ExceptionUtils.throwAuraHandledException('You do not have permission to access Group records.');
            }

            Id queueId = [
                SELECT Id
                FROM Group
                WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
                LIMIT 1
            ]
            .Id;

            if (rec.OwnerId == queueId && rec.Status__c == 'Unclaimed') {
                if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
                    RI_ExceptionUtils.throwAuraHandledException(
                        'You do not have update access to Underwriting_Submission__c.'
                    );
                }
                //below lines added to fix ownership assignment as a part of VRNA-7373
                rec.OwnerId = UserInfo.getUserId();
                rec.Claimed__c = true;
                rec.Status__c = 'Reviewing';
                update rec;
            } else {
                RI_ExceptionUtils.throwAuraHandledException(
                    'Submission already claimed or not available for claiming.'
                );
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
