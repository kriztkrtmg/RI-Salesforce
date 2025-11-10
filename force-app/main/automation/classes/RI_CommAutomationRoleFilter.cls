/**
 * @description Utility class for role-based filtering in Communication Automation
 * @author Renegade
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationRoleFilter {
    /**
     * @description Appends role-based producer filter to WHERE clause
     * @param whereClause The original WHERE clause
     * @param targetObject The target object (VRNA__Policy__c or Account)
     * @param automationRole The role from Communication_Automation__c.Role__c
     * @param ownerId The owner ID of the automation
     * @return String The enhanced WHERE clause with role-based filter
     */
    public static String appendRoleBasedFilter(
        String whereClause,
        String targetObject,
        String automationRole,
        String ownerId
    ) {
        // Only apply to Policy and Account objects
        if (targetObject != 'VRNA__Policy__c' && targetObject != 'Account') {
            return whereClause;
        }

        // Admin sees everything - no filter
        if (automationRole == 'Admin') {
            return whereClause;
        }

        String roleFilter = buildRoleFilter(automationRole, ownerId);

        if (String.isBlank(roleFilter)) {
            return whereClause;
        }

        // Combine with existing where clause
        if (String.isBlank(whereClause)) {
            return roleFilter;
        } else {
            return '(' + whereClause + ') AND ' + roleFilter;
        }
    }

    /**
     * @description Builds the filter condition based on role
     * @param automationRole The role from Communication_Automation__c.Role__c
     * @param ownerId The owner ID of the automation
     * @return String The role-based filter condition
     */
    private static String buildRoleFilter(String automationRole, String ownerId) {
        if (String.isBlank(automationRole) || String.isBlank(ownerId)) {
            return '';
        }

        switch on automationRole {
            when 'Producer' {
                return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            }
            when 'Agency Member' {
                return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            }
            when 'Agency Manager' {
                return buildAgencyManagerFilter(ownerId);
            }
            when 'Admin' {
                return ''; // No filter for Admin
            }
            when else {
                // Default to Producer behavior for unknown roles
                return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            }
        }
    }

    /**
     * @description Builds filter for Agency Manager - includes all members of their agency
     * @param ownerId The owner ID (Agency Manager's User ID)
     * @return String The filter condition for agency manager
     */
    private static String buildAgencyManagerFilter(String ownerId) {
        try {
            if (!Schema.sObjectType.Agency_Member__c.isAccessible()) {
                return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            }

            // Step 1: Find the Agency_Member__c record for this user
            List<Agency_Member__c> ownerMemberships = [
                SELECT Id, Agency__c, Employee_Record_Account__c, Agency__r.Agency_Manager__c
                FROM Agency_Member__c
                WHERE User__c = :ownerId AND Active_Status__c = 'true'
                LIMIT 1
            ];

            if (ownerMemberships.isEmpty()) {
                // No agency membership found, default to owner only
                return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            }

            Agency_Member__c ownerMembership = ownerMemberships[0];

            // Step 2: Check if this user is the agency manager
            // Compare Employee_Record_Account__c with Agency__c.Agency_Manager__c
            if (ownerMembership.Employee_Record_Account__c != ownerMembership.Agency__r.Agency_Manager__c) {
                // Not the agency manager, treat as regular producer
                return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            }

            Id agencyId = ownerMembership.Agency__c;

            // Step 3: Get all active members of this agency
            List<Agency_Member__c> agencyMembers = [
                SELECT User__c
                FROM Agency_Member__c
                WHERE Agency__c = :agencyId AND Active_Status__c = 'true' AND User__c != NULL
            ];

            if (agencyMembers.isEmpty()) {
                return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            }

            // Step 4: Build IN clause with all agency member User IDs
            Set<String> memberUserIds = new Set<String>();
            for (Agency_Member__c member : agencyMembers) {
                memberUserIds.add('\'' + member.User__c + '\'');
            }

            return 'VRNA__Primary_Producer__c IN (' + String.join(new List<String>(memberUserIds), ',') + ')';
        } catch (Exception e) {
            Logger.error('Error building agency manager filter: ' + e.getMessage(), e);
            // Fallback to owner only on error
            return 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
        }
    }

    /**
     * @description Gets the user IDs to filter by based on role
     * Useful for in-memory filtering or when you need the actual IDs
     * @param automationRole The role from Communication_Automation__c.Role__c
     * @param ownerId The owner ID of the automation
     * @return Set<Id> Set of User IDs to filter by
     */
    public static Set<Id> getUserIdsForRole(String automationRole, String ownerId) {
        Set<Id> userIds = new Set<Id>();

        if (String.isBlank(automationRole) || String.isBlank(ownerId)) {
            return userIds;
        }

        switch on automationRole {
            when 'Admin' {
                return userIds;
            }
            when 'Producer', 'Agency Member' {
                userIds.add(ownerId);
                return userIds;
            }
            when 'Agency Manager' {
                return getAgencyManagerUserIds(ownerId);
            }
            when else {
                userIds.add(ownerId);
                return userIds;
            }
        }
    }

    private static Set<Id> getAgencyManagerUserIds(String ownerId) {
        Set<Id> userIds = new Set<Id>();

        try {
            // Step 1: Find the Agency_Member__c record for this user
            List<Agency_Member__c> ownerMemberships = [
                SELECT Id, Agency__c, Employee_Record_Account__c, Agency__r.Agency_Manager__c
                FROM Agency_Member__c
                WHERE User__c = :ownerId AND Active_Status__c = 'true'
                LIMIT 1
            ];

            if (ownerMemberships.isEmpty()) {
                userIds.add(ownerId);
                return userIds;
            }

            Agency_Member__c ownerMembership = ownerMemberships[0];

            // Step 2: Check if this user is the agency manager
            if (ownerMembership.Employee_Record_Account__c != ownerMembership.Agency__r.Agency_Manager__c) {
                userIds.add(ownerId);
                return userIds;
            }

            Id agencyId = ownerMembership.Agency__c;

            // Step 3: Get all active members of this agency
            List<Agency_Member__c> agencyMembers = [
                SELECT User__c
                FROM Agency_Member__c
                WHERE Agency__c = :agencyId AND Active_Status__c = 'true' AND User__c != NULL
            ];

            for (Agency_Member__c member : agencyMembers) {
                userIds.add(member.User__c);
            }

            return userIds;
        } catch (Exception e) {
            Logger.error('Error getting user IDs for Agency Manager: ' + e.getMessage(), e);
            userIds.add(ownerId);
            return userIds;
        }
    }

    /**
     * @description Removes role-based filter from WHERE clause (for UI display)
     * @param whereClause The WHERE clause from database
     * @param automationRole The role from Communication_Automation__c.Role__c
     * @param ownerId The owner ID of the automation
     * @return String The WHERE clause without role-based filter
     */
    public static String removeRoleBasedFilter(String whereClause, String automationRole, String ownerId) {
        if (String.isBlank(whereClause)) {
            return '';
        }

        // For Admin, there's no filter to remove
        if (automationRole == 'Admin') {
            return whereClause;
        }

        String cleanedClause = whereClause;

        // Remove Producer/Agency Member filter (single user)
        if (automationRole == 'Producer' || automationRole == 'Agency Member') {
            String filterPattern = 'VRNA__Primary_Producer__c = \'' + ownerId + '\'';
            cleanedClause = removeFilterPattern(cleanedClause, filterPattern);
        }

        // Remove Agency Manager filter (multiple users)
        if (automationRole == 'Agency Manager') {
            // Try to remove the IN clause pattern
            cleanedClause = cleanedClause.replaceAll(
                '(?i)\\s*AND\\s+VRNA__Primary_Producer__c\\s+IN\\s+\\([^)]+\\)',
                ''
            );
            cleanedClause = cleanedClause.replaceAll(
                '(?i)VRNA__Primary_Producer__c\\s+IN\\s+\\([^)]+\\)\\s+AND\\s+',
                ''
            );
            cleanedClause = cleanedClause.replaceAll('(?i)^VRNA__Primary_Producer__c\\s+IN\\s+\\([^)]+\\)$', '');
        }

        // Clean up any leftover artifacts
        cleanedClause = cleanedClause.replaceAll('(?i)^\\s*AND\\s+', '');
        cleanedClause = cleanedClause.replaceAll('(?i)\\s+AND\\s*$', '');
        cleanedClause = cleanedClause.replaceAll('(?i)^\\(\\s*\\)$', '');
        cleanedClause = cleanedClause.trim();

        // Remove outer parentheses if the entire clause is wrapped
        if (cleanedClause.startsWith('(') && cleanedClause.endsWith(')')) {
            String innerContent = cleanedClause.substring(1, cleanedClause.length() - 1).trim();
            // Only remove if there are no other parentheses groups
            if (!innerContent.contains('(') || innerContent.indexOf('(') > innerContent.lastIndexOf(')')) {
                cleanedClause = innerContent;
            }
        }

        return cleanedClause;
    }

    /**
     * @description Helper method to remove a specific filter pattern from WHERE clause
     */
    private static String removeFilterPattern(String whereClause, String filterPattern) {
        String cleaned = whereClause;

        // Try different positions and formats
        cleaned = cleaned.replaceAll('(?i)\\s*AND\\s+' + Pattern.quote(filterPattern), '');
        cleaned = cleaned.replaceAll('(?i)' + Pattern.quote(filterPattern) + '\\s+AND\\s+', '');
        cleaned = cleaned.replaceAll('(?i)^' + Pattern.quote(filterPattern) + '$', '');
        cleaned = cleaned.replaceAll('(?i)\\(\\s*' + Pattern.quote(filterPattern) + '\\s*\\)\\s*AND\\s+', '');
        cleaned = cleaned.replaceAll('(?i)\\s*AND\\s+\\(\\s*' + Pattern.quote(filterPattern) + '\\s*\\)', '');

        return cleaned;
    }
}
