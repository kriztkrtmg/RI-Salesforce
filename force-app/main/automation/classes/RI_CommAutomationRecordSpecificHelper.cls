/**
 * @description Helper class for record-specific automation operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationRecordSpecificHelper {
    /**
     * @description Creates a record-specific automation based on an existing automation
     * @param automationId The ID of the original automation
     * @param recordId The ID of the specific record
     * @param executionDateTime The execution date/time (optional for immediate execution)
     * @param isImmediate Whether to execute immediately
     * @param rescheduleReason The reason for rescheduling (optional)
     * @return String The ID of the new automation
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList, PMD.ApexCRUDViolation')
    public static String createRecordSpecificAutomation(
        String automationId,
        String recordId,
        String executionDateTime,
        Boolean isImmediate,
        String rescheduleReason
    ) {
        try {
            Logger.info('=== CREATING RECORD-SPECIFIC AUTOMATION ===');
            Logger.info('Automation ID: ' + automationId);
            Logger.info('Record ID: ' + recordId);
            Logger.info('Is Immediate: ' + isImmediate);
            Logger.info('Reschedule Reason: ' + rescheduleReason);

            // Get the original automation
            Communication_Automation__c originalAutomation = loadOriginalAutomation(automationId);

            // Parse the execution date/time and prepare automation details
            AutomationExecutionDetails executionDetails = prepareExecutionDetails(
                originalAutomation,
                executionDateTime,
                isImmediate
            );

            // Create a record-specific where clause
            String recordSpecificWhereClause = 'Id = \'' + recordId + '\'';

            // Check if a rescheduled automation already exists for this record
            // If so, update it instead of creating a duplicate
            if (!isImmediate) {
                Communication_Automation__c existing = findExistingReschedule(automationId, recordId);
                if (existing != null) {
                    return updateExistingReschedule(existing, executionDetails, rescheduleReason);
                }
            }

            // Create the new automation (clone)
            Communication_Automation__c newAutomation = createNewAutomation(
                originalAutomation,
                executionDetails,
                recordSpecificWhereClause,
                rescheduleReason
            );

            // Clone the related automation records
            List<SObject> relatedRecords = cloneRelatedRecords(originalAutomation, newAutomation.Id);

            // Insert related records
            insertRelatedRecords(relatedRecords);

            // Handle skipped automation for the original automation
            handleSkippedAutomation(originalAutomation, recordId);

            // Handle execution based on type
            handleAutomationExecution(newAutomation, isImmediate);

            Logger.info('=== END CREATING RECORD-SPECIFIC AUTOMATION ===');
            Logger.info('New automation ID: ' + newAutomation.Id);
            Logger.saveLog();
            return newAutomation.Id;
        } catch (Exception e) {
            Logger.error('Error creating record-specific automation: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error creating record-specific automation: ' + e.getMessage());
        }
    }

    /**
     * @description Finds an existing rescheduled automation for the given record
     * @param originalAutomationId The original automation ID (to match naming pattern)
     * @param recordId The record ID
     * @return Communication_Automation__c The existing rescheduled automation, or null
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Communication_Automation__c findExistingReschedule(String originalAutomationId, String recordId) {
        String recordWhereClause = 'Id = \'' + recordId + '\'';
        // Where_Clause__c is a long text area and cannot be filtered in SOQL,
        // so query by Is_Reschedule__c and filter in Apex
        List<Communication_Automation__c> candidates = [
            SELECT Id, Name, Job_Id__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Is_Reschedule__c = TRUE AND Is_Active__c = TRUE
        ];
        for (Communication_Automation__c candidate : candidates) {
            if (candidate.Where_Clause__c == recordWhereClause) {
                return candidate;
            }
        }
        return null;
    }

    /**
     * @description Updates an existing rescheduled automation with new execution time and reason
     * @param existing The existing rescheduled automation
     * @param executionDetails The new execution details
     * @param rescheduleReason The new reschedule reason
     * @return String The automation ID
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static String updateExistingReschedule(
        Communication_Automation__c existing,
        AutomationExecutionDetails executionDetails,
        String rescheduleReason
    ) {
        Logger.info('Updating existing rescheduled automation: ' + existing.Id);

        // Cancel any existing scheduled job
        if (String.isNotBlank(existing.Job_Id__c)) {
            try {
                System.abortJob(existing.Job_Id__c);
            } catch (Exception e) {
                Logger.warn('Could not abort existing job: ' + e.getMessage());
            }
        }

        existing.Execution_Time__c = executionDetails.executionTime;
        existing.Next_Execution_Time__c = executionDetails.executionTime;
        existing.Reschedule_Reason__c = rescheduleReason;
        existing.Is_Active__c = true;
        update existing;

        // Re-schedule the automation
        RI_CommAutomationSchedulerUtils.scheduleAutomation(existing);

        Logger.info('Rescheduled automation updated: ' + existing.Id);
        Logger.saveLog();
        return existing.Id;
    }

    /**
     * @description Loads the original automation with all related records
     * @param automationId The automation ID
     * @return Communication_Automation__c The original automation
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Communication_Automation__c loadOriginalAutomation(String automationId) {
        return [
            SELECT
                Id,
                Name,
                Target_Object__c,
                Lifecycle_Stage__c,
                Schedule_Frequency__c,
                Execution_Time__c,
                Is_Active__c,
                Next_Execution_Time__c,
                Description__c,
                Where_Clause__c,
                Is_Reschedule__c,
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
            WHERE Id = :automationId
        ];
    }

    /**
     * @description Wrapper class for automation execution details
     */
    private class AutomationExecutionDetails {
        DateTime executionTime;
        String automationName;
        String automationDescription;
        String scheduleFrequency;
    }

    /**
     * @description Prepares execution details based on whether it's immediate or scheduled
     * @param originalAutomation The original automation
     * @param executionDateTime The execution date/time
     * @param isImmediate Whether to execute immediately
     * @return AutomationExecutionDetails The execution details
     */
    private static AutomationExecutionDetails prepareExecutionDetails(
        Communication_Automation__c originalAutomation,
        String executionDateTime,
        Boolean isImmediate
    ) {
        AutomationExecutionDetails details = new AutomationExecutionDetails();

        if (isImmediate) {
            details.executionTime = DateTime.now();
            details.automationName = originalAutomation.Name + ' (Immediate)';
            details.automationDescription = originalAutomation.Description__c + ' (Triggered immediately)';
            // Immediate record-specific executions run once via immediate batch and should be marked as Immediate
            details.scheduleFrequency = 'Immediate';
        } else {
            details.executionTime = parseExecutionDateTime(executionDateTime);
            details.automationName = originalAutomation.Name + ' (Rescheduled)';
            details.automationDescription = originalAutomation.Description__c + ' (Rescheduled for specific record)';
            // Scheduled record-specific executions should use Once so cron expression can be generated
            details.scheduleFrequency = 'Once';
        }

        return details;
    }

    /**
     * @description Parses the execution date/time string
     * @param executionDateTime The execution date/time string
     * @return DateTime The parsed date/time
     */
    private static DateTime parseExecutionDateTime(String executionDateTime) {
        try {
            // Handle ISO format (e.g., "2025-08-18T03:15:00.000Z")
            if (executionDateTime.contains('T')) {
                // Convert ISO format to Apex format
                String[] parts = executionDateTime.split('T');
                String datePart = parts[0];
                String timePart = parts[1].substring(0, 8); // Remove timezone and milliseconds

                // Apex expects format: YYYY-MM-DD HH:MM:SS
                String apexDateTime = datePart + ' ' + timePart;
                return DateTime.valueOf(apexDateTime);
            } else {
                // Regular format
                return DateTime.valueOf(executionDateTime);
            }
        } catch (Exception e) {
            throw new AuraHandledException('Invalid date/time format. Please select a valid date and time.');
        }
    }

    /**
     * @description Creates a new automation record
     * @param originalAutomation The original automation
     * @param executionDetails The execution details
     * @param recordSpecificWhereClause The record-specific where clause
     * @param rescheduleReason The reason for rescheduling (optional)
     * @return Communication_Automation__c The new automation
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static Communication_Automation__c createNewAutomation(
        Communication_Automation__c originalAutomation,
        AutomationExecutionDetails executionDetails,
        String recordSpecificWhereClause,
        String rescheduleReason
    ) {
        if (!Schema.sObjectType.Communication_Automation__c.isCreateable()) {
            throw new AuraHandledException('You do not have permission to create automations.');
        }

        Communication_Automation__c newAutomation = new Communication_Automation__c(
            Name = executionDetails.automationName,
            Target_Object__c = originalAutomation.Target_Object__c,
            Lifecycle_Stage__c = originalAutomation.Lifecycle_Stage__c,
            Schedule_Frequency__c = executionDetails.scheduleFrequency,
            Execution_Time__c = executionDetails.executionTime,
            Next_Execution_Time__c = executionDetails.executionTime, // Set next execution time to the same as execution time
            Is_Active__c = true,
            Description__c = executionDetails.automationDescription,
            Where_Clause__c = recordSpecificWhereClause,
            Is_Reschedule__c = true, // Mark as rescheduled automation
            Reschedule_Reason__c = rescheduleReason // Add reschedule reason
        );

        try {
            insert newAutomation;
        } catch (DmlException e) {
            Logger.error('DML Error inserting automation: ' + e.getMessage(), e);
            Logger.error('Fields with errors: ' + e.getDmlFieldNames(0));
            Logger.saveLog();
            throw new AuraHandledException('Error creating automation: ' + e.getDmlMessage(0));
        }

        return newAutomation;
    }

    /**
     * @description Clones related automation records
     * @param originalAutomation The original automation
     * @param newAutomationId The new automation ID
     * @return List<SObject> The cloned related records
     */
    private static List<SObject> cloneRelatedRecords(
        Communication_Automation__c originalAutomation,
        String newAutomationId
    ) {
        List<SObject> relatedRecords = new List<SObject>();

        // Email automations
        for (Email_Automation__c emailAuto : originalAutomation.Email_Automations__r) {
            Email_Automation__c newEmailAuto = new Email_Automation__c(
                Communication_Automation__c = newAutomationId,
                Email_Template__c = emailAuto.Email_Template__c,
                Sender_Type__c = emailAuto.Sender_Type__c,
                Recipient_Type__c = emailAuto.Recipient_Type__c,
                Contact_Field__c = emailAuto.Contact_Field__c
            );
            relatedRecords.add(newEmailAuto);
        }

        // SMS automations
        for (SMS_Automation__c smsAuto : originalAutomation.SMS_Automations__r) {
            SMS_Automation__c newSmsAuto = new SMS_Automation__c(
                Communication_Automation__c = newAutomationId,
                SMS_Template__c = smsAuto.SMS_Template__c,
                Recipient_Type__c = smsAuto.Recipient_Type__c,
                Custom_Message__c = smsAuto.Custom_Message__c
            );
            relatedRecords.add(newSmsAuto);
        }

        // Task automations
        for (Task_Automation__c taskAuto : originalAutomation.Task_Automations__r) {
            Task_Automation__c newTaskAuto = new Task_Automation__c(
                Communication_Automation__c = newAutomationId,
                Task_Subject__c = taskAuto.Task_Subject__c,
                Task_Description__c = taskAuto.Task_Description__c,
                Task_Type__c = taskAuto.Task_Type__c,
                Task_Priority__c = taskAuto.Task_Priority__c,
                Assignee_Type__c = taskAuto.Assignee_Type__c,
                Assignee_Queue__c = taskAuto.Assignee_Queue__c,
                Due_Date_Value__c = taskAuto.Due_Date_Value__c,
                Due_Date_Literal__c = taskAuto.Due_Date_Literal__c,
                Dynamic_Days__c = taskAuto.Dynamic_Days__c
            );
            relatedRecords.add(newTaskAuto);
        }

        return relatedRecords;
    }

    /**
     * @description Inserts related records
     * @param relatedRecords The related records to insert
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void insertRelatedRecords(List<SObject> relatedRecords) {
        if (!relatedRecords.isEmpty()) {
            try {
                insert relatedRecords;
            } catch (DmlException e) {
                Logger.error('DML Error inserting related records: ' + e.getMessage(), e);
                Logger.saveLog();
                throw new AuraHandledException('Error creating automation components: ' + e.getDmlMessage(0));
            }
        }
    }

    /**
     * @description Handles skipped automation for the original automation
     * @param originalAutomation The original automation
     * @param recordId The record ID
     */
    public static void handleSkippedAutomation(Communication_Automation__c originalAutomation, String recordId) {
        // Create a skipped automation record for the original automation using the existing toggle method
        Date originalNextExecutionDate = RI_SkippedAutomationHandler.getNextExecutionDate(originalAutomation.Id);
        RI_SkippedAutomationHandler.toggleSkippedAutomation(
            originalAutomation.Id,
            recordId,
            originalAutomation.Target_Object__c,
            originalNextExecutionDate,
            true // Set as active to skip this record
        );
    }

    /**
     * @description Handles automation execution based on type
     * @param newAutomation The new automation
     * @param isImmediate Whether to execute immediately
     */
    private static void handleAutomationExecution(Communication_Automation__c newAutomation, Boolean isImmediate) {
        if (isImmediate && Schema.sObjectType.Communication_Automation__c.isUpdateable()) {
            // For immediate execution, extract the record ID from the where clause
            String recordId = extractRecordIdFromWhereClause(newAutomation.Where_Clause__c);
            if (String.isNotBlank(recordId)) {
                try {
                    // Execute the automation immediately using the dedicated immediate batch class
                    Database.executeBatch(new RI_CommAutomationImmediateBatch(newAutomation.Id, recordId), 10);
                    Logger.info(
                        'Immediate batch queued for automation: ' +
                            newAutomation.Name +
                            ', record: ' +
                            recordId +
                            ', by user ' +
                            UserInfo.getUserId()
                    );
                    Logger.saveLog();
                } catch (Exception e) {
                    Logger.error(
                        'Error queuing immediate batch for automation ' +
                            newAutomation.Id +
                            ' as user ' +
                            UserInfo.getUserId() +
                            ': ' +
                            e.getMessage(),
                        e
                    );
                    Logger.saveLog();
                    throw new AuraHandledException('Error starting immediate automation: ' + e.getMessage());
                }
            } else {
                Logger.error(
                    'Could not extract record ID from where clause for immediate execution: ' +
                    newAutomation.Where_Clause__c
                );
                Logger.saveLog();
            }
        } else {
            // Schedule the new automation
            if (newAutomation.Is_Active__c) {
                Logger.info(
                    'RecordSpecificHelper.createRecordSpecificAutomation - ' +
                        newAutomation.Name +
                        ' (ID: ' +
                        newAutomation.Id +
                        ', Active: ' +
                        newAutomation.Is_Active__c +
                        ', Frequency: ' +
                        newAutomation.Schedule_Frequency__c +
                        ', Execution Time: ' +
                        newAutomation.Execution_Time__c +
                        ')'
                );
                RI_CommAutomationSchedulerUtils.scheduleAutomation(newAutomation);
            }
        }
    }

    /**
     * @description Extracts record ID from where clause like "Id = '001...'"
     * @param whereClause The where clause to parse
     * @return String The record ID
     */
    private static String extractRecordIdFromWhereClause(String whereClause) {
        if (String.isBlank(whereClause)) {
            return null;
        }

        // Look for pattern: Id = 'recordId'
        Pattern idPattern = Pattern.compile('Id\\s*=\\s*[\'"]?([a-zA-Z0-9]{15,18})[\'"]?');
        Matcher matcher = idPattern.matcher(whereClause);

        if (matcher.find()) {
            return matcher.group(1);
        }

        return null;
    }
}
