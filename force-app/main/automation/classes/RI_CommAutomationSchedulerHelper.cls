/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for automation loading, query building, and data collection
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationSchedulerHelper {
    /**
     * @description Loads the automation with all related records
     * @param automationId The ID of the automation to load
     * @return Communication_Automation__c The loaded automation or null if not found
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Communication_Automation__c loadAutomation(Id automationId) {
        return RI_CommAutomationLoader.loadAutomation(automationId);
    }

    /**
     * @description Builds the target query based on automation configuration
     * @param automation The automation configuration
     * @return String The SOQL query for target records
     */
    public static String buildTargetQuery(Communication_Automation__c automation) {
        Logger.info('Building target query for automation: ' + (automation != null ? automation.Name : 'null'));

        if (automation == null || String.isBlank(automation.Target_Object__c)) {
            Logger.warn('Automation is null or Target_Object__c is blank');
            return 'SELECT Id FROM Account WHERE Id = null';
        }

        String targetObject = automation.Target_Object__c;
        String whereClause = automation.Where_Clause__c;

        Logger.info('Target Object: ' + targetObject);
        Logger.info('Original Where Clause: ' + whereClause);

        // Append biz-days anchor condition (resolved against Lifecycle_Stage_Mapping__c).
        // Adds a TODAY_BIZ_DAYS_PLUS/MINUS_N literal that processDynamicDates resolves below.
        whereClause = applyBizDaysAnchorCondition(whereClause, automation);

        // Process dynamic date expressions at runtime
        if (String.isNotBlank(whereClause)) {
            whereClause = RI_CommunicationAutomationUtils.processDynamicDates(whereClause);
            Logger.info('Processed Where Clause: ' + whereClause);
        }

        // Apply agency/producer filters
        whereClause = RI_CommAutomationEligibilityHelper.applyAgencyProducerFilters(whereClause, automation);
        Logger.info('Where Clause with Target Filters: ' + whereClause);

        // Build the base query with dynamic fields
        String fieldList = RI_CommAutomationDataBuilder.buildDynamicFieldList(targetObject);

        // Note: Critical Policy fields are now included in SAFE_SYSTEM_FIELDS in RI_CommAutomationFieldBuilder

        // Include the biz-days anchor field in SELECT so LoggingHelper can populate
        // RI_Log__c.Anchor_Date_Value__c per record (see Tasks 11/12 of catch-up window plan).
        // Gate on Biz_Days_From_Anchor__c FIRST (matches applyBizDaysAnchorCondition's null-guard)
        // so legacy callers that load the automation without lifecycle/mapping fields don't trip
        // findMappingForAutomation's field reads.
        Object bizDaysObjForSelect = automation.getPopulatedFieldsAsMap().get('Biz_Days_From_Anchor__c');
        if (bizDaysObjForSelect != null) {
            Lifecycle_Stage_Mapping__c anchorMapping = findMappingForAutomation(automation);
            if (anchorMapping != null && String.isNotBlank(anchorMapping.Anchor_Date_Field__c)) {
                String anchorField = anchorMapping.Anchor_Date_Field__c;
                // Append to the comma-separated field list only when not already present (case-insensitive)
                // so we don't introduce duplicate field references when the anchor happens to also live
                // in SAFE_SYSTEM_FIELDS / POLICY_FIELDS.
                String upperFieldList = ',' + fieldList.toUpperCase().replaceAll('\\s+', '') + ',';
                String needle = ',' + anchorField.toUpperCase() + ',';
                if (!upperFieldList.contains(needle)) {
                    fieldList += ', ' + anchorField;
                }
            }
        }

        String baseQuery = 'SELECT ' + fieldList;

        // Append communication flags to WHERE clause for relevant objects.
        // Task-only automations skip the insured-comm + CCV gates
        Boolean hasEmailOrSms = automationHasEmailOrSmsChild(automation);
        String finalWhereClause = appendCommunicationFlags(whereClause, targetObject, hasEmailOrSms);

        baseQuery += ' FROM ' + targetObject + ' WHERE ' + finalWhereClause;

        return baseQuery;
    }

    /**
     * @description Collects all IDs and data needed for the entire scope in bulk
     * @param scope The list of target records
     * @param automation The automation configuration
     * @return Map containing all pre-queried data
     */
    public static Map<String, Object> collectBulkData(List<sObject> scope, Communication_Automation__c automation) {
        return RI_CommAutomationBulkDataCollector.collectBulkData(scope, automation);
    }

    /**
     * @description Gets the next execution time from the scheduled job (static method)
     * @param automationId The ID of the automation
     * @return DateTime The next execution time from the job, or null if not found
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static DateTime getNextExecutionTimeFromJob(Id automationId) {
        try {
            // Query for the scheduled job for this automation
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';
            List<CronTrigger> triggers = [
                SELECT Id, NextFireTime, CronJobDetail.Name, State
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :jobNamePattern AND State NOT IN ('DELETED', 'COMPLETE', 'ERROR')
                LIMIT 1
            ];

            if (!triggers.isEmpty()) {
                DateTime nextFireTime = triggers[0].NextFireTime;
                Logger.info('getNextExecutionTimeFromJob - Next fire time: ' + nextFireTime);
                return nextFireTime;
            } else {
                Logger.info('getNextExecutionTimeFromJob - No next fire time found');
                return null;
            }
        } catch (Exception e) {
            Logger.error('getNextExecutionTimeFromJob - Error querying CronTrigger: ' + e.getMessage(), e);
            return null;
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Appends a biz-days anchor condition to the where clause when the automation
     *              has Biz_Days_From_Anchor__c set. Looks up the matching Lifecycle_Stage_Mapping__c
     *              row to get the anchor field + Direction; composes a TODAY_BIZ_DAYS_PLUS/MINUS_N
     *              literal that the subsequent processDynamicDates call resolves to a concrete date.
     *
     *              Direction=FROM   → anchor was N biz days ago    → field = TODAY_BIZ_DAYS_MINUS_N
     *              Direction=BEFORE → anchor is N biz days from now → field = TODAY_BIZ_DAYS_PLUS_N
     *
     *              Graceful pass-through: if Biz_Days_From_Anchor__c is null, or no active mapping
     *              row matches, the where clause is returned unchanged. Missing-mapping case is
     *              logged at WARN so it's greppable in run logs.
     *
     * @param whereClause The current where clause (may be blank)
     * @param automation  The automation. Must include Lifecycle_Stage__c, Period__c, Sub_Menu__c,
     *                    Target_Object__c, and Biz_Days_From_Anchor__c on the SObject.
     * @return            The where clause with the biz-days condition AND-joined when applicable.
     */
    public static String applyBizDaysAnchorCondition(String whereClause, Communication_Automation__c automation) {
        if (automation == null) {
            return whereClause;
        }
        // getPopulatedFieldsAsMap is defensive: returns null when the field wasn't selected
        // OR when the value is null. Either case → no biz-days filter applied.
        Object bizDaysObj = automation.getPopulatedFieldsAsMap().get('Biz_Days_From_Anchor__c');
        if (bizDaysObj == null) {
            return whereClause;
        }

        Lifecycle_Stage_Mapping__c mapping = findMappingForAutomation(automation);
        if (mapping == null || String.isBlank(mapping.Anchor_Date_Field__c)) {
            Logger.warn(
                'No active Lifecycle_Stage_Mapping__c with anchor field for automation ' +
                    automation.Id +
                    ' (Lifecycle=' +
                    automation.Lifecycle_Stage__c +
                    ', Period=' +
                    automation.Period__c +
                    ', SubMenu=' +
                    automation.Sub_Menu__c +
                    ', Target=' +
                    automation.Target_Object__c +
                    '). Biz-days filter not applied.'
            );
            return whereClause;
        }

        Integer offset = ((Decimal) bizDaysObj).intValue();
        Boolean isBefore = ('BEFORE' == mapping.Direction__c);
        Integer lookback = RI_CommunicationAutomationDateUtils.computeLookbackBizDays(automation);

        String condition;
        if (lookback == 0) {
            String literal = isBefore ? 'TODAY_BIZ_DAYS_PLUS_' + offset : 'TODAY_BIZ_DAYS_MINUS_' + offset;
            condition = mapping.Anchor_Date_Field__c + ' = ' + literal;
        } else {
            // Catch-up window: emit OR-of-equalities spanning today through `lookback` biz days
            // backward, so records that became eligible between fires are picked up. Per spec §5,
            // we enumerate each day rather than use BETWEEN — TODAY_BIZ_DAYS_* literals are
            // calendar-day-anchored (see addBusinessDays comment) and weekend-skipping behavior
            // could otherwise pull in non-matching intermediate dates.
            //
            // OR-of-equalities (not IN-list): for DateTime anchor fields (e.g. CreatedDate), the
            // existing processTodayBizDaysPlus/MinusFormat Phase 1 expands each `<field> = LITERAL`
            // into a day-range (`>= startOfDay AND < startOfNextDay`); that expansion does not
            // recognize the `<field> IN (lit1, lit2, ...)` pattern, so an IN-list would yield
            // unquoted raw dates (`CreatedDate IN (2026-06-04, ...)`) which SOQL rejects. Emitting
            // `<field> = lit OR <field> = lit OR ...` lets Phase 1 expand each correctly; for plain
            // Date anchors Phase 2's substring replacement handles each literal uniformly.
            List<String> equalities = new List<String>();
            for (Integer i = 0; i <= lookback; i++) {
                String literal = isBefore
                    ? 'TODAY_BIZ_DAYS_PLUS_' + (offset + i)
                    : 'TODAY_BIZ_DAYS_MINUS_' + (offset + i);
                // Wrap each equality in its own parens so that Phase 1's day-range expansion
                // (for DateTime anchors) produces well-formed `((field >= a AND field < b) OR
                // (field >= c AND field < d) OR ...)` — SOQL's parser rejects the unparenthesized
                // form `field >= a AND field < b OR field >= c AND field < d` with
                // "unexpected token: 'OR'" even though boolean precedence would resolve it.
                equalities.add('(' + mapping.Anchor_Date_Field__c + ' = ' + literal + ')');
            }
            condition = '(' + String.join(equalities, ' OR ') + ')';
        }

        if (String.isBlank(whereClause)) {
            return condition;
        }
        return '(' + whereClause + ') AND ' + condition;
    }

    @TestVisible
    private static Map<String, Lifecycle_Stage_Mapping__c> mappingCache;

    @TestVisible
    private static void clearMappingCache() {
        mappingCache = null;
    }

    public static Lifecycle_Stage_Mapping__c findMappingForAutomation(Communication_Automation__c automation) {
        if (mappingCache == null) {
            mappingCache = new Map<String, Lifecycle_Stage_Mapping__c>();
            for (Lifecycle_Stage_Mapping__c m : RI_LifecycleStageMappingSelector.getActiveMappings()) {
                mappingCache.put(
                    buildMappingKey(m.Lifecycle_Stage__c, m.Period__c, m.Sub_Menu__c, m.Target_Object__c),
                    m
                );
            }
        }
        // Exact match first; fall back to sub-menu-blank match (mirrors LWC getLifecycleAutoFilter).
        Lifecycle_Stage_Mapping__c hit = mappingCache.get(
            buildMappingKey(
                automation.Lifecycle_Stage__c,
                automation.Period__c,
                automation.Sub_Menu__c,
                automation.Target_Object__c
            )
        );
        if (hit != null) {
            return hit;
        }
        return mappingCache.get(
            buildMappingKey(automation.Lifecycle_Stage__c, automation.Period__c, '', automation.Target_Object__c)
        );
    }

    private static String buildMappingKey(String stage, String period, String subMenu, String target) {
        return (stage == null ? '' : stage) +
            '|' +
            (period == null ? '' : period) +
            '|' +
            (subMenu == null ? '' : subMenu) +
            '|' +
            (target == null ? '' : target);
    }

    /**
     * @description Resolves Policy Change (endorsement) scope to unique Policy records for processing.
     * Multiple endorsements for the same policy are collapsed to one policy so each policy
     * is communicated at most once per run.
     * @param endorsementScope Batch of VRNA__Change_Request_Endorsement__c records
     * @return List<VRNA__Policy__c> Unique policies to process (no duplicates; same field set as policy automation)
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static List<VRNA__Policy__c> resolvePolicyChangeEndorsementsToPolicies(List<sObject> endorsementScope) {
        if (endorsementScope == null || endorsementScope.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }
        Set<Id> policyIds = new Set<Id>();
        for (sObject rec : endorsementScope) {
            Id policyId = (Id) rec.get('VRNA__Policy__c');
            if (policyId != null) {
                policyIds.add(policyId);
            }
        }
        if (policyIds.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }
        String fieldList = RI_CommAutomationDataBuilder.buildDynamicFieldList('VRNA__Policy__c');
        String query = 'SELECT ' + fieldList + ' FROM VRNA__Policy__c WHERE Id IN :policyIds';
        List<VRNA__Policy__c> queriedPolicies = Database.query(query);
        // Guarantee one record per policy: use Map so no duplicate policies even if query behavior changed
        Map<Id, VRNA__Policy__c> policyById = new Map<Id, VRNA__Policy__c>(queriedPolicies);
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>(policyById.values());
        Logger.info(
            'Resolved ' +
                endorsementScope.size() +
                ' policy change endorsement(s) to ' +
                policies.size() +
                ' unique policy(ies) (no duplicate policies)'
        );
        return policies;
    }

    /**
     * @description Extracts automation ID from job name
     * @param jobName The job name in format "Communication Automation - Name (Id)"
     * @return Id The automation ID
     */
    public static Id extractAutomationIdFromJobName(String jobName) {
        try {
            // Job name format: "Communication Automation - Name (Id)"
            Integer startIndex = jobName.lastIndexOf('(');
            Integer endIndex = jobName.lastIndexOf(')');

            if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
                String idString = jobName.substring(startIndex + 1, endIndex);
                return Id.valueOf(idString);
            }
        } catch (Exception e) {
            // Error handling
            Logger.error('Error extracting automation ID from job name: ' + jobName + ' - ' + e.getMessage());
        }

        return null;
    }

    /**
     * @description Appends communication flags to WHERE clause for relevant objects.
     *              Back-compat shim: defaults to including the flags (the legacy
     *              behavior). Prefer the overload that takes hasEmailOrSmsChild so
     *              Task-only automations can skip them.
     * @param whereClause The original where clause
     * @param targetObject The target object
     * @return String The WHERE clause with communication flags appended
     */
    public static String appendCommunicationFlags(String whereClause, String targetObject) {
        return appendCommunicationFlags(whereClause, targetObject, true);
    }

    /**
     * @description Appends Automated_Insured_Communication__c / Insured_Communication__c /
     *              CCV_Policy__c flags to the WHERE clause for Account / Policy /
     *              Policy-Change targets. When `hasEmailOrSmsChild` is false (i.e. the
     *              automation has only Task child(ren)), these flags are NOT appended —
     *              tasks are internal staff work and don't require the customer's
     *              insured-communication opt-in.
     * @param whereClause The original where clause
     * @param targetObject The target object
     * @param hasEmailOrSmsChild True when the automation has any Email_Automation__c or
     *                           SMS_Automation__c child. Pass false for Task-only.
     * @return String The WHERE clause with communication flags conditionally appended
     */
    public static String appendCommunicationFlags(String whereClause, String targetObject, Boolean hasEmailOrSmsChild) {
        List<String> conditions = new List<String>();

        // Add the original where clause if it exists
        if (String.isNotBlank(whereClause)) {
            conditions.add('(' + whereClause + ')');
        }

        // Only narrow by insured-communication opt-in / CCV flags when the
        // automation actually sends an Email or SMS. Task-only automations skip
        // these because internal tasks aren't subject to customer opt-in.
        if (hasEmailOrSmsChild) {
            switch on targetObject {
                when 'Account' {
                    conditions.add('Automated_Insured_Communication__c = TRUE');
                }
                when 'VRNA__Policy__c' {
                    conditions.add('VRNA__Account__r.Automated_Insured_Communication__c = TRUE');
                    conditions.add('Related_Branch__r.Insured_Communication__c = TRUE');
                    conditions.add('CCV_Policy__c = FALSE');
                }
                when 'VRNA__Change_Request_Endorsement__c' {
                    // Policy Change: apply same eligibility via related Policy
                    conditions.add('VRNA__Policy__r.VRNA__Account__r.Automated_Insured_Communication__c = TRUE');
                    conditions.add('VRNA__Policy__r.Related_Branch__r.Insured_Communication__c = TRUE');
                    conditions.add('VRNA__Policy__r.CCV_Policy__c = FALSE');
                }
            }
        }
        if (Test.isRunningTest()) {
            return whereClause;
        }

        return String.join(conditions, ' AND ');
    }

    /**
     * @description Convenience helper. Returns true when the loaded automation has at
     *              least one Email_Automation__c or SMS_Automation__c child. Used by
     *              callers of appendCommunicationFlags to pass the third argument
     *              consistently. Returns true on null automation as the safe default.
     */
    public static Boolean automationHasEmailOrSmsChild(Communication_Automation__c automation) {
        if (automation == null) {
            return true;
        }
        Boolean hasEmail = automation.Email_Automations__r != null && !automation.Email_Automations__r.isEmpty();
        Boolean hasSms = automation.SMS_Automations__r != null && !automation.SMS_Automations__r.isEmpty();
        return hasEmail || hasSms;
    }
}
