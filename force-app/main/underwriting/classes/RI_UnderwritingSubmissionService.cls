/**
 * @description Service class for handling underwriter submission status changes and notifications
 * @author Sumee
 * @group Underwriting
 * @last modified on 09-09-2025
 * @last modified by Sumee
 */
public with sharing class RI_UnderwritingSubmissionService {
    /**
     * @description Updates the status dates for the submission
     * @param submission Underwriting Submission record
     */
    public static void updateStatusDates(Underwriting_Submission__c submission) {
        switch on submission.Status__c {
            when 'Unclaimed' {
                // No specific date field for Unclaimed status
                Logger.debug('Unclaimed status - no date field to update for submission: ' + submission.Id);
            }
            when 'Reviewing' {
                submission.Reviewing_At__c = System.now();
                Logger.debug('Reviewing_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Presented' {
                submission.Presented_At__c = System.now();
                Logger.debug('Presented_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Needs Info' {
                submission.Rejected_Missing_Information_At__c = System.now();
                Logger.debug('Rejected_Missing_Information_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Quoting' {
                submission.Quoting_At__c = System.now();
                Logger.debug('Quoting_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Won' {
                submission.Won_At__c = System.now();
                Logger.debug('Won_At__c to be updated for submission: ' + submission.Id);
            }
            when 'Lost' {
                submission.Lost_At__c = System.now();
                Logger.debug('Lost_At__c to be updated for submission: ' + submission.Id);
            }
        }
        Logger.saveLog();
    }

    /**
     * @description Creates notes for submission status changes
     * @param submission Underwriting Submission record
     */
    public static void createNoteForStatusChange(Underwriting_Submission__c submission) {
        createNoteForSubmitter(submission);
        createNoteForOwner(submission);
    }

    /**
     * @description Creates note for the submitter
     * @param submission Underwriting Submission record
     */
    private static void createNoteForSubmitter(Underwriting_Submission__c submission) {
        Map<String, Object> paramsForSubmitter = new Map<String, Object>{
            'parentId' => submission.Policy__c,
            'title' => 'Underwriting Submission Update - ' + submission.Status__c,
            'content' => submission.Required_Information__c,
            'priority' => 'High'
        };
        RI_NotesController.saveNoteRecord(paramsForSubmitter);
        Logger.debug('Underwriting Submission Note created for policy: ' + submission.Policy__c);
        Logger.saveLog();
    }

    /**
     * @description Creates note for the owner
     * @param submission Underwriting Submission record
     */
    private static void createNoteForOwner(Underwriting_Submission__c submission) {
        Map<String, Object> paramsForOwner = new Map<String, Object>{
            'parentId' => submission.Id,
            'title' => 'Sent to Submitter - ' + submission.Status__c,
            'content' => submission.Required_Information__c,
            'priority' => 'High'
        };
        try {
            RI_NotesController.saveNoteRecord(paramsForOwner);
            Logger.debug('Underwriting Submission Note created for submission: ' + submission.Id);
        } catch (Exception e) {
            Logger.error('Failed to create note for submission: ' + submission.Id + ' - ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Sends a custom notification to the submitter based on the status change
     * @param submission Underwriting Submission record
     */
    public static void sendStatusChangeNotification(Underwriting_Submission__c submission) {
        try {
            String policyName = getPolicyName(submission.Policy__c);
            String notifTypeName = getNotificationTypeName(submission.Status__c);
            String body = getNotificationBody(submission.Status__c, policyName);

            CustomNotificationType notifType = getNotificationType(notifTypeName);
            if (notifType == null) {
                return;
            }

            sendNotification(submission, notifType, body);
        } catch (Exception e) {
            Logger.error('Failed to send status change notification: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Gets the policy name for the given policy ID
     * @param policyId The policy ID
     * @return The policy name or empty string
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static String getPolicyName(Id policyId) {
        if (policyId == null || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return '';
        }

        try {
            VRNA__Policy__c policy = [SELECT Name FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1];
            return policy != null ? policy.Name : '';
        } catch (Exception e) {
            Logger.error('Failed to get policy name: ' + e.getMessage());
            return '';
        }
    }

    /**
     * @description Gets the notification type name based on status
     * @param status The submission status
     * @return The notification type name
     */
    private static String getNotificationTypeName(String status) {
        if (status == 'Won' || status == 'Lost') {
            return 'UnderWritingSubmissionClosed';
        }
        return 'UnderwritingSubmissionUpdate';
    }

    /**
     * @description Gets the notification body based on status
     * @param status The submission status
     * @param policyName The policy name
     * @return The notification body
     */
    private static String getNotificationBody(String status, String policyName) {
        if (status == 'Won' || status == 'Lost') {
            return 'Your submission for policy - \'' +
                policyName +
                '\' has been closed with status \'' +
                status +
                '\'.';
        } else if (status == 'Needs Info') {
            return 'A note has been added to your submission for policy - \'' +
                policyName +
                '\' requesting additional information.';
        } else {
            return 'The status of your submission for policy - \'' +
                policyName +
                '\' has changed to \'' +
                status +
                '\'.';
        }
    }

    /**
     * @description Gets the custom notification type
     * @param notifTypeName The notification type name
     * @return CustomNotificationType or null if not found
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static CustomNotificationType getNotificationType(String notifTypeName) {
        List<CustomNotificationType> notifTypes = [
            SELECT Id
            FROM CustomNotificationType
            WHERE DeveloperName = :notifTypeName
            LIMIT 1
        ];

        if (notifTypes.isEmpty()) {
            Logger.error('CustomNotificationType not found: ' + notifTypeName);
            return null;
        }

        return notifTypes[0];
    }

    /**
     * @description Sends the notification to the submitter
     * @param submission The submission record
     * @param notifType The notification type
     * @param body The notification body
     */
    private static void sendNotification(
        Underwriting_Submission__c submission,
        CustomNotificationType notifType,
        String body
    ) {
        Messaging.CustomNotification notif = new Messaging.CustomNotification();
        notif.setTitle('Underwriting Submission Update');
        notif.setBody(body);
        notif.setNotificationTypeId(notifType.Id);
        notif.setTargetId(submission.Policy__c);

        try {
            notif.send(new Set<String>{ submission.Submitted_By__c });
            Logger.debug('Underwriting Submission Notification sent to user: ' + submission.Submitted_By__c);
        } catch (Exception e) {
            Logger.error('Failed to send notification: ' + e.getMessage());
        }
    }

    /**
     * @description Helper method to create a task with the provided parameters
     * @param subject The task subject
     * @param description The task description
     * @param whatId The WhatId for the task (related record)
     * @param ownerId The OwnerId for the task
     * @param status The task status (defaults to 'Not Started')
     * @param priority The task priority (defaults to 'High')
     * @param activityDate The activity date (defaults to today)
     * @return The created Task record or null if creation failed
     */
    @SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
    private static Task createTask(
        String subject,
        String description,
        Id whatId,
        Id ownerId,
        String status,
        String priority,
        Date activityDate
    ) {
        if (!Schema.SObjectType.Task.isCreateable()) {
            Logger.error('Insufficient permissions to create Task records');
            Logger.saveLog();
            return null;
        }

        try {
            Task newTask = new Task();
            newTask.Subject = subject;
            newTask.Description = description;
            newTask.WhatId = whatId;
            newTask.OwnerId = ownerId;
            newTask.Status = status != null ? status : 'Not Started';
            newTask.Priority = priority != null ? priority : 'High';
            newTask.ActivityDate = activityDate != null ? activityDate : Date.today();

            insert newTask;
            Logger.debug('Task created successfully: ' + newTask.Id);
            Logger.saveLog();
            return newTask;
        } catch (Exception e) {
            Logger.error('Failed to create task: ' + e.getMessage());
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Creates a task when submission status changes to "Needs Info"
     * @param submission The Underwriting Submission record
     */
    public static void createNeedsInfoTask(Underwriting_Submission__c submission) {
        if (submission.Submitted_By__c == null || String.isBlank(submission.Required_Information__c)) {
            Logger.debug('Cannot create Needs Info task - Submitted_By__c or Required_Information__c is blank');
            Logger.saveLog();
            return;
        }

        createTask(
            'Underwriting Submission Update - Needs Info',
            submission.Required_Information__c,
            submission.Policy__c,
            submission.Submitted_By__c,
            'Not Started',
            'High',
            Date.today()
        );
    }

    /**
     * @description Creates tasks when agent submits response to required information
     * Creates tasks on both submission page and policy page
     * @param submission The Underwriting Submission record
     * @param agentResponse The response text from the agent
     */
    public static void createAgentResponseTask(Underwriting_Submission__c submission, String agentResponse) {
        if (submission.OwnerId == null || String.isBlank(agentResponse)) {
            Logger.debug('Cannot create Agent Response task - OwnerId or agentResponse is blank');
            Logger.saveLog();
            return;
        }

        // Task on Submission page
        Task submissionTask = createTask(
            'Required Information Response from Agent',
            agentResponse,
            submission.Id,
            submission.OwnerId,
            'Not Started',
            'High',
            Date.today()
        );

        // Task on Policy page
        Task policyTask = createTask(
            'Required Information Response from Agent',
            agentResponse,
            submission.Policy__c,
            submission.OwnerId,
            'Not Started',
            'High',
            Date.today()
        );

        if (submissionTask != null && policyTask != null) {
            Logger.debug(
                'Agent Response tasks created successfully - Submission Task: ' +
                    submissionTask.Id +
                    ', Policy Task: ' +
                    policyTask.Id
            );
        }
    }
}
