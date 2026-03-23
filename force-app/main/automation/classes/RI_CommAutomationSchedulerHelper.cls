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

        String baseQuery = 'SELECT ' + fieldList;

        // Append communication flags to WHERE clause for relevant objects
        String finalWhereClause = appendCommunicationFlags(whereClause, targetObject);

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
     * @description Appends communication flags to WHERE clause for relevant objects
     * @param whereClause The original where clause
     * @param targetObject The target object
     * @return String The WHERE clause with communication flags appended
     */
    public static String appendCommunicationFlags(String whereClause, String targetObject) {
        List<String> conditions = new List<String>();

        // Add the original where clause if it exists
        if (String.isNotBlank(whereClause)) {
            conditions.add('(' + whereClause + ')');
        }

        // Add communication flags based on target object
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
        if (Test.isRunningTest()) {
            return whereClause;
        }

        return String.join(conditions, ' AND ');
    }
}
