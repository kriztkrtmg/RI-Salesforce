/**
 * @description Helper class for onboarding sequence operations to reduce complexity
 * @author Binod Mishra
 * @date 2025-01-27
 */
@SuppressWarnings('PMD.CyclomaticComplexity, PMD.CognitiveComplexity')
public with sharing class RI_OnboardingSequenceHelper {
    /**
     * @description Validates that record ID is not blank
     * @param recordId The record ID to validate
     */
    public static void validateRecordId(String recordId) {
        if (String.isBlank(recordId)) {
            throw new AuraHandledException('Record ID is required');
        }
    }

    /**
     * @description Validates that record exists and Communication_Automation__c is accessible
     * @param record The record to validate
     */
    public static void validateRecord(SObject record) {
        if (record == null || !Schema.sObjectType.Communication_Automation__c.isAccessible()) {
            throw new AuraHandledException('Record not found');
        }
    }

    /**
     * @description Gets active automations for the specified object type.
     * When on a Policy record page, also returns Policy Change automations (run per policy via endorsements).
     * @param objectType The object type of the current record (e.g. VRNA__Policy__c, Account)
     * @return List<Communication_Automation__c> List of active automations
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<Communication_Automation__c> getActiveAutomationsForObjectType(String objectType) {
        if (!Schema.sObjectType.Communication_Automation__c.isAccessible()) {
            return new List<Communication_Automation__c>();
        }

        Set<String> targetTypes = new Set<String>{ objectType };
        if (objectType == 'VRNA__Policy__c') {
            targetTypes.add('VRNA__Change_Request_Endorsement__c');
        }

        return [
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
                Is_Reschedule__c,
                Reschedule_Reason__c,
                Target_Agencies__c,
                Target_Producers__c,
                Type__c,
                OwnerId,
                Owner.Name,
                Owner.Profile.Name,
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
                    SELECT
                        Id,
                        Task_Subject__c,
                        Task_Description__c,
                        Task_Type__c,
                        Task_Priority__c,
                        Assignee_Type__c,
                        Assignee_Queue__c,
                        Due_Date_Value__c,
                        Due_Date_Literal__c,
                        Dynamic_Days__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Is_Active__c = TRUE AND Target_Object__c IN :targetTypes AND Schedule_Frequency__c != 'Immediate'
        ];
    }

    /**
     * @description Filters a list of active automations down to those the record's primary producer
     *              has explicitly subscribed to (via active Communication_Automation_User_Activation__c),
     *              regardless of who is viewing (admin or non-admin). If anything fails, the original
     *              list is returned.
     * @param automations The active automations for an object type
     * @param record The record (e.g., Policy or Account) whose primary producer drives subscription
     * @param objectType The sObject API name for the record (e.g., 'VRNA__Policy__c', 'Account')
     * @return List<Communication_Automation__c> Automations whose primary producer is subscribed
     */
    @SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
    public static List<Communication_Automation__c> filterAutomationsByUserSubscription(
        List<Communication_Automation__c> automations,
        SObject record,
        String objectType
    ) {
        if (automations == null || automations.isEmpty() || record == null || String.isBlank(objectType)) {
            return automations;
        }

        if (!Schema.sObjectType.Communication_Automation_User_Activation__c.isAccessible()) {
            return automations;
        }

        try {
            // Visibility in onboarding is driven by the CURRENT user:
            // - If the current user OWNS an active automation, always show it.
            // - If someone else owns it, only show when the current user has an active subscription.
            // - Inactive automations are already excluded by getActiveAutomationsForObjectType.
            String currentUserId = UserInfo.getUserId();
            Map<Id, Communication_Automation_User_Activation__c> currentUserActivations = RI_CommAutomationUserActivationHelper.getUserActivationsMap(
                currentUserId
            );

            List<Communication_Automation__c> filtered = new List<Communication_Automation__c>();
            for (Communication_Automation__c autoRec : automations) {
                Boolean isOwner = (autoRec.OwnerId == currentUserId);
                Communication_Automation_User_Activation__c activation = currentUserActivations != null
                    ? currentUserActivations.get(autoRec.Id)
                    : null;
                Boolean isSubscribed = (activation != null && activation.Is_Active__c);

                // Rules:
                // 1) If automation owned by current user and automation is active -> show it.
                // 2) If automation owned by other and current user has subscribed -> show it.
                // 3) If owned by whoever but automation is inactive -> never reaches here (filtered earlier).
                // 4) If other is owner and current user unsubscribed -> do not show.
                if (isOwner || (!isOwner && isSubscribed)) {
                    filtered.add(autoRec);
                }
            }

            return filtered;
        } catch (Exception e) {
            // On any error, fall back to the original list
            return automations;
        }
    }

    /**
     * @description Determines the primary producer user Id for a record, matching the
     *              eligibility logic used elsewhere:
     *              - For House policies, use Account Manager
     *              - For non-House policies, use Primary Producer
     *              - For Accounts, use Primary Producer
     * @param record The record (Policy or Account)
     * @param objectType The sObject API name for the record
     * @return Id The primary producer User Id, or null if not available
     */
    private static Id getPrimaryProducerForRecord(SObject record, String objectType) {
        if (record == null || String.isBlank(objectType)) {
            return null;
        }

        if (objectType == 'VRNA__Policy__c') {
            VRNA__Policy__c policy = (VRNA__Policy__c) record;
            if (policy.VRNA__House__c == true) {
                return policy.VRNA__Account_Manager__c;
            }
            return policy.VRNA__Primary_Producer__c;
        } else if (objectType == 'Account') {
            Account acc = (Account) record;
            return acc.VRNA__Primary_Producer__c;
        } else if (objectType == 'VRNA__Change_Request_Endorsement__c') {
            SObject policyRef = record.getSObject('VRNA__Policy__r');
            if (policyRef != null && policyRef.get('VRNA__House__c') == true) {
                return (Id) policyRef.get('VRNA__Account_Manager__c');
            }
            return (Id) (policyRef != null ? policyRef.get('VRNA__Primary_Producer__c') : null);
        }

        return null;
    }

    /**
     * @description Builds the list of automation data for the record
     * @param automations List of automations
     * @param record The record
     * @param objectType The object type
     * @return List<AutomationData> List of automation data
     */
    public static List<RI_OnboardingSequenceController.AutomationData> buildRecordAutomationsList(
        List<Communication_Automation__c> automations,
        SObject record,
        String objectType
    ) {
        List<RI_OnboardingSequenceController.AutomationData> recordAutomations = new List<RI_OnboardingSequenceController.AutomationData>();
        String recordId = (String) record.get('Id');

        // 1. First pass: query check only – collect automations that match criteria and their Daily IDs
        List<Communication_Automation__c> feasibleAutomations = new List<Communication_Automation__c>();
        Set<Id> feasibleDailyAutomationIds = new Set<Id>();
        for (Communication_Automation__c automation : automations) {
            try {
                if (!matchesRecordCriteria(automation, record, objectType)) {
                    continue;
                }
                feasibleAutomations.add(automation);
                if (automation.Schedule_Frequency__c == 'Daily') {
                    feasibleDailyAutomationIds.add(automation.Id);
                }
            } catch (Exception e) {
                Logger.error('Error checking automation criteria: ' + e.getMessage(), e);
            }
        }

        // 2. Single query: which of the feasible Daily automations have already been triggered for this record today?
        Set<Id> alreadyRunToday = getAutomationIdsAlreadyRunForRecordToday(recordId, feasibleDailyAutomationIds);

        // 2b. Single query: which feasible automations have an active Skipped_Automation__c row
        // matching their next-execution date for this record? Pre-computes the per-card
        // "isOnboardingEnabled" flag in one SOQL instead of one per automation (Bug: SOQL-101 in
        // RI_OnboardingAutomationController.getOnboardingStatus loop).
        Set<Id> skippedAutomationIds = getSkippedAutomationIdsForRecord(feasibleAutomations, recordId);

        // 3. Second pass: only show automations that are upcoming and not already executed
        Date today = Date.today();
        for (Communication_Automation__c automation : feasibleAutomations) {
            try {
                if (automation.Schedule_Frequency__c == 'Daily' && alreadyRunToday.contains(automation.Id)) {
                    Logger.info(
                        'Skipping automation ' +
                            automation.Name +
                            ' in onboarding: already ran for this record today (daily frequency).'
                    );
                    continue;
                }
                RI_OnboardingSequenceController.AutomationData data = buildAutomationData(
                    automation,
                    record,
                    objectType,
                    skippedAutomationIds
                );

                // Exclude anchored automations (lifecycle biz-days anchor) when the record's anchor
                // date is null. The scheduler/Next-target query appends `anchorField = <date>`, which
                // a null anchor can never match — so such an automation can never fire for this
                // record. A null calculatedExecutionDate on an anchored automation means exactly that.
                // Hiding it here keeps the tab consistent with Next target records and what sends.
                if (usesBizDaysAnchor(automation) && data.calculatedExecutionDate == null) {
                    Logger.info(
                        'Skipping automation ' +
                            automation.Name +
                            ' in onboarding: biz-days anchor date is null on this record (cannot fire).'
                    );
                    continue;
                }

                // Exclude automations whose calculated execution date is in the past
                if (data.calculatedExecutionDate != null && data.calculatedExecutionDate < today) {
                    Logger.info(
                        'Skipping automation ' +
                            automation.Name +
                            ' in onboarding: execution date ' +
                            data.calculatedExecutionDate +
                            ' is in the past.'
                    );
                    continue;
                }

                recordAutomations.add(data);
            } catch (Exception e) {
                Logger.error('Error building automation data: ' + e.getMessage(), e);
            }
        }

        return recordAutomations;
    }

    /**
     * @description Determines the object type from a Salesforce record ID using getSObjectType()
     * @param recordId The record ID
     * @return The object type (e.g., 'VRNA__Policy__c', 'Account', etc.)
     */
    public static String getObjectTypeFromId(String recordId) {
        try {
            // Use getSObjectType() to determine the object type
            Id recordIdObj = recordId;
            Schema.SObjectType objectType = recordIdObj.getSObjectType();
            String objectTypeName = objectType.getDescribe().getName();

            return objectTypeName;
        } catch (Exception e) {
            throw new AuraHandledException('Invalid record ID format: ' + recordId);
        }
    }

    /**
     * @description Gets a record by ID and object type using dynamic SOQL
     * @param recordId The record ID
     * @param objectType The object type
     * @return The SObject record
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static SObject getRecordById(String recordId, String objectType) {
        try {
            // Build dynamic SOQL query based on object type
            String query = buildRecordQuery(objectType);
            query += ' WHERE Id = :recordId LIMIT 1';

            List<SObject> records = Database.query(query);

            SObject record = records.isEmpty() ? null : records[0];

            return record;
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Builds a dynamic SOQL query based on object type
     * @param objectType The object type
     * @return The SOQL query string
     */
    public static String buildRecordQuery(String objectType) {
        // Use map-based approach to reduce cyclomatic complexity
        // Include fields needed for producer eligibility filtering
        Map<String, String> objectQueries = new Map<String, String>{
            'VRNA__Policy__c' => 'SELECT Id, Name, VRNA__Account__c, VRNA__Account__r.Name, VRNA__Policy_Number__c, Customer_Service_Representative__c, VRNA__House__c, VRNA__Account_Manager__c, VRNA__Primary_Producer__c FROM VRNA__Policy__c',
            'VRNA__Change_Request_Endorsement__c' => 'SELECT Id, Name, VRNA__Policy__c, VRNA__Policy__r.VRNA__Primary_Producer__c, VRNA__Policy__r.VRNA__House__c, VRNA__Policy__r.VRNA__Account_Manager__c FROM VRNA__Change_Request_Endorsement__c',
            'Account' => 'SELECT Id, Name, Type, Industry, VRNA__Primary_Producer__c FROM Account',
            'Contact' => 'SELECT Id, Name, Email, AccountId, Account.Name FROM Contact',
            'Opportunity' => 'SELECT Id, Name, AccountId, Account.Name, StageName, Amount FROM Opportunity',
            'Lead' => 'SELECT Id, Name, Email, Company, Status FROM Lead'
        };

        String query = objectQueries.get(objectType);
        if (String.isNotBlank(query)) {
            return query;
        }

        // Default fallback for any other object type
        return 'SELECT Id, Name FROM ' + objectType;
    }

    /**
     * @description Checks if a record matches the automation criteria
     * @param automation The automation configuration
     * @param record The record to check
     * @param objectType The object type
     * @return Boolean True if the record matches the criteria
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static Boolean matchesRecordCriteria(
        Communication_Automation__c automation,
        SObject record,
        String objectType
    ) {
        try {
            Logger.info(
                'Checking record criteria for automation: ' +
                    automation.Name +
                    ', record: ' +
                    record.Id +
                    ', object type: ' +
                    objectType
            );

            if (automation == null || record == null || String.isBlank(objectType)) {
                Logger.warn('Invalid parameters for record criteria check');
                return false;
            }

            String whereClause = automation.Where_Clause__c;
            if (String.isBlank(whereClause)) {
                Logger.info('No where clause specified, record matches by default (before target filters)');
            }

            Logger.info('Processing where clause: ' + whereClause);

            // For onboarding view: expand future date equality to range so records
            // that will match in the future are shown as upcoming automations.
            // e.g. "Expiration_Date = TODAY_PLUS_30" becomes ">=" so a policy expiring
            // May 23 shows up today (March 23) with execution date April 23.
            // Also handles past-anchor dates (e.g. Created_Date = TODAY_PLUS_3) where the
            // intent is to fire N days AFTER the anchor event (execution = anchor + N).
            RI_CommunicationAutomationDateUtils.DateExpressionInfo dateInfo = RI_CommunicationAutomationDateUtils.extractDateExpression(
                whereClause
            );
            // Show automation if anchorDate +/- N is today or a future date:
            // anchorDate + offset >= today → anchorDate >= today - offset
            if (dateInfo != null) {
                Integer reverseOffset = -dateInfo.offset;
                String expandedExpr;
                if (reverseOffset >= 0) {
                    expandedExpr = dateInfo.fieldName + ' >= TODAY_PLUS_' + reverseOffset;
                } else {
                    expandedExpr = dateInfo.fieldName + ' >= TODAY_MINUS_' + Math.abs(reverseOffset);
                }
                whereClause = whereClause.replace(dateInfo.fullMatch, expandedExpr);
            }

            // Process dynamic date expressions
            String processedWhereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
            Logger.info('Processed where clause: ' + processedWhereClause);

            // Apply agency/producer targeting (owner / target agencies / target producers)
            String targetedWhereClause = RI_CommAutomationEligibilityHelper.applyAgencyProducerFilters(
                processedWhereClause,
                automation
            );
            Logger.info('Targeted where clause: ' + targetedWhereClause);

            // Append communication flags for the automation's target object.
            // Task-only automations skip the insured-comm + CCV gates so internal
            // tasks aren't blocked by customer opt-in.
            String targetObject = automation.Target_Object__c;
            Boolean hasEmailOrSmsForFlags = RI_CommAutomationSchedulerHelper.automationHasEmailOrSmsChild(automation);
            String finalWhereClause = RI_CommAutomationSchedulerHelper.appendCommunicationFlags(
                targetedWhereClause,
                targetObject,
                hasEmailOrSmsForFlags
            );
            Logger.info('Final where clause: ' + finalWhereClause);

            List<SObject> matchingRecords = new List<SObject>();

            // Policy Change automation on Policy page: check if this policy has any matching endorsement
            if (targetObject == 'VRNA__Change_Request_Endorsement__c' && objectType == 'VRNA__Policy__c') {
                String endQuery =
                    'SELECT Id FROM VRNA__Change_Request_Endorsement__c WHERE VRNA__Policy__c = \'' +
                    String.escapeSingleQuotes(record.Id) +
                    '\' AND (' +
                    finalWhereClause +
                    ') LIMIT 1';
                Logger.info('Executing policy-change criteria query (endorsements for policy): ' + endQuery);
                matchingRecords = Database.query(endQuery);
            } else {
                // Build and execute the query to check if the record matches
                String query = buildRecordQuery(objectType);
                query +=
                    ' WHERE Id = \'' +
                    String.escapeSingleQuotes(record.Id) +
                    '\' AND (' +
                    finalWhereClause +
                    ') LIMIT 1';
                Logger.info('Executing criteria query: ' + query);
                matchingRecords = Database.query(query);
            }

            Boolean matches = !matchingRecords.isEmpty();
            Logger.info(
                'Record ' +
                    record.Id +
                    ' matches criteria: ' +
                    matches +
                    ' (found ' +
                    matchingRecords.size() +
                    ' matching records)'
            );

            // Do NOT apply producer eligibility here so onboarding visibility matches the
            // "Records Matching Condition" list (which also omits producer eligibility).
            // The scheduler still applies producer eligibility when sending.

            return matches;
        } catch (Exception e) {
            Logger.error('Error checking record criteria: ' + e.getMessage(), e);
            return false;
        }
    }

    /**
     * @description Returns automation IDs (from the given set) that have already run for this record today.
     *              Single query by Communication_Automation__c IN :automationIds (same pattern as lifecycle history).
     *              Only pass feasible automation IDs (those that already passed the criteria check).
     * @param recordId The target record ID (Policy, Account, PCH, etc.)
     * @param automationIds Feasible Daily automation IDs to check (e.g. those that matched criteria)
     * @return Set<Id> Automation IDs that have at least one successful Email Sent, SMS Sent, or Task Created log for this record today
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Set<Id> getAutomationIdsAlreadyRunForRecordToday(String recordId, Set<Id> automationIds) {
        Set<Id> result = new Set<Id>();
        if (String.isBlank(recordId) || automationIds == null || automationIds.isEmpty()) {
            return result;
        }
        if (!Schema.sObjectType.RI_Log__c.isAccessible()) {
            return result;
        }
        try {
            Id recordIdAsId = (Id) recordId;
            List<RI_Log__c> logs = [
                SELECT Communication_Automation__c
                FROM RI_Log__c
                WHERE
                    Communication_Automation__c IN :automationIds
                    AND CreatedDate = TODAY
                    AND Status__c = 'Success'
                    AND Action__c IN ('Email Sent', 'SMS Sent', 'Task Created')
                    AND (Policy__c = :recordIdAsId
                    OR Account__c = :recordIdAsId
                    OR Record_ID__c = :recordId)
            ];
            for (RI_Log__c log : logs) {
                result.add(log.Communication_Automation__c);
            }
        } catch (Exception e) {
            Logger.warn('Could not query RI_Log__c for already-run automations: ' + e.getMessage());
        }
        return result;
    }

    /**
     * @description Bulk equivalent of RI_OnboardingAutomationController.getOnboardingStatus.
     *              For every feasible automation, returns the set whose Skipped_Automation__c
     *              row matches the automation's next-execution date for this record. Used by
     *              buildAutomationData to flip isOnboardingEnabled without an N+1 SOQL.
     *
     *              Next-execution date is derived in-memory from the already-loaded
     *              Communication_Automation__c fields (Next_Execution_Time__c → Execution_Time__c
     *              → TODAY fallback), mirroring RI_SkippedAutomationHandler.getNextExecutionDate.
     * @param feasibleAutomations Automations that passed the criteria check
     * @param recordId Target record Id
     * @return Set<Id> Automation Ids that should render as toggle-off (skipped) on the UI
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Set<Id> getSkippedAutomationIdsForRecord(
        List<Communication_Automation__c> feasibleAutomations,
        String recordId
    ) {
        Set<Id> skipped = new Set<Id>();
        if (feasibleAutomations == null || feasibleAutomations.isEmpty() || String.isBlank(recordId)) {
            return skipped;
        }
        if (!Schema.sObjectType.Skipped_Automation__c.isAccessible()) {
            return skipped;
        }

        Map<Id, Date> nextExecByAutomation = new Map<Id, Date>();
        for (Communication_Automation__c automation : feasibleAutomations) {
            Date nextExec = Date.today();
            if (automation.Next_Execution_Time__c != null) {
                nextExec = automation.Next_Execution_Time__c.date();
            } else if (automation.Execution_Time__c != null) {
                nextExec = automation.Execution_Time__c.date();
            }
            nextExecByAutomation.put(automation.Id, nextExec);
        }

        Set<Id> automationIds = nextExecByAutomation.keySet();
        try {
            for (Skipped_Automation__c row : [
                SELECT Communication_Automation__c, Next_Execution_Date__c
                FROM Skipped_Automation__c
                WHERE
                    Communication_Automation__c IN :automationIds
                    AND Target_Record_ID__c = :recordId
                    AND Active__c = TRUE
            ]) {
                Date expected = nextExecByAutomation.get(row.Communication_Automation__c);
                if (expected != null && expected == row.Next_Execution_Date__c) {
                    skipped.add(row.Communication_Automation__c);
                }
            }
        } catch (Exception e) {
            Logger.warn('Could not bulk-query Skipped_Automation__c: ' + e.getMessage());
        }
        return skipped;
    }

    /**
     * @description Builds automation data for a record
     * @param automation The automation configuration
     * @param record The record
     * @param objectType The object type
     * @return AutomationData The automation data
     */
    public static RI_OnboardingSequenceController.AutomationData buildAutomationData(
        Communication_Automation__c automation,
        SObject record,
        String objectType
    ) {
        // Legacy entry point. The bulk-aware overload below avoids the per-call
        // RI_OnboardingAutomationController.getOnboardingStatus SOQL. Kept for callers
        // that don't have a precomputed skipped-set yet.
        return buildAutomationData(automation, record, objectType, null);
    }

    /**
     * @description Bulk-aware overload. When `skippedAutomationIds` is non-null, the
     * per-automation onboarding-status SOQL in RI_OnboardingAutomationController is
     * short-circuited; callers are responsible for pre-fetching the set in a single
     * query (see getSkippedAutomationIdsForRecord).
     */
    public static RI_OnboardingSequenceController.AutomationData buildAutomationData(
        Communication_Automation__c automation,
        SObject record,
        String objectType,
        Set<Id> skippedAutomationIds
    ) {
        RI_OnboardingSequenceController.AutomationData data = new RI_OnboardingSequenceController.AutomationData();

        data.id = automation.Id;
        data.name = automation.Name;
        data.description = automation.Description__c;
        data.lifecycleStage = automation.Lifecycle_Stage__c;
        data.scheduleFrequency = automation.Schedule_Frequency__c;
        data.executionTime = automation.Execution_Time__c;
        data.nextExecutionTime = automation.Next_Execution_Time__c;
        data.isActive = automation.Is_Active__c;
        data.isCompleted = automation.Last_Execution_Time__c != null;
        data.appliesTo = getObjectTypeLabel(automation.Target_Object__c);
        data.formattedExecutionDate = RI_OnboardingSequenceUtils.formatExecutionDate(automation.Execution_Time__c);
        data.statusClass = RI_OnboardingSequenceUtils.getStatusClass(automation);
        data.isOnboardingEnabled = skippedAutomationIds != null
            ? !skippedAutomationIds.contains(automation.Id)
            : RI_OnboardingAutomationController.getOnboardingStatus(automation.Id, record.Id);
        data.isReschedule = automation.Is_Reschedule__c;
        data.rescheduleReason = automation.Reschedule_Reason__c;

        // Automation type (default to Custom if blank)
        data.automationType = String.isNotBlank(automation.Type__c) ? automation.Type__c : 'Custom';

        // Calculate execution date from the record's date field and the where clause offset
        data.calculatedExecutionDate = calculateRecordExecutionDate(automation, record);

        // Owner info
        data.ownerId = automation.OwnerId;
        data.ownerName = automation.Owner != null ? automation.Owner.Name : null;

        // User-context flags
        data.isAdmin = RI_CommAutomationUserPermissions.isSystemAdministrator();
        data.isOwner = automation.OwnerId == UserInfo.getUserId();

        // Set email configuration if available
        if (!automation.Email_Automations__r.isEmpty()) {
            Email_Automation__c emailAuto = automation.Email_Automations__r[0];
            data.emailTemplateId = emailAuto.Email_Template__c;
            data.emailTemplateName = RI_OnboardingSequenceUtils.getEmailTemplateName(emailAuto.Email_Template__c);
            data.senderType = emailAuto.Sender_Type__c;
            data.recipientType = emailAuto.Recipient_Type__c;
            data.hasEmail = true;
        } else {
            data.hasEmail = false;
        }

        // Set SMS configuration if available
        if (!automation.SMS_Automations__r.isEmpty()) {
            SMS_Automation__c smsAuto = automation.SMS_Automations__r[0];
            data.smsTemplateId = smsAuto.SMS_Template__c;
            data.smsTemplateName = RI_OnboardingSequenceUtils.getSMSTemplateName(smsAuto.SMS_Template__c);
            data.smsTemplateBody = RI_CommAutomationSMSTemplateHelper.getSMSTemplatePreview(
                smsAuto.SMS_Template__c,
                record.Id
            );
            data.smsRecipientType = smsAuto.Recipient_Type__c;
            data.smsCustomMessage = smsAuto.Custom_Message__c;
            data.hasSMS = true;
        } else {
            data.hasSMS = false;
        }

        // Set Task configuration if available
        if (!automation.Task_Automations__r.isEmpty()) {
            Task_Automation__c taskAuto = automation.Task_Automations__r[0];
            data.taskSubject = taskAuto.Task_Subject__c;
            data.taskDescription = taskAuto.Task_Description__c;
            data.taskType = taskAuto.Task_Type__c;
            data.taskPriority = taskAuto.Task_Priority__c;
            data.taskAssigneeType = taskAuto.Assignee_Type__c;
            data.taskAssigneeQueue = taskAuto.Assignee_Queue__c;
            data.taskDueDateValue = taskAuto.Due_Date_Value__c;
            data.taskDueDateLiteral = taskAuto.Due_Date_Literal__c;
            data.taskDynamicDays = taskAuto.Dynamic_Days__c != null ? Integer.valueOf(taskAuto.Dynamic_Days__c) : null;
            data.hasTask = true;
        } else {
            data.hasTask = false;
        }

        return data;
    }

    /**
     * @description Calculates the execution date for a specific record. Resolution order:
     *              1. Biz-days anchor (Biz_Days_From_Anchor__c + Lifecycle_Stage_Mapping__c).
     *                 Mirrors what RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition
     *                 does at runtime, so the Automations tab and the scheduler agree on the
     *                 fire date for any automation that uses the lifecycle-stage anchor mechanism.
     *              2. Date literal in Where_Clause__c (TODAY_PLUS_N etc.) — legacy path.
     * @param automation The automation configuration
     * @param record The target record
     * @return Date The calculated execution date, or null if neither path resolves
     */
    @SuppressWarnings('PMD.ApexSOQLInjection,PMD.ApexCRUDViolation')
    private static Date calculateRecordExecutionDate(Communication_Automation__c automation, SObject record) {
        try {
            Date bizDaysFireDate = resolveBizDaysAnchorFireDate(automation, record);
            if (bizDaysFireDate != null) {
                return bizDaysFireDate;
            }

            RI_CommunicationAutomationDateUtils.DateExpressionInfo dateInfo = RI_CommunicationAutomationDateUtils.extractDateExpression(
                automation.Where_Clause__c
            );
            if (dateInfo == null) {
                return null;
            }

            Date anchorDate = readAnchorDateFromRecord(automation.Target_Object__c, record, dateInfo.fieldName);
            if (anchorDate != null) {
                // PLUS adds, MINUS subtracts — offset sign already reflects direction
                // e.g. TODAY_PLUS_3 (offset=3): anchor + 3
                // e.g. TODAY_MINUS_30 (offset=-30): anchor - 30
                return anchorDate.addDays(dateInfo.offset);
            }
        } catch (Exception e) {
            Logger.warn('Could not calculate execution date: ' + e.getMessage());
        }
        return null;
    }

    /**
     * @description True when the automation drives its fire date off the lifecycle biz-days anchor
     *              mechanism — Biz_Days_From_Anchor__c is set AND an active Lifecycle_Stage_Mapping__c
     *              with an Anchor_Date_Field__c exists. Mirrors the guard in
     *              RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition so the tab's
     *              "can this fire for the record?" decision matches what the scheduler / Next target
     *              records query actually applies. When this is true but the record's anchor date is
     *              null, the appended `anchorField = <date>` equality can never match, so the
     *              automation must be hidden from the record's Automations tab.
     * @param automation The automation (must have Biz_Days_From_Anchor__c, Lifecycle_Stage__c,
     *                    Period__c, Sub_Menu__c, Target_Object__c populated).
     * @return Boolean True if the automation uses the biz-days anchor mechanism.
     */
    @TestVisible
    private static Boolean usesBizDaysAnchor(Communication_Automation__c automation) {
        if (automation == null) {
            return false;
        }
        // getPopulatedFieldsAsMap is defensive: matches applyBizDaysAnchorCondition's null-guard and
        // avoids an SObjectException if Biz_Days_From_Anchor__c wasn't selected.
        Object bizDaysObj = automation.getPopulatedFieldsAsMap().get('Biz_Days_From_Anchor__c');
        if (bizDaysObj == null) {
            return false;
        }
        Lifecycle_Stage_Mapping__c mapping = RI_CommAutomationSchedulerHelper.findMappingForAutomation(automation);
        return mapping != null && String.isNotBlank(mapping.Anchor_Date_Field__c);
    }

    /**
     * @description Resolves the per-record fire date using the lifecycle-stage anchor mechanism.
     *              Direction=FROM   → fireDate = anchor + offset biz days (forward from anchor)
     *              Direction=BEFORE → fireDate = anchor − offset biz days (back from anchor)
     *              Returns null when Biz_Days_From_Anchor__c is null, no active mapping matches,
     *              or the anchor field on the record is null.
     */
    @TestVisible
    private static Date resolveBizDaysAnchorFireDate(Communication_Automation__c automation, SObject record) {
        if (automation == null || record == null || automation.Biz_Days_From_Anchor__c == null) {
            return null;
        }
        Lifecycle_Stage_Mapping__c mapping = RI_CommAutomationSchedulerHelper.findMappingForAutomation(automation);
        if (mapping == null || String.isBlank(mapping.Anchor_Date_Field__c)) {
            return null;
        }
        Date anchorDate = readAnchorDateFromRecord(automation.Target_Object__c, record, mapping.Anchor_Date_Field__c);
        if (anchorDate == null) {
            return null;
        }
        Integer offset = automation.Biz_Days_From_Anchor__c.intValue();
        Integer signedOffset = ('BEFORE' == mapping.Direction__c) ? -offset : offset;
        return RI_CommunicationAutomationDateUtils.addBusinessDays(anchorDate, signedOffset);
    }

    /**
     * @description Reads a Date or DateTime field off the target record by API name. Handles the
     *              Policy-Change-viewed-from-Policy case by querying the latest endorsement.
     */
    @SuppressWarnings('PMD.ApexSOQLInjection,PMD.ApexCRUDViolation')
    private static Date readAnchorDateFromRecord(String targetObject, SObject record, String fieldName) {
        String recordId = String.escapeSingleQuotes((String) record.get('Id'));
        String recordObjectType = record.getSObjectType().getDescribe().getName();
        String dateQuery;
        if (targetObject == 'VRNA__Change_Request_Endorsement__c' && recordObjectType == 'VRNA__Policy__c') {
            dateQuery =
                'SELECT ' +
                fieldName +
                ' FROM VRNA__Change_Request_Endorsement__c WHERE VRNA__Policy__c = \'' +
                recordId +
                '\' ORDER BY CreatedDate DESC LIMIT 1';
        } else {
            dateQuery = 'SELECT ' + fieldName + ' FROM ' + targetObject + ' WHERE Id = \'' + recordId + '\' LIMIT 1';
        }
        List<SObject> dateRecords = Database.query(dateQuery);
        if (dateRecords.isEmpty()) {
            return null;
        }
        Object dateValue = dateRecords[0].get(fieldName);
        if (dateValue instanceof Date) {
            return (Date) dateValue;
        }
        if (dateValue instanceof DateTime) {
            return ((DateTime) dateValue).date();
        }
        return null;
    }

    /**
     * @description Converts object API name to user-friendly label
     * @param objectApiName The object API name (e.g., VRNA__Policy__c, Account)
     * @return String The user-friendly label (e.g., Policy, Account)
     */
    private static String getObjectTypeLabel(String objectApiName) {
        if (objectApiName == 'VRNA__Policy__c') {
            return 'Policy';
        } else if (objectApiName == 'Account') {
            return 'Account';
        } else if (objectApiName == 'VRNA__Change_Request_Endorsement__c') {
            return 'Policy Change';
        }
        // Fallback: return the API name if not recognized
        return objectApiName;
    }
}
