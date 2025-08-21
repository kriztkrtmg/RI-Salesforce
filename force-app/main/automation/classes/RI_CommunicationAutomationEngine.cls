/**
 * @description Engine class for processing individual communication automations
 * This class handles the execution of email, SMS, and task automations based on their configuration
 *
 * @author Binod Mishra
 * @date 2025-01-27
 */
@SuppressWarnings('ApexCRUDViolation')
public with sharing class RI_CommunicationAutomationEngine {
    /**
     * @description Processes all automations for the current time
     * @param currentTime The current time to check against
     */
    public static void processAutomations(DateTime currentTime) {
        try {
            // Get all active automations that should run at this time
            List<Communication_Automation__c> automations = getAutomationsToProcess(currentTime);

            for (Communication_Automation__c automation : automations) {
                try {
                    processAutomation(automation);
                } catch (Exception e) {
                    // Continue with other automations
                    Logger.error('Error processing automation: ' + e.getMessage());
                }
            }
        } catch (Exception e) {
            // Error handling
            Logger.error('Error processing automations: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Processes a specific automation
     * @param automation The automation to process
     */
    public static void processAutomation(Communication_Automation__c automation) {
        try {
            // Get the records that match the automation criteria
            List<SObject> targetRecords = getTargetRecords(automation);

            if (targetRecords.isEmpty() || !Schema.sObjectType.Communication_Automation__c.isUpdateable()) {
                return;
            }

            // Process each type of communication based on related records
            if (!automation.Email_Automations__r.isEmpty()) {
                processEmailAutomation(automation, targetRecords);
            }

            if (!automation.SMS_Automations__r.isEmpty()) {
                processSMSAutomation(automation, targetRecords);
            }

            if (!automation.Task_Automations__r.isEmpty()) {
                processTaskAutomation(automation, targetRecords);
            }

            // Update last execution time
            automation.Last_Execution_Time__c = DateTime.now();

            // For "Once" frequency, deactivate the automation after execution and remove from scheduler
            if (automation.Schedule_Frequency__c == 'Once') {
                automation.Is_Active__c = false;

                // Remove the scheduled job from the scheduler
                try {
                    RI_CommAutomationSchedulerUtils.removeAutomationSchedule(automation.Id);
                } catch (Exception e) {
                    // Error handling
                    Logger.error('Error removing automation schedule: ' + e.getMessage());
                    Logger.saveLog();
                }
            }

            update automation;
        } catch (Exception e) {
            // Error handling
            Logger.error('Error processing automation: ' + e.getMessage());
            Logger.saveLog();
        }
    }

    /**
     * @description Gets automations that should be processed at the current time
     * @param currentTime The current time to check against
     * @return List of automations to process
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static List<Communication_Automation__c> getAutomationsToProcess(DateTime currentTime) {
        // Get all active automations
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
                        Assignee_Field__c
                    FROM Task_Automations__r
                )
            FROM Communication_Automation__c
            WHERE Is_Active__c = TRUE
        ];

        List<Communication_Automation__c> automationsToProcess = new List<Communication_Automation__c>();

        for (Communication_Automation__c automation : automations) {
            if (shouldProcessAutomation(automation, currentTime)) {
                automationsToProcess.add(automation);
            }
        }

        return automationsToProcess;
    }

    /**
     * @description Determines if an automation should be processed at the current time
     * @param automation The automation to check
     * @param currentTime The current time
     * @return True if the automation should be processed
     */
    private static Boolean shouldProcessAutomation(Communication_Automation__c automation, DateTime currentTime) {
        if (automation.Execution_Time__c == null) {
            return false;
        }

        // Extract hour and minute from execution time
        Integer executionHour = automation.Execution_Time__c.hour();
        Integer executionMinute = automation.Execution_Time__c.minute();

        // Check if current time matches execution time
        Boolean timeMatches = (currentTime.hour() == executionHour && currentTime.minute() == executionMinute);

        if (!timeMatches) {
            return false;
        }

        // Check frequency constraints
        if (automation.Schedule_Frequency__c == 'Once') {
            // For "Once" frequency, check if it's the exact date and time
            // Also ensure it hasn't been executed before (Last_Execution_Time__c should be null)
            Boolean dateTimeMatches =
                currentTime.year() == automation.Execution_Time__c.year() &&
                currentTime.month() == automation.Execution_Time__c.month() &&
                currentTime.day() == automation.Execution_Time__c.day() &&
                currentTime.hour() == executionHour &&
                currentTime.minute() == executionMinute;

            // Only process if it's the exact time AND hasn't been executed before
            return dateTimeMatches && automation.Last_Execution_Time__c == null;
        } else if (automation.Schedule_Frequency__c == 'Daily') {
            return true; // Run every day at the specified time
        } else if (automation.Schedule_Frequency__c == 'Weekly') {
            // Run once per week on the same day of week
            return true; // For now, run every day. Can be enhanced to check specific day
        } else if (automation.Schedule_Frequency__c == 'Monthly') {
            // Run once per month on the same day
            return currentTime.day() == automation.Execution_Time__c.day();
        } else if (automation.Schedule_Frequency__c == 'On Demand') {
            return false; // On demand automations are triggered manually
        }

        return false;
    }

    /**
     * @description Gets target records based on automation criteria
     * @param automation The automation configuration
     * @return List of target records
     */
    private static List<SObject> getTargetRecords(Communication_Automation__c automation) {
        try {
            String targetObject = automation.Target_Object__c;
            String whereClause = automation.Where_Clause__c;

            // Build the SOQL query
            String query = 'SELECT Id, Name';

            // Add fields based on automation type
            if (!automation.Email_Automations__r.isEmpty()) {
                Email_Automation__c emailAuto = automation.Email_Automations__r[0];
                if (String.isNotBlank(emailAuto.Contact_Field__c)) {
                    query += ', ' + emailAuto.Contact_Field__c;
                }
            }

            if (!automation.SMS_Automations__r.isEmpty()) {
                SMS_Automation__c smsAuto = automation.SMS_Automations__r[0];
                if (String.isNotBlank(smsAuto.Phone_Field__c)) {
                    query += ', ' + smsAuto.Phone_Field__c;
                }
            }

            if (!automation.Task_Automations__r.isEmpty()) {
                Task_Automation__c taskAuto = automation.Task_Automations__r[0];
                if (String.isNotBlank(taskAuto.Assignee_Field__c)) {
                    query += ', ' + taskAuto.Assignee_Field__c;
                }
            }

            query += ' FROM ' + targetObject;

            if (String.isNotBlank(whereClause)) {
                query += ' WHERE ' + whereClause;
            }

            return Database.query(query);
        } catch (Exception e) {
            return new List<SObject>();
        }
    }

    /**
     * @description Processes email automation
     * @param automation The automation configuration
     * @param targetRecords The target records to process
     */
    private static void processEmailAutomation(Communication_Automation__c automation, List<SObject> targetRecords) {
        if (automation.Email_Automations__r.isEmpty()) {
            return;
        }

        Email_Automation__c emailAuto = automation.Email_Automations__r[0];

        // TODO: Implement email sending logic
    }

    /**
     * @description Processes SMS automation
     * @param automation The automation configuration
     * @param targetRecords The target records to process
     */
    private static void processSMSAutomation(Communication_Automation__c automation, List<SObject> targetRecords) {
        if (automation.SMS_Automations__r.isEmpty()) {
            return;
        }

        SMS_Automation__c smsAuto = automation.SMS_Automations__r[0];

        // TODO: Implement SMS sending logic
    }

    /**
     * @description Processes task automation
     * @param automation The automation configuration
     * @param targetRecords The target records to process
     */
    private static void processTaskAutomation(Communication_Automation__c automation, List<SObject> targetRecords) {
        if (automation.Task_Automations__r.isEmpty()) {
            return;
        }

        Task_Automation__c taskAuto = automation.Task_Automations__r[0];

        // TODO: Implement task creation logic
    }
}
