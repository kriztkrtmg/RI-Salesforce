/**
 * @description Helper class for filtering automation records based on user activations
 *              Adds additional filtering for producer/account manager/agency/branch
 * @author Renegade Product Team
 * @date 2025
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ApexSOQLInjection, PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public with sharing class RI_CommAutomationUserFilterHelper {
    private static Boolean bypassThisTransaction = false;

    /**
     * @description Enables or disables user activation filtering for the current transaction.
     * @param value True to bypass user activation checks; false to enforce them.
     */
    public static void setBypassForCurrentContext(Boolean value) {
        bypassThisTransaction = value;
    }

    /**
     * @description Filters records based on user activations (overload for SObject list)
     *              Used by scheduler processor
     * @param records The SObject records to filter
     * @param automation The automation being executed
     * @return List of filtered SObject records
     */
    public static List<SObject> filterRecordsByUserActivations(
        List<SObject> records,
        Communication_Automation__c automation
    ) {
        if (records == null || records.isEmpty() || automation == null || bypassThisTransaction) {
            return records;
        }

        // If automation is System Automation type and created by admin, skip user activation filter
        // System Automation admin automations run for all producers without user activation check
        Boolean isAdminCreatedStandard =
            automation.Type__c == 'System Automation' &&
            automation.Owner.Profile.Name == 'System Administrator';

        if (isAdminCreatedStandard) {
            Logger.info('Skipping user activation filter for System Automation admin automation: ' + automation.Name);
            return records;
        }

        // Extract record IDs
        List<Id> recordIds = new List<Id>();
        for (SObject record : records) {
            recordIds.add(record.Id);
        }

        // Filter by user activations
        List<Id> filteredIds = filterRecordsByUserActivations(automation.Id, recordIds, automation.Target_Object__c);

        // Convert back to SObject list
        Set<Id> filteredIdSet = new Set<Id>(filteredIds);
        List<SObject> filteredRecords = new List<SObject>();
        for (SObject record : records) {
            if (filteredIdSet.contains(record.Id)) {
                filteredRecords.add(record);
            }
        }

        return filteredRecords;
    }

    /**
     * @description Filters records based on user activations for the automation
     *              Only includes records where the user has activated the automation
     * @param automationId The automation being executed
     * @param recordIds The records that match the automation's where clause
     * @param targetObject The target object (Policy, Account, etc.)
     * @return List of record IDs that should receive the automation
     */
    public static List<Id> filterRecordsByUserActivations(
        String automationId,
        List<Id> recordIds,
        String targetObject
    ) {
        if (bypassThisTransaction) {
            return recordIds;
        }
        try {
            // Get all active user activations with User relationship (single query, no loops)
            List<Communication_Automation_User_Activation__c> userActivations = [
                SELECT Id, User__c, Is_Active__c, Filter_Type__c, User__r.VRNA__Agency__c, User__r.VRNA__Branch__c
                FROM Communication_Automation_User_Activation__c
                WHERE Communication_Automation__c = :automationId AND Is_Active__c = TRUE
            ];

            if (userActivations.isEmpty()) {
                // No users have activated this automation
                Logger.info('No user activations found for automation: ' + automationId);
                return new List<Id>();
            }

            // Build maps with user data (no additional queries needed)
            Set<Id> activatedUserIds = new Set<Id>();
            Map<Id, Communication_Automation_User_Activation__c> userActivationMap = new Map<Id, Communication_Automation_User_Activation__c>();

            for (Communication_Automation_User_Activation__c activation : userActivations) {
                if (activation.User__c != null) {
                    activatedUserIds.add(activation.User__c);
                    userActivationMap.put(activation.User__c, activation);
                }
            }

            // Filter records based on target object
            if (targetObject == 'VRNA__Policy__c') {
                return filterPolicyRecords(recordIds, activatedUserIds, userActivationMap);
            } else if (targetObject == 'VRNA__Change_Request_Endorsement__c') {
                // Policy Change: recordIds are policy IDs after resolution
                return filterPolicyRecords(recordIds, activatedUserIds, userActivationMap);
            } else if (targetObject == 'Account') {
                return filterAccountRecords(recordIds, activatedUserIds, userActivationMap);
            } else {
                Logger.warn('Unknown target object: ' + targetObject);
                return recordIds; // Return all if unknown object
            }
        } catch (Exception e) {
            Logger.error('Error filtering records by user activations: ' + e.getMessage(), e);
            Logger.saveLog();
            return recordIds; // Return all records if error occurs
        }
    }

    /**
     * @description Filters policy records based on producer/agency/branch matching
     * @param recordIds Policy IDs to filter
     * @param activatedUserIds Users who have activated the automation
     * @param userActivationMap Map of user activations with filter details
     * @return Filtered policy IDs
     */
    private static List<Id> filterPolicyRecords(
        List<Id> recordIds,
        Set<Id> activatedUserIds,
        Map<Id, Communication_Automation_User_Activation__c> userActivationMap
    ) {
        List<Id> filteredRecordIds = new List<Id>();

        // Query policies with producer/agency/branch information.
        // House and Account Manager are needed because House policies are owned by the
        // Account Manager, not the Primary Producer.
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                VRNA__House__c,
                VRNA__Account_Manager__c,
                VRNA__Primary_Producer__c,
                VRNA__Agency__c,
                VRNA__Branch__c
            FROM VRNA__Policy__c
            WHERE Id IN :recordIds
        ];

        for (VRNA__Policy__c policy : policies) {
            // Resolve the responsible user the same way producer-eligibility does:
            // House -> Account Manager, otherwise -> Primary Producer.
            Id responsibleProducerId = getResponsibleProducerId(policy);

            // Check if the policy's responsible user has activated the automation
            if (activatedUserIds.contains(responsibleProducerId)) {
                Communication_Automation_User_Activation__c activation = userActivationMap.get(responsibleProducerId);

                // Additional filtering based on Filter_Type__c
                // Use policy's direct agency/branch fields instead of relationship fields
                if (shouldIncludeRecord(activation, policy.VRNA__Agency__c, policy.VRNA__Branch__c)) {
                    filteredRecordIds.add(policy.Id);
                }
            }
        }

        Logger.info(
            'Filtered ' +
                policies.size() +
                ' policies down to ' +
                filteredRecordIds.size() +
                ' based on user activations'
        );
        return filteredRecordIds;
    }

    /**
     * @description Filters account records based on producer/agency/branch matching
     * @param recordIds Account IDs to filter
     * @param activatedUserIds Users who have activated the automation
     * @param userActivationMap Map of user activations with filter details
     * @return Filtered account IDs
     */
    private static List<Id> filterAccountRecords(
        List<Id> recordIds,
        Set<Id> activatedUserIds,
        Map<Id, Communication_Automation_User_Activation__c> userActivationMap
    ) {
        List<Id> filteredRecordIds = new List<Id>();

        // Query accounts with producer/agency/branch information
        List<Account> accounts = [
            SELECT Id, VRNA__Primary_Producer__c, Agency__c, Branch__c
            FROM Account
            WHERE Id IN :recordIds
        ];

        for (Account account : accounts) {
            // Check if account's primary producer has activated the automation
            if (activatedUserIds.contains(account.VRNA__Primary_Producer__c)) {
                Communication_Automation_User_Activation__c activation = userActivationMap.get(
                    account.VRNA__Primary_Producer__c
                );

                // Additional filtering based on Filter_Type__c
                if (shouldIncludeRecord(activation, account.Agency__c, account.Branch__c)) {
                    filteredRecordIds.add(account.Id);
                }
            }
        }

        Logger.info(
            'Filtered ' +
                accounts.size() +
                ' accounts down to ' +
                filteredRecordIds.size() +
                ' based on user activations'
        );
        return filteredRecordIds;
    }

    /**
     * @description Resolves the user responsible for a policy for activation matching.
     *              House policies are owned by the Account Manager; all others by the
     *              Primary Producer. Mirrors RI_CommAutomationEligibilityHelper.getProducerIdForPolicy
     *              and RI_DetermineSenderReceiver.getEmployeeVsUserId.
     * @param policy The policy record (must have House, Account Manager, Primary Producer queried)
     * @return Id The responsible producer/account-manager user Id
     */
    private static Id getResponsibleProducerId(VRNA__Policy__c policy) {
        return policy.VRNA__House__c == true ? policy.VRNA__Account_Manager__c : policy.VRNA__Primary_Producer__c;
    }

    /**
     * @description Determines if a record should be included based on activation filters
     * @param activation The user activation record (with User relationship populated)
     * @param recordAgency The record's agency
     * @param recordBranch The record's branch
     * @return True if record should be included
     */
    private static Boolean shouldIncludeRecord(
        Communication_Automation_User_Activation__c activation,
        String recordAgency,
        String recordBranch
    ) {
        // If no specific filters set, include the record
        if (String.isBlank(activation.Filter_Type__c)) {
            return true;
        }

        // Filter based on Filter_Type__c (using User relationship data)
        if (activation.Filter_Type__c == 'Agency') {
            return activation.User__r.VRNA__Agency__c == recordAgency;
        } else if (activation.Filter_Type__c == 'Branch') {
            return activation.User__r.VRNA__Branch__c == recordBranch;
        } else if (activation.Filter_Type__c == 'Producer' || activation.Filter_Type__c == 'Account Manager') {
            // Producer/Account Manager filter already handled by user matching
            return true;
        }

        return true; // Default to include if no matching filter
    }

    /**
     * @description Counts active user subscriptions for the given set of automation Ids.
     * @param automationIds Automation Ids whose active subscriber totals are required.
     * @return Map keyed by automation Id with active subscriber counts.
     */
    public static Map<Id, Integer> countActiveUserSubscriptions(Set<Id> automationIds) {
        Map<Id, Integer> counts = new Map<Id, Integer>();

        if (automationIds == null || automationIds.isEmpty()) {
            return counts;
        }

        try {
            for (AggregateResult aggregate : [
                SELECT Communication_Automation__c automationId, COUNT(Id) total
                FROM Communication_Automation_User_Activation__c
                WHERE Communication_Automation__c IN :automationIds AND Is_Active__c = TRUE
                GROUP BY Communication_Automation__c
            ]) {
                Id automationId = (Id) aggregate.get('automationId');
                Integer total = ((Decimal) aggregate.get('total')).intValue();
                counts.put(automationId, total);
            }
        } catch (Exception e) {
            Logger.error('Error counting user activations: ' + e.getMessage(), e);
        }

        return counts;
    }

    /**
     * @description Convenience overload returning the active subscription count for a single automation.
     * @param automationId The automation Id to evaluate.
     * @return Active subscriber count (0 if none found).
     */
    public static Integer countActiveUserSubscriptions(Id automationId) {
        if (automationId == null) {
            return 0;
        }

        Map<Id, Integer> counts = countActiveUserSubscriptions(new Set<Id>{ automationId });
        return counts.containsKey(automationId) ? counts.get(automationId) : 0;
    }

    /**
     * @description Retrieves the active user activation records for the specified automation.
     * @param automationId The automation Id whose subscribers will be returned.
     * @return List of active Communication_Automation_User_Activation__c records.
     */
    public static List<Communication_Automation_User_Activation__c> getActiveUserSubscriptions(Id automationId) {
        if (automationId == null) {
            return new List<Communication_Automation_User_Activation__c>();
        }

        try {
            return [
                SELECT Id, User__c, User__r.Name, User__r.Email, User__r.Profile.Name, Filter_Type__c, CreatedDate
                FROM Communication_Automation_User_Activation__c
                WHERE Communication_Automation__c = :automationId AND Is_Active__c = TRUE
                ORDER BY User__r.Name
            ];
        } catch (Exception e) {
            Logger.error('Error retrieving user activations: ' + e.getMessage(), e);
            return new List<Communication_Automation_User_Activation__c>();
        }
    }
}
