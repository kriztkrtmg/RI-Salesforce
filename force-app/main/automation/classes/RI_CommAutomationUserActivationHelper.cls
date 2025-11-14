/**
 * @description Helper class for managing user-specific automation activations
 *              Contains business logic for producer/account manager automation activation
 * @author Renegade Product Team
 * @date 2025
 */
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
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

            // Pre-compute subscription counts for admin-owned custom automations (admin viewers only)
            Map<Id, Integer> subscriptionCounts = new Map<Id, Integer>();
            if (isAdmin) {
                Set<Id> adminOwnedCustomAutomationIds = new Set<Id>();
                for (Communication_Automation__c automation : globallyActiveAutomations) {
                    if (
                        automation != null &&
                        automation.Type__c == 'Custom' &&
                        automation.Owner != null &&
                        automation.Owner.Profile != null &&
                        automation.Owner.Profile.Name == 'System Administrator'
                    ) {
                        adminOwnedCustomAutomationIds.add(automation.Id);
                    }
                }

                if (!adminOwnedCustomAutomationIds.isEmpty()) {
                    subscriptionCounts = RI_CommAutomationUserFilterHelper.countActiveUserSubscriptions(
                        adminOwnedCustomAutomationIds
                    );
                }
            }

            // Build response with user activation status
            return buildAutomationStatusList(
                globallyActiveAutomations,
                userActivationsMap,
                isAdmin,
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
                SELECT Id, Type__c, Owner.Profile.Name
                FROM Communication_Automation__c
                WHERE Id = :automationId
                LIMIT 1
            ];

            // First get all records matching the automation's where clause
            String query = buildRecordQuery(targetObject, whereClause);
            List<SObject> allMatchingRecords = Database.query(query);

            // If automation is Standard type and created by admin, skip user activation filter
            // Standard admin automations run for all producers without user activation check
            Boolean isAdminCreatedStandard =
                automation.Type__c == 'Standard' &&
                automation.Owner.Profile.Name == 'System Administrator';

            if (isAdminCreatedStandard) {
                Logger.info('Skipping user activation filter for Standard admin automation count: ' + automationId);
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

        if (!RI_CommAutomationUserPermissions.isSystemAdministrator()) {
            return subscribers;
        }

        Id automationIdValue;
        try {
            automationIdValue = (Id) automationId;
        } catch (Exception ex) {
            Logger.error('Invalid automation Id provided for subscriber lookup: ' + ex.getMessage(), ex);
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

        List<Communication_Automation__c> allAutomations = [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Lifecycle_Stage__c,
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
            return allAutomations;
        }

        Set<Id> ownerIdSet = new Set<Id>(visibleOwnerIds);
        List<Communication_Automation__c> filteredAutomations = new List<Communication_Automation__c>();

        for (Communication_Automation__c automation : allAutomations) {
            Boolean shouldInclude = false;

            // Agency Manager/Owner can see:
            // - Their own automations
            // - Automations assigned to them
            // - Automations created by their agency members
            if (isAgencyManager) {
                if (ownerIdSet.contains(automation.OwnerId) || automation.OwnerId == currentUserId) {
                    shouldInclude = true;
                }
            } else {
                // Regular users can see:
                // - Their own automations
                // - All Custom automations created by admins
                // - All Standard automations created by admins (now visible to everyone)
                if (automation.OwnerId == currentUserId) {
                    shouldInclude = true;
                } else if (automation.Owner.Profile.Name == 'System Administrator') {
                    // Show both Custom and Standard admin automations
                    shouldInclude = true;
                }
            }

            if (shouldInclude) {
                filteredAutomations.add(automation);
            }
        }

        return filteredAutomations;
    }

    /**
     * @description Gets user activations map for the given user
     * @param userId The user ID
     * @return Map of automation ID to user activation record
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Map<Id, Communication_Automation_User_Activation__c> getUserActivationsMap(String userId) {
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
     * @description Builds list of automations with user activation status
     * @param automations List of automations being evaluated.
     * @param userActivationsMap Map of user-activation records keyed by automation Id.
     * @param isAdmin Indicates whether the current user is a system administrator.
     * @param subscriptionCounts Pre-computed active subscriber counts keyed by automation Id.
     * @return List of automation wrappers with status metadata for the current user.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<RI_CommAutoUserActivationController.AutomationWithUserStatus> buildAutomationStatusList(
        List<Communication_Automation__c> automations,
        Map<Id, Communication_Automation_User_Activation__c> userActivationsMap,
        Boolean isAdmin,
        Map<Id, Integer> subscriptionCounts
    ) {
        List<RI_CommAutoUserActivationController.AutomationWithUserStatus> result = new List<RI_CommAutoUserActivationController.AutomationWithUserStatus>();

        for (Communication_Automation__c automation : automations) {
            RI_CommAutoUserActivationController.AutomationWithUserStatus wrapper = new RI_CommAutoUserActivationController.AutomationWithUserStatus();
            wrapper.automation = automation;
            wrapper.userActivationId = null;
            wrapper.isUserActivated = false;
            wrapper.isAdmin = isAdmin;
            wrapper.subscriptionCount = 0;
            wrapper.showSubscriptionPill = false;

            if (userActivationsMap.containsKey(automation.Id)) {
                Communication_Automation_User_Activation__c userActivation = userActivationsMap.get(automation.Id);
                wrapper.userActivationId = userActivation.Id;
                wrapper.isUserActivated = userActivation.Is_Active__c;
            }

            if (
                isAdmin &&
                automation.Type__c == 'Custom' &&
                automation.Owner != null &&
                automation.Owner.Profile != null &&
                automation.Owner.Profile.Name == 'System Administrator'
            ) {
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
