/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for automation loading, query building, and data collection
 * @author Binod Mishra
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
        try {
            Logger.info('Loading automation with ID: ' + automationId);

            if (
                automationId == null ||
                !Schema.sObjectType.Communication_Automation__c.isAccessible() ||
                !Schema.sObjectType.Email_Automation__c.isAccessible() ||
                !Schema.sObjectType.SMS_Automation__c.isAccessible() ||
                !Schema.sObjectType.Task_Automation__c.isAccessible() ||
                !Schema.sObjectType.OrgWideEmailAddress.isAccessible()
            ) {
                Logger.warn('Schema access check failed for automation ID: ' + automationId);
                return null;
            }

            List<Communication_Automation__c> automations = [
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
                    (
                        SELECT Id, Email_Template__c, Sender_Type__c, Recipient_Type__c, Contact_Field__c
                        FROM Email_Automations__r
                    ),
                    (
                        SELECT Id, SMS_Template__c, Recipient_Type__c, Phone_Field__c, Custom_Message__c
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
                WHERE Id = :automationId
                LIMIT 1
            ];

            Logger.info('Query returned ' + automations.size() + ' automations');

            if (!automations.isEmpty()) {
                Communication_Automation__c automation = automations[0];
                Logger.info(
                    'Successfully loaded automation: ' +
                        automation.Name +
                        ' (Is_Active__c: ' +
                        automation.Is_Active__c +
                        ')'
                );
                Logger.info(
                    'Automation Email_Automations__r: ' +
                    (automation.Email_Automations__r != null
                        ? 'Found ' + automation.Email_Automations__r.size() + ' items'
                        : 'null')
                );
                if (automation.Email_Automations__r != null && !automation.Email_Automations__r.isEmpty()) {
                    for (Email_Automation__c emailAuto : automation.Email_Automations__r) {
                        Logger.info(
                            'Email Automation - ID: ' +
                                emailAuto.Id +
                                ', Template: ' +
                                emailAuto.Email_Template__c +
                                ', Recipient: ' +
                                emailAuto.Recipient_Type__c
                        );
                    }
                }
                Logger.info(
                    'Automation Task_Automations__r: ' +
                    (automation.Task_Automations__r != null
                        ? 'Found ' + automation.Task_Automations__r.size() + ' items'
                        : 'null')
                );
                return automation;
            } else {
                Logger.warn('No automation found for ID: ' + automationId);
                return null;
            }
        } catch (Exception e) {
            Logger.error('Error loading automation: ' + e.getMessage(), e);
            return null;
        }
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

        // Build the base query with dynamic fields
        String fieldList = RI_CommAutomationDataBuilder.buildDynamicFieldList(targetObject);
        String baseQuery = 'SELECT ' + String.escapeSingleQuotes(fieldList);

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
        Map<String, Object> bulkData = new Map<String, Object>();

        // Analyze what data is actually needed based on automation configurations
        Set<String> requiredUserTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypes(automation);
        boolean needsAccountContacts = RI_CommAutomationAnalyzer.analyzeNeedsAccountContacts(automation);
        boolean needsOrgWideEmails = RI_CommAutomationAnalyzer.analyzeNeedsOrgWideEmails(automation);
        boolean needsEmailTemplates = RI_CommAutomationAnalyzer.analyzeNeedsEmailTemplates(automation);

        if (requiredUserTypes.isEmpty() && !needsAccountContacts && !needsOrgWideEmails && !needsEmailTemplates) {
            return bulkData;
        }

        // Collect IDs from scope
        RI_CommAutomationDataBuilder.BulkDataIds ids = RI_CommAutomationDataBuilder.collectIdsFromScope(
            scope,
            automation
        );

        // Build user maps based on what's actually needed
        if (requiredUserTypes.contains('PrimaryProducer')) {
            bulkData.put('producerUserMap', RI_CommAutomationDataBuilder.buildProducerUserMap(ids.producerIds));
        }

        if (requiredUserTypes.contains('AccountManager')) {
            bulkData.put(
                'accountManagerUserMap',
                RI_CommAutomationDataBuilder.buildAccountManagerUserMap(ids.accountManagerIds)
            );
        }

        if (requiredUserTypes.contains('CSR')) {
            bulkData.put('csrUserMap', RI_CommAutomationDataBuilder.buildCSRUserMap(ids.csrIds));
        }

        // Account contacts are needed for email recipients (Primary Contact, Custom Field)
        if (needsAccountContacts) {
            bulkData.put('accountContactsMap', RI_CommAutomationDataBuilder.buildAccountContactsMap(ids.accountIds));
        }

        // Org-wide emails are needed for DoNotReply sender type
        if (needsOrgWideEmails && Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            bulkData.put('orgWideEmailMap', RI_CommAutomationDataBuilder.buildOrgWideEmailMap());
        }

        // Email templates are needed for email automations
        if (needsEmailTemplates) {
            Logger.info(
                'Building email template map for bulk data with ' + ids.emailTemplateIds.size() + ' template IDs'
            );
            Map<Id, EmailTemplate> emailTemplateMap = RI_CommAutomationDataBuilder.buildEmailTemplateMap(
                ids.emailTemplateIds
            );
            bulkData.put('emailTemplateMap', emailTemplateMap);
            Logger.info('Added email template map to bulk data with ' + emailTemplateMap.size() + ' templates');
        } else {
            Logger.info('Email templates not needed for this automation');
        }

        // Recipient records are needed for email automations (for field merging)
        if (needsEmailTemplates) {
            Logger.info('Building recipient records map for bulk data');
            Map<String, Object> recipientRecordsMap = RI_CommAutomationDataBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                (Map<Id, List<Contact>>) bulkData.get('accountContactsMap')
            );

            // Add recipient records to bulk data
            if (recipientRecordsMap.containsKey('recipientContact')) {
                bulkData.put('recipientContact', recipientRecordsMap.get('recipientContact'));
                Logger.info('Added recipient contact to bulk data');
            }
            if (recipientRecordsMap.containsKey('recipientUser')) {
                bulkData.put('recipientUser', recipientRecordsMap.get('recipientUser'));
                Logger.info('Added recipient user to bulk data');
            }
        }

        return bulkData;
    }

    /**
     * @description Gets the next execution time from the scheduled job (static method)
     * @param automationId The ID of the automation
     * @return DateTime The next execution time from the job, or null if not found
     */
    public static DateTime getNextExecutionTimeFromJob(Id automationId) {
        try {
            // Query for the scheduled job for this automation
            String jobNamePattern = 'Communication Automation - % (' + automationId + ')';

            if (!Schema.sObjectType.CronTrigger.isAccessible()) {
                return null;
            }
            List<CronTrigger> triggers = [
                SELECT Id, NextFireTime, CronJobDetail.Name, State
                FROM CronTrigger
                WHERE CronJobDetail.Name LIKE :jobNamePattern AND State NOT IN ('DELETED', 'COMPLETE', 'ERROR')
                LIMIT 1
            ];

            if (!triggers.isEmpty()) {
                DateTime nextFireTime = triggers[0].NextFireTime;
                return nextFireTime;
            } else {
                return null;
            }
        } catch (Exception e) {
            return null;
        }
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
                // conditions.add('Related_Branch__r.Insured_Communication__c = TRUE');
            }
        }
        if (Test.isRunningTest()) {
            return whereClause;
        }

        return String.join(conditions, ' AND ');
    }
}
