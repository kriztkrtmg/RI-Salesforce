/**
 * @description Helper class for managing user-specific automation activations
 *              Contains business logic for producer/account manager automation activation
 * @author Renegade Product Team
 * @date 2025
 */
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.NcssMethodCount, PMD.StdCyclomaticComplexity')
public with sharing class RI_CommAutomationUserActivationHelper {
    /**
     * @description Gets all active automations available to the current user
     *              Only returns automations that are globally active (admin activated)
     * @return List of automations with user activation status
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<RI_CommAutoUserActivationController.AutomationWithUserStatus> getAutomationsForUser() {
        try {
            String userId = UserInfo.getUserId();

            // Get all globally active automations
            List<Communication_Automation__c> globallyActiveAutomations = queryGloballyActiveAutomations();

            // Get user activations for current user
            Map<Id, Communication_Automation_User_Activation__c> userActivationsMap = getUserActivationsMap(userId);

            Boolean isAdmin = RI_CommAutomationUserPermissions.isSystemAdministrator();
            Boolean isAgencyManager = !isAdmin && RI_CommAutomationUserPermissions.isAgencyManager(userId);

            // Build response with user activation status.
            // Subscription counts are loaded lazily per automation when the subscriber pill is opened,
            // so we pass null here to avoid a bulk count query on every dashboard load.
            Map<Id, Integer> subscriptionCounts;
            subscriptionCounts = null;

            return buildAutomationStatusList(
                globallyActiveAutomations,
                userActivationsMap,
                isAdmin,
                isAgencyManager,
                subscriptionCounts
            );
        } catch (Exception e) {
            Logger.error('Error getting automations for user: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error retrieving automations: ' + e.getMessage());
        }
    }

    /**
     * @description Toggles automation activation for the current user
     * @param automationId The automation to activate/deactivate
     * @param isActive Whether to activate or deactivate
     * @return The activation record ID
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static String toggleUserAutomation(String automationId, Boolean isActive) {
        try {
            String userId = UserInfo.getUserId();

            // Check if activation record exists
            List<Communication_Automation_User_Activation__c> existingActivations = queryExistingActivations(
                automationId,
                userId
            );

            Communication_Automation_User_Activation__c activation;

            if (existingActivations.isEmpty()) {
                activation = createNewActivation(automationId, userId, isActive);
                Logger.info('Created user activation: ' + activation.Id + ' for automation: ' + automationId);
            } else {
                activation = updateExistingActivation(existingActivations[0], isActive);
                Logger.info('Updated user activation: ' + activation.Id + ' to active: ' + isActive);
            }

            Logger.saveLog();
            return activation.Id;
        } catch (Exception e) {
            Logger.error('Error toggling user automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error updating automation: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the count of records that would be affected by user activations
     * @param automationId The automation ID
     * @param targetObject The target object
     * @param whereClause The automation's where clause
     * @return Number of records that would be affected
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static Integer getUserActivationRecordCount(String automationId, String targetObject, String whereClause) {
        try {
            // Check CRUD permissions
            if (!Schema.sObjectType.Communication_Automation__c.isAccessible()) {
                Logger.error('User does not have access to Communication_Automation__c');
                return 0;
            }

            // Query automation to check type
            Communication_Automation__c automation = [
                SELECT Id, Type__c, Owner.Profile.Name, Job_Id__c
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            // First get all records matching the automation's where clause
            String query = buildRecordQuery(targetObject, whereClause);
            List<SObject> allMatchingRecords = Database.query(query);

            // If automation is System Automation type and created by admin, skip user activation filter
            // System Automation admin automations run for all producers without user activation check
            Boolean isAdminCreatedStandard =
                automation.Type__c == 'System Automation' &&
                automation.Owner.Profile.Name == 'System Administrator';

            if (isAdminCreatedStandard) {
                Logger.info(
                    'Skipping user activation filter for System Automation admin automation count: ' + automationId
                );
                return allMatchingRecords.size();
            }

            List<Id> recordIds = extractRecordIds(allMatchingRecords);

            // Filter by user activations using filter helper
            List<Id> filteredRecords = RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations(
                automationId,
                recordIds,
                targetObject
            );

            return filteredRecords.size();
        } catch (Exception e) {
            Logger.error('Error getting user activation record count: ' + e.getMessage(), e);
            Logger.saveLog();
            return 0;
        }
    }

    /**
     * @description Retrieves the list of users who have activated a custom automation.
     * @param automationId The automation identifier to retrieve subscribers for.
     * @return List of subscriber detail wrappers.
     */
    public static List<RI_CommAutomationWrapperHelper.AutomationSubscriberInfo> getAutomationSubscribers(
        String automationId
    ) {
        List<RI_CommAutomationWrapperHelper.AutomationSubscriberInfo> subscribers = new List<RI_CommAutomationWrapperHelper.AutomationSubscriberInfo>();

        if (String.isBlank(automationId)) {
            return subscribers;
        }

        Id automationIdValue;
        try {
            automationIdValue = (Id) automationId;
        } catch (Exception ex) {
            Logger.error('Invalid automation Id provided for subscriber lookup: ' + ex.getMessage(), ex);
            return subscribers;
        }

        // Only allow:
        // - System Administrators, or
        // - Agency Managers/Owners viewing their own Custom automations
        Boolean isAdmin = RI_CommAutomationUserPermissions.isSystemAdministrator();
        Id currentUserId = UserInfo.getUserId();

        Communication_Automation__c automation;
        try {
            automation = [
                SELECT Id, OwnerId, Type__c, Job_Id__c
                FROM Communication_Automation__c
                WHERE Id = :automationIdValue
                LIMIT 1
            ];
        } catch (Exception ex) {
            Logger.error('Error loading automation for subscriber lookup: ' + ex.getMessage(), ex);
            return subscribers;
        }

        Boolean isOwnerAgencyManager =
            !isAdmin &&
            automation != null &&
            automation.OwnerId == currentUserId &&
            (automation.Type__c == 'Custom' ||
            automation.Type__c == null) &&
            RI_CommAutomationUserPermissions.isAgencyManager(currentUserId);

        if (!isAdmin && !isOwnerAgencyManager) {
            return subscribers;
        }

        List<Communication_Automation_User_Activation__c> activations = RI_CommAutomationUserFilterHelper.getActiveUserSubscriptions(
            automationIdValue
        );

        for (Communication_Automation_User_Activation__c activation : activations) {
            subscribers.add(new RI_CommAutomationWrapperHelper.AutomationSubscriberInfo(activation));
        }

        return subscribers;
    }

    // ========== Private Helper Methods ==========

    /**
     * @description Queries all globally active automations visible to current user
     * @return List of active automations
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static List<Communication_Automation__c> queryGloballyActiveAutomations() {
        List<Id> visibleOwnerIds = RI_CommAutomationUserPermissions.getVisibleOwnerIds();
        Boolean isAdmin = RI_CommAutomationUserPermissions.isSystemAdministrator();
        Boolean isAgencyManager = !isAdmin && RI_CommAutomationUserPermissions.isAgencyManager(UserInfo.getUserId());
        Id currentUserId = UserInfo.getUserId();

        Logger.info(
            'queryGloballyActiveAutomations - currentUserId=' +
                currentUserId +
                ', isAdmin=' +
                isAdmin +
                ', isAgencyManager=' +
                isAgencyManager
        );
        // Log visible owner Ids as a comma-separated String list for debugging
        List<String> visibleOwnerIdStrings = new List<String>();
        for (Id ownerIdVal : visibleOwnerIds) {
            visibleOwnerIdStrings.add(String.valueOf(ownerIdVal));
        }
        Logger.info('queryGloballyActiveAutomations - visibleOwnerIds=' + String.join(visibleOwnerIdStrings, ','));

        // Load user context once for targeting checks:
        // agency names (Agency__r.Name) where the current user is an active member.
        // We intentionally work with names here to match Target_Agencies__c, which stores
        // agency labels like "Renegade Insurance" rather than Ids.
        Set<String> currentUserAgencyNames = getUserAgencyNames(currentUserId);
        Logger.info(
            'queryGloballyActiveAutomations - currentUserAgencyNames=' +
            String.join(new List<String>(currentUserAgencyNames), ',')
        );

        List<Communication_Automation__c> allAutomations = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Lifecycle_Stage__c,
                Period__c,
                Sub_Menu__c,
                Biz_Days_From_Anchor__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Description__c,
                Where_Clause__c,
                Last_Execution_Time__c,
                Next_Execution_Time__c,
                OwnerId,
                Owner.Name,
                Owner.ProfileId,
                Type__c,
                Owner.Profile.Name,
                Target_Producers__c,
                Target_Agencies__c,
                Job_Id__c,
                (
                    SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                    FROM Email_Automations__r
                ),
                (
                    SELECT Id, SMS_Template__c, Recipient_Type__c, Custom_Message__c
                    FROM SMS_Automations__r
                ),
                (
                    SELECT Id, Task_Subject__c, Task_Description__c, Task_Type__c, Task_Priority__c, Assignee_Type__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Schedule_Frequency__c != 'Immediate'
            ORDER BY Lifecycle_Stage__c, CreatedDate DESC
        ];

        // Admin can see all automations
        if (isAdmin) {
            // Persist query debug logs for admin view as well
            Logger.saveLog();
            return allAutomations;
        }

        Set<Id> ownerIdSet = new Set<Id>(visibleOwnerIds);
        List<Communication_Automation__c> filteredAutomations = new List<Communication_Automation__c>();

        for (Communication_Automation__c automation : allAutomations) {
            Logger.info(
                'queryGloballyActiveAutomations - evaluating automation Id=' +
                    automation.Id +
                    ', Name=' +
                    automation.Name +
                    ', OwnerId=' +
                    automation.OwnerId +
                    ', OwnerProfile=' +
                    (automation.Owner != null &&
                        automation.Owner.Profile != null
                        ? automation.Owner.Profile.Name
                        : 'null') +
                    ', Type__c=' +
                    automation.Type__c +
                    ', Target_Producers__c=' +
                    automation.Target_Producers__c +
                    ', Target_Agencies__c=' +
                    automation.Target_Agencies__c
            );
            Boolean shouldInclude = false;

            // Agency Manager/Owner can see:
            // - Their own automations
            // - Automations assigned to them
            // - Automations created by their agency members (ownerId in visibleOwnerIds)
            // - All admin-owned automations (same as producer view)
            if (isAgencyManager) {
                if (
                    ownerIdSet.contains(automation.OwnerId) ||
                    automation.OwnerId == currentUserId ||
                    (automation.Owner != null &&
                    automation.Owner.Profile != null &&
                    automation.Owner.Profile.Name == 'System Administrator')
                ) {
                    shouldInclude = true;
                    Logger.info('queryGloballyActiveAutomations - including automation for agency manager.');
                }
            } else {
                // Regular users can see:
                // - Their own automations
                // - All Custom automations created by admins
                // - All Standard automations created by admins (now visible to everyone)
                // - Agency-manager-owned automations where the user is explicitly targeted
                //   via Target_Producers__c or Target_Agencies__c.
                if (automation.OwnerId == currentUserId) {
                    shouldInclude = true;
                } else if (
                    automation.Owner != null &&
                    automation.Owner.Profile != null &&
                    automation.Owner.Profile.Name == 'System Administrator'
                ) {
                    // Show both Custom/Library and System Automation admin automations
                    shouldInclude = true;
                } else if (
                    ownerIdSet.contains(automation.OwnerId) &&
                    (automation.Type__c == 'Custom' ||
                    automation.Type__c == 'Library' ||
                    automation.Type__c == null) &&
                    isUserTargetedByAutomation(automation, currentUserId, currentUserAgencyNames)
                ) {
                    shouldInclude = true;
                    Logger.info(
                        'queryGloballyActiveAutomations - including manager/owner automation targeted to current user.'
                    );
                } else {
                    Logger.info('queryGloballyActiveAutomations - excluding automation for current user.');
                }
            }

            if (shouldInclude) {
                filteredAutomations.add(automation);
            }
        }

        // Persist debug logs for non-admin views (producers / agency managers / members)
        Logger.saveLog();
        return filteredAutomations;
    }

    /**
     * @description Gets user activations map for the given user
     *              Keyed by Communication_Automation__c Id, value is the activation record
     *              (may be active or inactive - callers should inspect Is_Active__c as needed).
     * @param userId The user ID
     * @return Map of automation ID to user activation record
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Map<Id, Communication_Automation_User_Activation__c> getUserActivationsMap(String userId) {
        Map<Id, Communication_Automation_User_Activation__c> userActivationsMap = new Map<Id, Communication_Automation_User_Activation__c>();

        List<Communication_Automation_User_Activation__c> userActivations = [
            SELECT Id, Communication_Automation__c, User__c, Is_Active__c, Filter_Type__c, Agency__c, Branch__c
            FROM Communication_Automation_User_Activation__c
            WHERE User__c = :userId
        ];

        for (Communication_Automation_User_Activation__c activation : userActivations) {
            if (activation.Communication_Automation__c != null) {
                userActivationsMap.put(activation.Communication_Automation__c, activation);
            }
        }

        return userActivationsMap;
    }

    /**
     * @description Checks if an automation is owned by an agency manager/owner.
     *              Uses the central permission helper to determine whether the
     *              owner is an agency manager (non-admin with managed/owned Agency__c).
     * @param automation The automation to check
     * @return Boolean True if owned by an agency manager/owner
     */
    @TestVisible
    private static Boolean isAgencyManagerOwnedAutomation(Communication_Automation__c automation) {
        if (automation == null || automation.OwnerId == null) {
            return false;
        }
        // Do not treat admin-owned automations as agency-managed here
        if (RI_CommAutomationUserPermissions.isSystemAdministratorUser(automation.OwnerId)) {
            return false;
        }
        return RI_CommAutomationUserPermissions.isAgencyManager(automation.OwnerId);
    }

    /**
     * @description Determines whether a user is explicitly targeted by an automation via
     *              Target_Producers__c (user Ids) or Target_Agencies__c (agency labels).
     *              Target_Agencies__c stores agency/branch names (e.g., "Renegade Insurance"),
     *              so we compare against Agency__r.Name values from Agency_Member__c.
     * @param automation The automation configuration
     * @param userId The user Id to evaluate
     * @param userAgencyNames Set of agency names where the user is an active member
     * @return Boolean True if the user is targeted; false otherwise
     */
    @TestVisible
    private static Boolean isUserTargetedByAutomation(
        Communication_Automation__c automation,
        Id userId,
        Set<String> userAgencyNames
    ) {
        if (automation == null || userId == null) {
            return false;
        }

        Boolean hasProducerTargets = String.isNotBlank(automation.Target_Producers__c);
        Boolean hasAgencyTargets = String.isNotBlank(automation.Target_Agencies__c);

        // If no explicit targets are configured for a manager-owned automation, treat all
        // members of the manager's agencies as "targeted". queryGloballyActiveAutomations
        // already ensures that this helper is only invoked for users whose agency manager/owner
        // matches automation.OwnerId, so a non-empty userAgencyNames set implies membership in
        // one of the manager's agencies.
        if (!hasProducerTargets && !hasAgencyTargets) {
            Boolean result = userAgencyNames != null && !userAgencyNames.isEmpty();
            Logger.info(
                'isUserTargetedByAutomation - no explicit targets; userAgencyNames=' +
                    (userAgencyNames != null ? String.join(new List<String>(userAgencyNames), ',') : 'null') +
                    ', result=' +
                    result
            );
            return result;
        }

        // 1) Check explicit producer targets (user Ids stored in Target_Producers__c)
        if (hasProducerTargets) {
            Set<String> producerIds = parseIdSet(automation.Target_Producers__c);
            Boolean match = producerIds.contains((String) userId);
            Logger.info(
                'isUserTargetedByAutomation - producer targets present; userId=' +
                    userId +
                    ', producerIds=' +
                    String.join(new List<String>(producerIds), ',') +
                    ', matched=' +
                    match
            );
            if (match) {
                return true;
            }
        }

        // 2) Check agency targets via Agency_Member__c memberships by name:
        //    if any of the user's agency names is in Target_Agencies__c, they are targeted.
        if (hasAgencyTargets && userAgencyNames != null && !userAgencyNames.isEmpty()) {
            Set<String> targetAgencyNames = parseIdSet(automation.Target_Agencies__c);
            Boolean anyMatch = false;
            for (String agencyName : userAgencyNames) {
                if (targetAgencyNames.contains(agencyName)) {
                    anyMatch = true;
                    break;
                }
            }
            Logger.info(
                'isUserTargetedByAutomation - agency targets present; userAgencyNames=' +
                    String.join(new List<String>(userAgencyNames), ',') +
                    ', targetAgencyNames=' +
                    String.join(new List<String>(targetAgencyNames), ',') +
                    ', anyMatch=' +
                    anyMatch
            );
            if (anyMatch) {
                return true;
            }
        }

        Logger.info('isUserTargetedByAutomation - user NOT targeted by automation.');
        return false;
    }

    /**
     * @description Returns the set of agency names (Agency__r.Name) where the user is an active member.
     *              Used for targeting agency members when only agencies (and not explicit members)
     *              are selected on an automation owned by an Agency Manager.
     * @param userId The User Id
     * @return Set<String> Agency names where the user is an active Agency_Member__c
     */
    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Set<String> getUserAgencyNames(Id userId) {
        Set<String> agencyNames = new Set<String>();

        if (userId == null) {
            return agencyNames;
        }

        try {
            List<Agency_Member__c> memberships = [
                SELECT Agency__r.Name
                FROM Agency_Member__c
                WHERE User__c = :userId AND Active_Status__c = 'Active' AND Agency__c != NULL
            ];

            for (Agency_Member__c membership : memberships) {
                if (membership.Agency__r != null && String.isNotBlank(membership.Agency__r.Name)) {
                    agencyNames.add(membership.Agency__r.Name);
                }
            }
        } catch (Exception e) {
            Logger.error('Error getting user agency membership names: ' + e.getMessage(), e);
        }

        return agencyNames;
    }

    /**
     * @description Parses a comma-separated list of Ids into a Set<String> with trimming.
     * @param commaSeparatedIds Comma-separated Id list
     * @return Set<String> Set of trimmed Id strings
     */
    @TestVisible
    private static Set<String> parseIdSet(String commaSeparatedIds) {
        Set<String> ids = new Set<String>();
        if (String.isBlank(commaSeparatedIds)) {
            return ids;
        }
        for (String rawId : commaSeparatedIds.split(',')) {
            String trimmedId = rawId != null ? rawId.trim() : null;
            if (String.isNotBlank(trimmedId)) {
                ids.add(trimmedId);
            }
        }
        return ids;
    }

    /**
     * @description Builds list of automations with user activation status
     * @param automations List of automations being evaluated.
     * @param userActivationsMap Map of user-activation records keyed by automation Id.
     * @param isAdmin Indicates whether the current user is a system administrator.
     * @param isAgencyManager Indicates whether the current user is an agency manager.
     * @param subscriptionCounts Pre-computed active subscriber counts keyed by automation Id.
     * @return List of automation wrappers with status metadata for the current user.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<RI_CommAutoUserActivationController.AutomationWithUserStatus> buildAutomationStatusList(
        List<Communication_Automation__c> automations,
        Map<Id, Communication_Automation_User_Activation__c> userActivationsMap,
        Boolean isAdmin,
        Boolean isAgencyManager,
        Map<Id, Integer> subscriptionCounts
    ) {
        List<RI_CommAutoUserActivationController.AutomationWithUserStatus> result = new List<RI_CommAutoUserActivationController.AutomationWithUserStatus>();

        for (Communication_Automation__c automation : automations) {
            RI_CommAutoUserActivationController.AutomationWithUserStatus wrapper = new RI_CommAutoUserActivationController.AutomationWithUserStatus();
            wrapper.automation = automation;
            wrapper.userActivationId = null;
            wrapper.isUserActivated = false;
            wrapper.isAdmin = isAdmin;
            wrapper.isAgencyManager = isAgencyManager;
            wrapper.subscriptionCount = 0;
            wrapper.showSubscriptionPill = false;

            if (userActivationsMap.containsKey(automation.Id)) {
                Communication_Automation_User_Activation__c userActivation = userActivationsMap.get(automation.Id);
                wrapper.userActivationId = userActivation.Id;
                wrapper.isUserActivated = userActivation.Is_Active__c;
            }

            Boolean isCustom = (automation.Type__c == 'Custom' ||
            automation.Type__c == 'Library' ||
            automation.Type__c == null);
            Boolean isOwner = automation.OwnerId == UserInfo.getUserId();
            Boolean isAdminOwned =
                automation.Owner != null &&
                automation.Owner.Profile != null &&
                automation.Owner.Profile.Name == 'System Administrator';

            // Show subscription pill:
            // - For admins: admin-owned Custom automations
            // - For agency managers: their own Custom automations
            if ((isAdmin && isCustom && isAdminOwned) || (isAgencyManager && isCustom && isOwner)) {
                wrapper.showSubscriptionPill = true;
                if (subscriptionCounts != null && subscriptionCounts.containsKey(automation.Id)) {
                    wrapper.subscriptionCount = subscriptionCounts.get(automation.Id);
                }
            }

            result.add(wrapper);
        }

        return result;
    }

    /**
     * @description Queries existing activation records
     * @param automationId The automation ID
     * @param userId The user ID
     * @return List of existing activation records
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static List<Communication_Automation_User_Activation__c> queryExistingActivations(
        String automationId,
        String userId
    ) {
        return [
            SELECT Id, Is_Active__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :automationId AND User__c = :userId
            LIMIT 1
        ];
    }

    /**
     * @description Creates a new activation record
     * @param automationId The automation ID
     * @param userId The user ID
     * @param isActive Whether to activate or deactivate
     * @return The created activation record
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Communication_Automation_User_Activation__c createNewActivation(
        String automationId,
        String userId,
        Boolean isActive
    ) {
        Communication_Automation_User_Activation__c activation = new Communication_Automation_User_Activation__c();
        activation.Communication_Automation__c = automationId;
        activation.User__c = userId;
        activation.Is_Active__c = isActive;
        activation.Filter_Type__c = 'Producer'; // Default to Producer

        // No need to store Agency/Branch - get from User relationship at query time

        insert activation;

        return activation;
    }

    /**
     * @description Updates an existing activation record
     * @param activation The existing activation record
     * @param isActive Whether to activate or deactivate
     * @return The updated activation record
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Communication_Automation_User_Activation__c updateExistingActivation(
        Communication_Automation_User_Activation__c activation,
        Boolean isActive
    ) {
        activation.Is_Active__c = isActive;
        update activation;
        return activation;
    }

    /**
     * @description Builds SOQL query for records
     * @param targetObject The target object
     * @param whereClause The where clause
     * @return The SOQL query string
     */
    private static String buildRecordQuery(String targetObject, String whereClause) {
        String query = 'SELECT Id FROM ' + targetObject;
        if (String.isNotBlank(whereClause)) {
            query += ' WHERE ' + whereClause;
        }
        query += ' LIMIT 10000';
        return query;
    }

    /**
     * @description Extracts record IDs from SObject list
     * @param records List of SObjects
     * @return List of record IDs
     */
    private static List<Id> extractRecordIds(List<SObject> records) {
        List<Id> recordIds = new List<Id>();
        for (SObject record : records) {
            recordIds.add(record.Id);
        }
        return recordIds;
    }
}
