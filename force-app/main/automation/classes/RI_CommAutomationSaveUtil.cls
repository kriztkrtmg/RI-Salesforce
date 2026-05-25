/**
 * @description Utility class for Communication Automation save operations
 *              Contains helper methods to reduce complexity in RI_CommAutomationSaveHelper
 * @author Renegade
 * @date 2025
 */
@SuppressWarnings('PMD.CyclomaticComplexity')
public with sharing class RI_CommAutomationSaveUtil {
    /**
     * @description Validates input data for saving automation
     * @param automationData The automation configuration data
     */
    public static void validateSaveInput(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        if (
            automationData == null ||
            String.isBlank(automationData.automationName) ||
            String.isBlank(automationData.targetObject) ||
            String.isBlank(automationData.lifecycleStage) ||
            String.isBlank(automationData.scheduleFrequency) ||
            String.isBlank(automationData.executionTime) ||
            !Schema.sObjectType.Communication_Automation__c.isCreateable()
        ) {
            throw new AuraHandledException('Failed to save automation.');
        }
    }

    /**
     * @description Creates the main automation record
     * @param automationData The automation configuration data
     * @return Communication_Automation__c The created automation record
     */
    public static Communication_Automation__c createAutomationRecord(
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        DateTime parsedExecutionTime = parseExecutionTime(automationData);

        // Determine owner
        String finalOwnerId = String.isNotBlank(automationData.ownerId) ? automationData.ownerId : UserInfo.getUserId();

        // Default type to 'Custom' if not specified
        String finalType = String.isNotBlank(automationData.automationType) ? automationData.automationType : 'Custom';
        return new Communication_Automation__c(
            Name = automationData.automationName,
            Target_Object__c = automationData.targetObject,
            Lifecycle_Stage__c = automationData.lifecycleStage,
            Period__c = automationData.period,
            Sub_Menu__c = automationData.subMenu,
            Schedule_Frequency__c = automationData.scheduleFrequency,
            Execution_Time__c = parsedExecutionTime,
            Next_Execution_Time__c = parsedExecutionTime,
            Is_Active__c = automationData.isActive != null ? Boolean.valueOf(automationData.isActive) : false,
            Description__c = automationData.description,
            OwnerId = finalOwnerId,
            Type__c = finalType,
            Target_Agencies__c = automationData.targetAgencies,
            Target_Producers__c = automationData.targetProducers,
            Where_Clause__c = automationData.whereClause,
            Biz_Days_From_Anchor__c = automationData.bizDaysFromAnchor
        );
    }

    /**
     * @description Wipes and recreates the Communication_Automation_User_Activation__c subscriber set
     *              for an automation to match its current Target_Agencies__c / Target_Producers__c
     *              configuration. Idempotent — safe to call on every save (insert and update).
     *
     *              Desired user set =
     *                  ownerId
     *                  ∪ each Id in targetProducersCsv
     *                  ∪ each User__c from active Agency_Member__c rows whose Agency__c ∈ targetAgenciesCsv
     *
     *              Blank targets → owner is the only subscriber. Deduplicates across producers and agency
     *              members. All resulting rows are inserted with Is_Active__c = true,
     *              Filter_Type__c = 'Producer'.
     *
     *              Replaces the previous createSelfActivationRecord helper, which only handled the owner.
     *              See docs/superpowers/specs/2026-05-18-auto-subscribe-from-targets-design.md.
     *
     * @param automationId Automation record Id. Null → no-op.
     * @param ownerId Automation owner User Id. Null → no-op.
     * @param targetAgenciesCsv Comma-joined Branch Ids; blank means no agency targeting.
     * @param targetProducersCsv Comma-joined User Ids; blank means no explicit producer list.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static void syncAutomationSubscribers(
        Id automationId,
        Id ownerId,
        String targetAgenciesCsv,
        String targetProducersCsv
    ) {
        if (automationId == null || ownerId == null) {
            return;
        }
        if (!Schema.sObjectType.Communication_Automation_User_Activation__c.isCreateable()) {
            Logger.warn('syncAutomationSubscribers - CRUD denied; skipping.');
            return;
        }

        try {
            // 1. Compute desired user set
            Set<Id> desired = new Set<Id>{ ownerId };

            if (String.isNotBlank(targetProducersCsv)) {
                for (String raw : targetProducersCsv.split(',')) {
                    String trimmed = raw.trim();
                    if (String.isBlank(trimmed)) {
                        continue;
                    }
                    try {
                        desired.add((Id) trimmed);
                    } catch (Exception ignore) {
                        // Skip malformed Id silently — same defensive posture as other CSV parsers in this module.
                    }
                }
            }

            if (String.isNotBlank(targetAgenciesCsv)) {
                Set<Id> agencyIds = new Set<Id>();
                for (String raw : targetAgenciesCsv.split(',')) {
                    String trimmed = raw.trim();
                    if (String.isBlank(trimmed)) {
                        continue;
                    }
                    try {
                        agencyIds.add((Id) trimmed);
                    } catch (Exception ignore) {
                        // Skip malformed Id silently.
                    }
                }
                if (!agencyIds.isEmpty() && Schema.sObjectType.Agency_Member__c.isAccessible()) {
                    for (Agency_Member__c m : [
                        SELECT User__c
                        FROM Agency_Member__c
                        WHERE Agency__c IN :agencyIds AND Active_Status__c = 'Active' AND User__c != NULL
                    ]) {
                        desired.add(m.User__c);
                    }
                }
            }

            // 2. Wipe existing activations for this automation
            List<Communication_Automation_User_Activation__c> existing = [
                SELECT Id
                FROM Communication_Automation_User_Activation__c
                WHERE Communication_Automation__c = :automationId
            ];
            if (!existing.isEmpty()) {
                delete existing;
            }

            // 3. Recreate from the desired set
            List<Communication_Automation_User_Activation__c> fresh = new List<Communication_Automation_User_Activation__c>();
            for (Id uid : desired) {
                fresh.add(
                    new Communication_Automation_User_Activation__c(
                        Communication_Automation__c = automationId,
                        User__c = uid,
                        Is_Active__c = true,
                        Filter_Type__c = 'Producer'
                    )
                );
            }
            if (!fresh.isEmpty()) {
                insert fresh;
            }
        } catch (Exception e) {
            Logger.error('syncAutomationSubscribers - Error: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Parses the execution time based on schedule frequency
     * @param automationData The automation configuration data
     * @return DateTime The parsed execution time
     */
    public static DateTime parseExecutionTime(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        if (automationData.scheduleFrequency != 'Daily') {
            return DateTime.now();
        }
        return resolveDailyExecutionTime(automationData.executionTime);
    }

    /**
     * @description Resolves the executionTime payload field into a DateTime. Supports two
     *              formats so the new drawer and the legacy modal can coexist:
     *
     *              1. Bare 'HH:mm' (new drawer):
     *                 ALWAYS interpreted as America/New_York (EST/EDT) local time,
     *                 regardless of the running user's SF timezone. This keeps the
     *                 trigger time stable whether the saving user is in PST, EST, IST, etc.
     *                 Returns the corresponding UTC instant.
     *
     *              2. ISO 'yyyy-MM-ddTHH:mm[:ss[.SSS]Z]' (legacy modal):
     *                 Falls through to the existing parseDateTime path, preserving
     *                 backward compatibility (and its existing TZ quirk — see
     *                 ARCHITECTURE.md quirk #2).
     */
    private static DateTime resolveDailyExecutionTime(String input) {
        if (String.isBlank(input)) {
            return DateTime.now();
        }
        // 'T' separator means the legacy datetime-local ISO shape; route there.
        if (input.contains('T')) {
            return RI_CommunicationAutomationUtils.parseDateTime(input);
        }
        String[] parts = input.split(':');
        if (parts.size() < 2) {
            return DateTime.now();
        }
        Integer hour = Integer.valueOf(parts[0]);
        Integer minute = Integer.valueOf(parts[1]);

        // Compute "today" in EST (NOT in user's SF TZ) so admins in any timezone see
        // a consistent schedule. Then build the UTC instant equivalent to <today EST HH:mm>.
        TimeZone est = TimeZone.getTimeZone('America/New_York');
        DateTime nowUtc = DateTime.now();
        Long estOffsetForNow = est.getOffset(nowUtc); // ms east of UTC; negative for EST/EDT
        DateTime nowAsEstClock = DateTime.newInstance(nowUtc.getTime() + estOffsetForNow);
        Integer estYear = nowAsEstClock.yearGmt();
        Integer estMonth = nowAsEstClock.monthGmt();
        Integer estDay = nowAsEstClock.dayGmt();

        // Build the "today HH:mm EST" instant: first compose as if it were UTC, then
        // subtract the EST offset to get the true UTC moment.
        DateTime asIfUtc = DateTime.newInstanceGmt(estYear, estMonth, estDay, hour, minute, 0);
        Long estOffsetForDate = est.getOffset(asIfUtc);
        return DateTime.newInstance(asIfUtc.getTime() - estOffsetForDate);
    }

    /**
     * @description Schedules the automation if it's active
     * @param automation The automation record
     * @param automationData The automation configuration data
     * @return String The job ID if successful, null otherwise
     */
    public static String scheduleAutomationIfActive(
        Communication_Automation__c automation,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        if (automation.Is_Active__c) {
            try {
                Logger.info(
                    'SaveHelper.scheduleAutomationIfActive - ' +
                        automation.Name +
                        ' (ID: ' +
                        automation.Id +
                        ', Active: ' +
                        automation.Is_Active__c +
                        ', Frequency: ' +
                        automationData.scheduleFrequency +
                        ')'
                );
                return RI_CommAutomationSchedulerUtils.scheduleAutomation(automation);
            } catch (Exception e) {
                Logger.error('SaveHelper.scheduleAutomationIfActive - Error: ' + e.getMessage(), e);
                throw new RI_CommAutomationException('Failed to schedule automation: ' + automation.Name);
            }
        }
        return null;
    }

    /**
     * @description Validates input data for updating automation
     * @param automationId The automation ID
     * @param automationData The automation configuration data
     */
    public static void validateUpdateInput(
        String automationId,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        if (
            automationData == null ||
            String.isBlank(automationId) ||
            !Schema.sObjectType.Communication_Automation__c.isUpdateable()
        ) {
            throw new AuraHandledException('Failed to update automation.');
        }
    }

    /**
     * @description Loads the existing automation record
     * @param automationId The automation ID
     * @return Communication_Automation__c The existing automation record
     */
    public static Communication_Automation__c loadExistingAutomation(String automationId) {
        return [
            SELECT
                Id,
                Name,
                Is_Active__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                OwnerId,
                Type__c,
                Target_Agencies__c,
                Target_Producers__c,
                Where_Clause__c,
                Job_Id__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
            LIMIT 1
        ];
    }

    /**
     * @description Validates execution time for daily frequency
     * @param automationData The automation configuration data
     */
    public static void validateExecutionTime(RI_CommAutomationWrapperHelper.AutomationData automationData) {
        if (automationData.scheduleFrequency == 'Daily' && String.isBlank(automationData.executionTime)) {
            throw new AuraHandledException('Execution Time is required for Daily frequency automations.');
        }
    }

    /**
     * @description Updates the automation fields with new data
     * @param existingAutomation The existing automation record
     * @param automationData The automation configuration data
     */
    public static void updateAutomationFields(
        Communication_Automation__c existingAutomation,
        RI_CommAutomationWrapperHelper.AutomationData automationData
    ) {
        existingAutomation.Name = automationData.automationName;
        existingAutomation.Target_Object__c = automationData.targetObject;
        existingAutomation.Lifecycle_Stage__c = automationData.lifecycleStage;
        existingAutomation.Period__c = automationData.period;
        existingAutomation.Sub_Menu__c = automationData.subMenu;
        existingAutomation.Schedule_Frequency__c = automationData.scheduleFrequency;
        existingAutomation.Execution_Time__c = automationData.scheduleFrequency == 'Daily'
            ? resolveDailyExecutionTime(automationData.executionTime)
            : existingAutomation.Execution_Time__c;
        existingAutomation.Next_Execution_Time__c = resolveDailyExecutionTime(automationData.executionTime);
        existingAutomation.Is_Active__c = automationData.isActive != null
            ? Boolean.valueOf(automationData.isActive)
            : false;
        existingAutomation.Description__c = automationData.description;

        // Update owner if provided and user is admin, otherwise keep existing
        // Agency Managers/Owners cannot reassign automations
        if (String.isNotBlank(automationData.ownerId)) {
            Boolean isAdmin = RI_CommAutomationUserPermissions.isSystemAdministrator();
            if (isAdmin) {
                existingAutomation.OwnerId = automationData.ownerId;
            } else {
                // Non-admin users cannot change owner
                Logger.info(
                    'Non-admin user attempted to change automation owner. Keeping existing owner: ' +
                    existingAutomation.OwnerId
                );
            }
        }

        // Update type if provided, otherwise keep existing
        if (String.isNotBlank(automationData.automationType)) {
            existingAutomation.Type__c = automationData.automationType;
        }

        // Update target agencies and producers
        existingAutomation.Target_Agencies__c = automationData.targetAgencies;
        existingAutomation.Target_Producers__c = automationData.targetProducers;
        existingAutomation.Where_Clause__c = automationData.whereClause;
        existingAutomation.Biz_Days_From_Anchor__c = automationData.bizDaysFromAnchor;
    }
}
