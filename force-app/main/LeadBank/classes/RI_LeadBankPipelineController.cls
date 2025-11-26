/**
 * @description
 *   Controller for Lead Bank Pipeline operations. Provides methods for retrieving pipeline data,
 *   counts, and handling assign/claim actions for Policy records with Creation_Source__c = 'Lead Bank'.
 *   Includes FLS/CRUD checks and supports filtering, pagination, and secure query construction.
 */
public without sharing class RI_LeadBankPipelineController {
    /**
     * @description
     *   Query parameter wrapper for pipeline data retrieval. Used for passing filter and pagination options from LWC.
     *   Contains search term, ownership, statuses, page size, and page number.
     */
    public class LeadBankPipelineQueryParams {
        /** @description Search term to filter records by email, name, or phone */
        @AuraEnabled
        public String searchTerm { get; set; }
        /** @description Ownership filter (e.g., 'all', 'assigned', 'unassigned') */
        @AuraEnabled
        public String ownership { get; set; }
        /** @description List of status values to filter records */
        @AuraEnabled
        public List<String> statuses { get; set; }
        /** @description Effective date from filter */
        @AuraEnabled
        public String effectiveDateFromFilter { get; set; }
        /** @description Effective date to filter */
        @AuraEnabled
        public String effectiveDateToFilter { get; set; }
        /** @description Added date (CreatedDate) from filter */
        @AuraEnabled
        public String addedDateFromFilter { get; set; }
        /** @description Added date (CreatedDate) to filter */
        @AuraEnabled
        public String addedDateToFilter { get; set; }
        /** @description LOB (Policy Type) filter */
        @AuraEnabled
        public List<String> lobFilter { get; set; }
        /** @description Risk State filter */
        @AuraEnabled
        public List<String> riskStateFilter { get; set; }
        /** @description Tag filter */
        @AuraEnabled
        public List<String> tagFilter { get; set; }
        /** @description Status filter (different from statuses - used in more filters) */
        @AuraEnabled
        public List<String> statusFilter { get; set; }
        /** @description Number of records per page for pagination */
        @AuraEnabled
        public Integer pageSize { get; set; }
        /** @description Current page number for pagination */
        @AuraEnabled
        public Integer pageNumber { get; set; }
    }

    /**
     * @description
     *   Checks if the current user has Lead Admin Access permission.
     * @return Boolean indicating if user has Lead Admin Access.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    @AuraEnabled
    public static Boolean checkLeadAdminAccess() {
        try {
            List<PermissionSetAssignment> assignments = [
                SELECT Id
                FROM PermissionSetAssignment
                WHERE
                    AssigneeId = :UserInfo.getUserId()
                    AND PermissionSet.Name = 'RNG_Lead_Admin_Access'
                    AND IsActive = TRUE
                LIMIT 1
            ];
            return !assignments.isEmpty();
        } catch (Exception e) {
            return false;
        }
    }

    /**
     * @description
     *   Retrieves pipeline data for Policy records with Creation_Source__c = 'Lead Bank' based on provided filters and pagination.
     *   Performs FLS/CRUD checks and returns a list of maps for LWC consumption.
     * @param params Query parameters including search term, ownership, statuses, page size, and page number.
     * @return List of maps representing pipeline records.
     */
    @AuraEnabled
    public static List<Map<String, Object>> getLeadBankPipelineData(LeadBankPipelineQueryParams params) {
        if (params == null) {
            throw new AuraHandledException(
                'No parameters provided to getLeadBankPipelineData. Please contact your administrator.'
            );
        }

        // CRUD check
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }

        Integer limitVal = params.pageSize != null && params.pageSize > 0 ? params.pageSize : 25;
        Integer offsetVal = (params.pageNumber != null &&
            params.pageNumber > 0
            ? (params.pageNumber - 1) * limitVal
            : 0);

        List<VRNA__Policy__c> records = runPipelineQuery(
            params.searchTerm,
            params.ownership,
            params.statuses,
            params.effectiveDateFromFilter,
            params.effectiveDateToFilter,
            params.addedDateFromFilter,
            params.addedDateToFilter,
            params.lobFilter,
            params.riskStateFilter,
            params.tagFilter,
            params.statusFilter,
            limitVal,
            offsetVal
        );

        Id currentUserId = UserInfo.getUserId();
        Boolean hasAdminAccess = checkLeadAdminAccess();

        // Get account IDs to check for Bundle Lead (multiple policies per account)
        Set<Id> accountIds = new Set<Id>();
        for (VRNA__Policy__c policy : records) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }

        // Query for accounts with multiple Lead Bank policies (Bundle Lead check)
        Map<Id, Boolean> accountHasMultiplePolicies = getAccountsWithMultiplePolicies(accountIds);

        List<Map<String, Object>> mappedResults = mapResults(
            records,
            currentUserId,
            hasAdminAccess,
            accountHasMultiplePolicies
        );
        return mappedResults;
    }

    /**
     * @description
     *   Retrieves counts for various pipeline ownership categories for the current user.
     *   Returns a map with keys: total, assigned, unassigned.
     * @return Map of ownership counts.
     */
    @AuraEnabled
    public static Map<String, Integer> getLeadBankPipelineCounts() {
        // CRUD check for query
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('You do not have permission to access Policy records.');
        }

        Id userId = UserInfo.getUserId();
        Map<String, Integer> counts = new Map<String, Integer>{
            'total' => 0,
            'assigned' => 0,
            'unassigned' => 0,
            'claimed' => 0
        };

        // Check if user has Lead Admin Access
        Boolean hasLeadAdminAccess = checkLeadAdminAccess();

        // Base WHERE clause: Renegade Website referral source with specific statuses OR Lead Bank creation source
        String baseWhere =
            '((VRNA__Account__r.VRNA__Referral_Source__c = \'Renegade Website\' ' +
            'AND VRNA__Status__c IN (\'Pre-Qualification\', \'Quoting\')) ' +
            'OR Creation_Source__c = \'Lead Bank\')';

        if (hasLeadAdminAccess) {
            // Lead Admins see counts for ALL policies matching base criteria
            counts.put('total', Database.countQuery('SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere));
            counts.put(
                'assigned',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere + ' AND Lead_Assigned_To__c != null'
                )
            );
            counts.put(
                'unassigned',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' + baseWhere + ' AND Lead_Assigned_To__c = null'
                )
            );
        } else {
            // Regular users see only their assigned leads + claimed leads
            String userOwnershipFilter = ' AND (OwnerId = :userId OR Lead_Assigned_To__c = :userId)';

            // "Assigned" = leads assigned to user but not yet claimed (OwnerId != userId)
            counts.put(
                'assigned',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' +
                        baseWhere +
                        userOwnershipFilter +
                        ' AND Lead_Assigned_To__c = :userId' +
                        ' AND OwnerId != :userId'
                )
            );
            // "Claimed" = leads assigned to user and claimed (OwnerId = userId)
            counts.put(
                'claimed',
                Database.countQuery(
                    'SELECT COUNT() FROM VRNA__Policy__c WHERE ' +
                        baseWhere +
                        ' AND Lead_Assigned_To__c = :userId' +
                        ' AND OwnerId = :userId'
                )
            );
            counts.put('total', counts.get('assigned') + counts.get('claimed'));
        }

        return counts;
    }

    /**
     * @description
     *   Runs the main pipeline query for Lead Bank policies.
     *   Handles pagination and uses secure query construction.
     */
    private static List<VRNA__Policy__c> runPipelineQuery(
        String searchTerm,
        String ownership,
        List<String> statuses,
        String effectiveDateFromFilter,
        String effectiveDateToFilter,
        String addedDateFromFilter,
        String addedDateToFilter,
        List<String> lobFilter,
        List<String> riskStateFilter,
        List<String> tagFilter,
        List<String> statusFilter,
        Integer limitVal,
        Integer offsetVal
    ) {
        List<String> whereClauses = new List<String>();
        Id userId = UserInfo.getUserId();
        Boolean hasLeadAdminAccess = checkLeadAdminAccess();

        // Base filter: Renegade Website referral source with specific statuses OR Lead Bank creation source
        String baseWhere =
            '((VRNA__Account__r.VRNA__Referral_Source__c = \'Renegade Website\' ' +
            'AND VRNA__Status__c IN (\'Pre-Qualification\', \'Quoting\')) ' +
            'OR Creation_Source__c = \'Lead Bank\')';
        whereClauses.add(baseWhere);

        // Determine effective ownership (handle default case)
        String effectiveOwnership = ownership;
        if (String.isBlank(effectiveOwnership)) {
            effectiveOwnership = hasLeadAdminAccess ? 'unassigned' : 'assigned';
        }

        // Handle ownership-based filtering
        if (String.isNotBlank(ownership)) {
            addOwnershipWhereClauses(ownership, userId, hasLeadAdminAccess, whereClauses);
        } else {
            // Default behavior based on admin access
            if (hasLeadAdminAccess) {
                // Admins default to unassigned view
                whereClauses.add('Lead_Assigned_To__c = null');
            } else {
                // Regular users default to assigned view
                whereClauses.add('Lead_Assigned_To__c = :userId');
            }
        }

        // Add user ownership filter for non-admin users (only for unassigned views)
        // For assigned and claimed views, we already filter by Lead_Assigned_To__c = :userId, so no need for ownership check
        // This ensures assigned users can see leads assigned to them even if they're not the owner
        if (!hasLeadAdminAccess && effectiveOwnership == 'unassigned') {
            whereClauses.add('(OwnerId = :userId OR Lead_Assigned_To__c = :userId)');
        }

        // Handle status filtering (from ownership filter)
        if (statuses != null && !statuses.isEmpty()) {
            List<String> quotedStatuses = new List<String>();
            for (String status : statuses) {
                quotedStatuses.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            whereClauses.add('VRNA__Status__c IN (' + String.join(quotedStatuses, ',') + ')');
        }

        // Handle status filter (from more filters modal)
        if (statusFilter != null && !statusFilter.isEmpty()) {
            List<String> quotedStatusFilters = new List<String>();
            for (String status : statusFilter) {
                quotedStatusFilters.add('\'' + String.escapeSingleQuotes(status) + '\'');
            }
            whereClauses.add('VRNA__Status__c IN (' + String.join(quotedStatusFilters, ',') + ')');
        }

        // Handle effective date filtering
        if (String.isNotBlank(effectiveDateFromFilter)) {
            whereClauses.add('VRNA__Effective_Date__c >= ' + effectiveDateFromFilter);
        }
        if (String.isNotBlank(effectiveDateToFilter)) {
            whereClauses.add('VRNA__Effective_Date__c <= ' + effectiveDateToFilter);
        }

        // Handle added date (CreatedDate) filtering
        if (String.isNotBlank(addedDateFromFilter)) {
            // Format: YYYY-MM-DDTHH:MM:SSZ
            whereClauses.add('CreatedDate >= ' + addedDateFromFilter + 'T00:00:00.000Z');
        }
        if (String.isNotBlank(addedDateToFilter)) {
            // Format: YYYY-MM-DDTHH:MM:SSZ
            whereClauses.add('CreatedDate <= ' + addedDateToFilter + 'T23:59:59.999Z');
        }

        // Handle LOB (Policy Type) filtering
        if (lobFilter != null && !lobFilter.isEmpty()) {
            List<String> quotedLobFilters = new List<String>();
            for (String lob : lobFilter) {
                quotedLobFilters.add('\'' + String.escapeSingleQuotes(lob) + '\'');
            }
            whereClauses.add('VRNA__Policy_Type__c IN (' + String.join(quotedLobFilters, ',') + ')');
        }

        // Handle Risk State filtering
        if (riskStateFilter != null && !riskStateFilter.isEmpty()) {
            List<String> quotedRiskStateFilters = new List<String>();
            for (String riskState : riskStateFilter) {
                quotedRiskStateFilters.add('\'' + String.escapeSingleQuotes(riskState) + '\'');
            }
            whereClauses.add(
                '(VRNA__Policy_Issuing_State_picklist__c IN (' +
                    String.join(quotedRiskStateFilters, ',') +
                    ') OR VRNA__Account__r.ShippingStateCode IN (' +
                    String.join(quotedRiskStateFilters, ',') +
                    '))'
            );
        }

        // Handle Tag filtering
        if (tagFilter != null && !tagFilter.isEmpty()) {
            List<String> quotedTagFilters = new List<String>();
            for (String tag : tagFilter) {
                quotedTagFilters.add('\'' + String.escapeSingleQuotes(tag) + '\'');
            }
            whereClauses.add('Tag__c IN (' + String.join(quotedTagFilters, ',') + ')');
        }

        // Handle search term
        if (String.isNotBlank(searchTerm)) {
            String safeSearchPattern = '%' + String.escapeSingleQuotes(searchTerm) + '%';
            whereClauses.add(
                '(VRNA__Account__r.Name LIKE \'' +
                    safeSearchPattern +
                    '\' OR ' +
                    'VRNA__Account__r.VRNA__Email__c LIKE \'' +
                    safeSearchPattern +
                    '\' OR ' +
                    'VRNA__Account__r.Phone LIKE \'' +
                    safeSearchPattern +
                    '\' OR ' +
                    'VRNA__Account__r.VRNA__Cell_Phone__c LIKE \'' +
                    safeSearchPattern +
                    '\')'
            );
        }

        String query =
            'SELECT Id, Name, VRNA__Account__c, VRNA__Account__r.Name, ' +
            'VRNA__Account__r.VRNA__Email__c, VRNA__Account__r.Phone, VRNA__Account__r.VRNA__Cell_Phone__c, ' +
            'VRNA__Account__r.VRNA__Referral_Source__c, ' +
            'VRNA__Policy_Type__c, VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Target_Premium__c, ' +
            'VRNA__Policy_Issuing_State_picklist__c, Lead_Assigned_To__c, Lead_Assigned_To__r.Name, ' +
            'CreatedDate, VRNA__Account__r.ShippingStateCode, OwnerId, Owner.Name, Tag__c, LastModifiedDate, ' +
            'Lead_Bank__r.Assign_Window__c, VRNA__Department__c ' +
            'FROM VRNA__Policy__c';

        if (!whereClauses.isEmpty()) {
            query += ' WHERE ' + String.join(whereClauses, ' AND ');
        }

        query += ' ORDER BY CreatedDate DESC LIMIT ' + limitVal + ' OFFSET ' + offsetVal;

        return Database.query(query);
    }

    /**
     * @description
     *   Helper method to add ownership-based WHERE clauses
     */
    private static void addOwnershipWhereClauses(
        String ownership,
        Id userId,
        Boolean hasLeadAdminAccess,
        List<String> whereClauses
    ) {
        switch on ownership {
            when 'assigned' {
                if (hasLeadAdminAccess) {
                    // Admins see all assigned leads
                    whereClauses.add('Lead_Assigned_To__c != null');
                } else {
                    // Regular users see only their assigned leads that are not yet claimed
                    // (assigned to them but OwnerId != userId)
                    whereClauses.add('Lead_Assigned_To__c = :userId AND OwnerId != :userId');
                }
            }
            when 'unassigned' {
                // Both admins and regular users see unassigned leads
                whereClauses.add('Lead_Assigned_To__c = null');
            }
            when 'claimed' {
                if (hasLeadAdminAccess) {
                    // Admins see all claimed leads (where OwnerId = Lead_Assigned_To__c)
                    whereClauses.add('Lead_Assigned_To__c != null AND OwnerId = Lead_Assigned_To__c');
                } else {
                    // Regular users see only their claimed leads (assigned to them and OwnerId = userId)
                    whereClauses.add('Lead_Assigned_To__c = :userId AND OwnerId = :userId');
                }
            }
        }
    }

    /**
     * @description
     *   Checks which accounts have multiple Lead Bank policies (for Bundle Lead tag)
     * @param accountIds Set of Account IDs to check
     * @return Map of Account ID to Boolean (true if account has multiple Lead Bank policies)
     */
    private static Map<Id, Boolean> getAccountsWithMultiplePolicies(Set<Id> accountIds) {
        Map<Id, Boolean> result = new Map<Id, Boolean>();

        if (accountIds.isEmpty()) {
            return result;
        }

        // Query for accounts with multiple Lead Bank policies
        // Base filter: Renegade Website referral source with specific statuses OR Lead Bank creation source
        String baseWhere =
            '((VRNA__Account__r.VRNA__Referral_Source__c = \'Renegade Website\' ' +
            'AND VRNA__Status__c IN (\'Pre-Qualification\', \'Quoting\')) ' +
            'OR Creation_Source__c = \'Lead Bank\')';

        // Aggregate query to count policies per account
        List<AggregateResult> aggResults = [
            SELECT VRNA__Account__c accountId, COUNT(Id) policyCount
            FROM VRNA__Policy__c
            WHERE
                VRNA__Account__c IN :accountIds
                AND ((VRNA__Account__r.VRNA__Referral_Source__c = 'Renegade Website'
                AND VRNA__Status__c IN ('Pre-Qualification', 'Quoting'))
                OR Creation_Source__c = 'Lead Bank')
            GROUP BY VRNA__Account__c
        ];

        for (AggregateResult agg : aggResults) {
            Id accountId = (Id) agg.get('accountId');
            Integer count = (Integer) agg.get('policyCount');
            result.put(accountId, count > 1);
        }

        // Initialize accounts with single policy as false
        for (Id accountId : accountIds) {
            if (!result.containsKey(accountId)) {
                result.put(accountId, false);
            }
        }

        return result;
    }

    /**
     * @description
     *   Calculates Lead Bank tags for a policy based on business rules
     * @param policy Policy record
     * @param accountHasMultiplePolicies Map indicating if account has multiple policies
     * @return String representing the tag(s) - can be comma-separated for multiple tags
     */
    private static String calculateLeadBankTag(VRNA__Policy__c policy, Map<Id, Boolean> accountHasMultiplePolicies) {
        List<String> tags = new List<String>();
        Date today = Date.today();
        Date createdDate = policy.CreatedDate != null
            ? Date.newInstance(policy.CreatedDate.year(), policy.CreatedDate.month(), policy.CreatedDate.day())
            : null;

        // Check for New Lead (stays for 5 days from lead added date)
        Boolean isNewLead = false;
        if (createdDate != null) {
            Integer daysSinceCreation = createdDate.daysBetween(today);
            isNewLead = daysSinceCreation <= 5;
        }

        // Check for Urgent (if today is less than 5 days from effective date)
        Boolean isUrgent = false;
        if (policy.VRNA__Effective_Date__c != null) {
            Integer daysUntilEffective = today.daysBetween(policy.VRNA__Effective_Date__c);
            isUrgent = daysUntilEffective >= 0 && daysUntilEffective < 5;
        }

        // Check for Late (if no action taken - status unchanged for 6+ days)
        // "No action" means status hasn't changed, so we check if CreatedDate is 6+ days ago
        // and status is still in initial states
        Boolean isLate = false;
        if (createdDate != null) {
            Integer daysSinceCreation = createdDate.daysBetween(today);
            // If created 6+ days ago and status is still in initial states (Pre-Qualification or Quoting)
            if (daysSinceCreation >= 6) {
                String status = policy.VRNA__Status__c;
                if (status == 'Pre-Qualification' || status == 'Quoting') {
                    isLate = true;
                }
            }
        }

        // Check for Bundle Lead (if account has multiple policies)
        Boolean isBundleLead = false;
        if (policy.VRNA__Account__c != null && accountHasMultiplePolicies != null) {
            isBundleLead = accountHasMultiplePolicies.get(policy.VRNA__Account__c) == true;
        }

        // Check for High Intent (Referral Source: Referral Partner, Customer Referral, or Agency Website)
        Boolean isHighIntent = false;
        String referralSource = policy.VRNA__Account__r?.VRNA__Referral_Source__c;
        if (referralSource != null) {
            isHighIntent =
                referralSource == 'Referral Partner' ||
                referralSource == 'Customer Referral' ||
                referralSource == 'Agency Website';
        }

        // Tag rules:
        // - Can be New and Bundle at the same time
        // - Cannot be New and Urgent at the same time (it's either New or Urgent)
        // - Late can appear with other tags
        // - High Intent can appear with other tags
        // - Bundle can appear with other tags

        // Priority: New/Urgent (mutually exclusive), then Late, then Bundle, then High Intent
        if (isNewLead && !isUrgent) {
            tags.add('New');
        } else if (isUrgent) {
            tags.add('Urgent');
        }

        if (isLate) {
            tags.add('Late');
        }

        if (isBundleLead) {
            tags.add('Bundle Lead');
        }

        if (isHighIntent) {
            tags.add('High Intent');
        }

        return String.join(tags, ', ');
    }

    /**
     * @description
     *   Maps Policy records to maps for LWC consumption.
     *   For non-admin users, masks Account, Email, and Phone fields.
     * @param records List of Policy records to map
     * @param currentUserId Current user ID
     * @param hasAdminAccess Whether the user has admin access
     * @param accountHasMultiplePolicies Map indicating if accounts have multiple policies
     * @return List of maps representing pipeline records
     */
    private static List<Map<String, Object>> mapResults(
        List<VRNA__Policy__c> records,
        Id currentUserId,
        Boolean hasAdminAccess,
        Map<Id, Boolean> accountHasMultiplePolicies
    ) {
        List<Map<String, Object>> results = new List<Map<String, Object>>();

        for (VRNA__Policy__c policy : records) {
            // Admin users can always see Account, Email, and Phone
            // Non-admin users can only see these if they've claimed the lead (OwnerId == currentUserId)
            Boolean canViewSensitiveInfo = hasAdminAccess || (policy.OwnerId == currentUserId);

            Map<String, Object> recordMap = new Map<String, Object>{
                'Id' => policy.Id,
                'Name' => policy.Name,
                'accountName' => canViewSensitiveInfo ? policy.VRNA__Account__r?.Name : null,
                'accountId' => canViewSensitiveInfo ? policy.VRNA__Account__c : null,
                'accountUrl' => (canViewSensitiveInfo && policy.VRNA__Account__c != null)
                    ? '/lightning/r/Account/' + policy.VRNA__Account__c + '/view'
                    : null,
                'policyUrl' => '/lightning/r/VRNA__Policy__c/' +
                policy.Id +
                '/view',
                'email' => canViewSensitiveInfo ? policy.VRNA__Account__r?.VRNA__Email__c : null,
                'phone' => canViewSensitiveInfo
                    ? (policy.VRNA__Account__r?.Phone ?? policy.VRNA__Account__r?.VRNA__Cell_Phone__c)
                    : null,
                'policyType' => policy.VRNA__Policy_Type__c,
                'Status__c' => policy.VRNA__Status__c,
                'Effective_Date__c' => policy.VRNA__Effective_Date__c,
                'targetPremium' => policy.VRNA__Target_Premium__c,
                'riskState' => policy.VRNA__Policy_Issuing_State_picklist__c,
                'assignedTo' => policy.Lead_Assigned_To__c,
                'department' => policy.VRNA__Department__c,
                'assignedToName' => policy.Lead_Assigned_To__r?.Name,
                'ReferralSource' => policy.VRNA__Account__r?.VRNA__Referral_Source__c,
                'ownerName' => policy.Owner?.Name,
                'ownerId' => policy.OwnerId,
                'createdDate' => policy.CreatedDate,
                'lastModifiedDate' => policy.LastModifiedDate,
                // Claim status: Claimed if OwnerId matches Lead_Assigned_To__c (lead has been claimed)
                'isClaimed' => (policy.Lead_Assigned_To__c != null &&
                policy.OwnerId == policy.Lead_Assigned_To__c),
                // Claim date: Use LastModifiedDate when lead was claimed (when OwnerId was set to match Lead_Assigned_To__c)
                'claimDate' => (policy.Lead_Assigned_To__c != null &&
                    policy.OwnerId == policy.Lead_Assigned_To__c)
                    ? policy.LastModifiedDate
                    : null,
                // Assigned Window from Lead_Bank__c object
                'assignedWindow' => (policy.Lead_Bank__r != null) ? policy.Lead_Bank__r.Assign_Window__c : null,
                // Calculate Lead Bank tag
                'leadBankTag' => calculateLeadBankTag(policy, accountHasMultiplePolicies)
            };
            results.add(recordMap);
        }

        return results;
    }

    /**
     * @description
     *   Assigns a lead (Policy) to a user by setting Lead_Assigned_To__c field.
     * @param policyId The Policy ID to assign.
     * @param assignedToUserId The User ID to assign the lead to.
     * @param assignWindowDate The date for the assignment window.
     * @param assignType The type of assignment ('assign' or 're-assign').
     * @return Boolean indicating success.
     */
    @AuraEnabled
    public static Boolean assignLead(Id policyId, Id assignedToUserId, Date assignWindowDate, String assignType) {
        // CRUD check
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Policy records.');
        }

        // Field level security check
        if (!Schema.sObjectType.VRNA__Policy__c.fields.Lead_Assigned_To__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Lead Assigned To field.');
        }

        try {
            // Get Policy with all fields needed for Lead_Bank__c creation and email
            VRNA__Policy__c policy = [
                SELECT
                    Id,
                    Lead_Assigned_To__c,
                    Creation_Source__c,
                    VRNA__Policy_Type__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    VRNA__Target_Premium__c,
                    Lead_Bank__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            // Verify this is a Lead Bank policy
            if (policy.Creation_Source__c != 'Lead Bank') {
                throw new AuraHandledException('This policy is not a Lead Bank lead.');
            }

            if (assignType == 're-assign') {
                // Update Lead_Bank__c record with new assigned user and assign window
                Lead_Bank__c leadBank = [
                    SELECT Id, Lead_Assigned_To__c, Assign_Window__c
                    FROM Lead_Bank__c
                    WHERE Policy__c = :policyId
                    LIMIT 1
                ];
                leadBank.Lead_Assigned_To__c = assignedToUserId;
                if (assignWindowDate != null) {
                    leadBank.Assign_Window__c = assignWindowDate;
                }
                update leadBank;
            } else if (assignType == 'assign') {
                // Create new Lead_Bank__c record to trigger the flow notification
                // The flow only triggers on CREATE (not UPDATE), so we always create a new record
                // The flow itself will handle deleting old Lead_Bank__c records with the same Policy__c
                // The flow requires Policy__c, Policy_Type__c, Risk_State__c, and Lead_Assigned_To__c to be NOT NULL

                Lead_Bank__c newLeadBank = new Lead_Bank__c();
                newLeadBank.Policy__c = policy.Id;
                newLeadBank.Policy_Type__c = policy.VRNA__Policy_Type__c;
                newLeadBank.Risk_State__c = policy.VRNA__Policy_Issuing_State_picklist__c;
                newLeadBank.Target_Premium__c = policy.VRNA__Target_Premium__c;
                newLeadBank.Lead_Assigned_To__c = assignedToUserId;
                newLeadBank.Lead_Status__c = 'Unclaimed';
                if (assignWindowDate != null) {
                    newLeadBank.Assign_Window__c = assignWindowDate;
                }
                insert newLeadBank;
                policy.Lead_Bank__c = newLeadBank.Id;
            }

            // Update the Policy assignment first
            policy.Lead_Assigned_To__c = assignedToUserId;
            update policy;

            return true;
        } catch (Exception e) {
            throw new AuraHandledException('Error assigning lead: ' + e.getMessage());
        }
    }

    /**
     * @description
     *   Claims a lead (Policy) by updating both Lead_Assigned_To__c and OwnerId to the current user.
     *   Similar to underwriting claimSubmission - changes ownership from original owner to claiming user.
     * @param policyId The Policy ID to claim.
     * @return Boolean indicating success.
     */
    @AuraEnabled
    public static Boolean claimLead(Id policyId) {
        // CRUD check
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Policy records.');
        }

        // Field level security check
        if (!Schema.sObjectType.VRNA__Policy__c.fields.Lead_Assigned_To__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Lead Assigned To field.');
        }

        if (!Schema.sObjectType.VRNA__Policy__c.fields.OwnerId.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Owner field.');
        }

        try {
            Id currentUserId = UserInfo.getUserId();

            VRNA__Policy__c policy = [
                SELECT Id, Lead_Assigned_To__c, OwnerId, Creation_Source__c, VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            // Verify this is a Lead Bank policy
            if (policy.Creation_Source__c != 'Lead Bank') {
                throw new AuraHandledException('This policy is not a Lead Bank lead.');
            }

            // Verify the lead is assigned to the current user
            if (policy.Lead_Assigned_To__c != currentUserId) {
                throw new AuraHandledException('This lead is not assigned to you.');
            }

            // Update Lead_Assigned_To__c
            policy.Lead_Assigned_To__c = currentUserId;

            // Use reusable service to update Policy ownership and related fields from Employee Account
            RI_LeadBankPolicyOwnershipService.updatePolicyOwnershipFromEmployeeAccount(policy, currentUserId);

            update policy;

            return true;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming lead: ' + e.getMessage());
        }
    }
}
