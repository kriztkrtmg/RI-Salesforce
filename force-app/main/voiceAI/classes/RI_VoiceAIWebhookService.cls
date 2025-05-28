/**
 * @class RI_VoiceAIWebhookService
 * @description
 * This service class orchestrates the complete process of sending a Voice AI webhook call
 * triggered by specific cancellation-related emails.
 *
 * The service performs the following steps:
 * 1. Retrieves the related policy record.
 * 2. Builds the webhook payload.
 * 3. Sends the payload to the external Voice AI service.
 * 4. Logs the response to the Event object.
 * 5. Marks the EmailMessage as processed.
 *
 * Designed to be invoked by a Queueable job that processes batches of EmailMessages.
 *
 * @author Ranjan
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_VoiceAIWebhookService {
    /**
     * @class TaskInfoWrapper
     * @description
     * Simple data structure to hold task-related metadata (currently placeholder).
     */
    public class TaskInfoWrapper {
        public String notice;
        public String comments;
    }

    /**
     * @method processCallWebhook
     * @description
     * Processes a single `EmailMessage` by extracting the related policy, constructing
     * the payload, sending the webhook, and logging the result.
     *
     * @param email The email record triggering the webhook process.
     * @throws VoiceAIWebhookException If the policy is missing or any other step fails.
     *
     * @example
     * RI_VoiceAIWebhookService.processCallWebhook(emailMessage);
     */
    public static void processCallWebhook(EmailMessage email) {
        try {
            // Get the related Policy record
            VRNA__Policy__c policy = getRelatedPolicy(email.RelatedToId);

            if (policy == null) {
                throw new VoiceAIWebhookException('No related Policy found for email: ' + email.Id);
            }

            TaskInfoWrapper taskInfoWrapper = getRelatedTaskInfo(policy.Id);

            // Build the webhook payload
            RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(
                email,
                policy,
                taskInfoWrapper
            );

            // Process the webhook asynchronously
            processWebhookAsync(email.Id, JSON.serialize(payload));
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error processing webhook for email ' + email.Id + ': ' + e.getMessage());
            throw new VoiceAIWebhookException('Error processing webhook: ' + e.getMessage());
        }
    }

    /**
     * @method processWebhookAsync
     * @description
     * Asynchronously processes the webhook callout and updates the email record.
     *
     * @param emailId The ID of the email being processed
     * @param payloadJson The serialized webhook payload
     */
    @Future(callout=true)
    private static void processWebhookAsync(Id emailId, String payloadJson) {
        try {
            // Deserialize the payload
            RI_VoiceAIPayloadFactory.VoiceAIPayload payload = (RI_VoiceAIPayloadFactory.VoiceAIPayload) JSON.deserialize(
                payloadJson,
                RI_VoiceAIPayloadFactory.VoiceAIPayload.class
            );

            // Send the webhook
            RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);

            // Get the email record
            EmailMessage email = [
                SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
                FROM EmailMessage
                WHERE Id = :emailId
            ];

            // Log the result
            RI_EventLogger.logWebhookResult(email, response);

            // Mark the email as processed
            email.Is_Webhook_Triggered__c = true;
            update email;
        } catch (Exception e) {
            System.debug(
                LoggingLevel.ERROR,
                'Error in async webhook processing for email ' + emailId + ': ' + e.getMessage()
            );
            // Don't throw the exception as it would be lost in the async context
            // Instead, log it and update the email with error status
            try {
                EmailMessage email = [
                    SELECT Id, Is_Webhook_Triggered__c, Webhook_Error__c, MessageDate, RelatedToId
                    FROM EmailMessage
                    WHERE Id = :emailId
                ];
                email.Is_Webhook_Triggered__c = false;
                email.Webhook_Error__c = e.getMessage();
                update email;
            } catch (Exception updateError) {
                System.debug(
                    LoggingLevel.ERROR,
                    'Error updating email status for ' + emailId + ': ' + updateError.getMessage()
                );
            }
        }
    }

    /**
     * @method getRelatedPolicy
     * @description
     * Queries and returns the policy related to the provided policy ID.
     *
     * @param policyId The ID of the VRNA__Policy__c record.
     * @return VRNA__Policy__c The corresponding policy, or null if not found.
     */
    private static VRNA__Policy__c getRelatedPolicy(Id policyId) {
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                VRNA__Policy_Number__c,
                VRNA__Status__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Policy_Type__c,
                VRNA__Billing_Company__r.Payment_Link__c,
                Payment_Type__c,
                Pay_Mode__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.Phone,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Cancellation_Date__c,
                VRNA__Cancellation_Reason__c,
                VRNA__Branch__c,
                Agency_Phones__c,
                Agency_Timings__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        return policies.isEmpty() ? null : policies[0];
    }

    /**
     * @method getRelatedTaskInfo
     * @description
     * Returns task-related metadata. Placeholder for future enrichment.
     *
     * @param policyId The ID of the policy to retrieve task-related info for.
     * @return TaskInfoWrapper Task metadata (currently returns empty).
     */
    private static TaskInfoWrapper getRelatedTaskInfo(Id policyId) {
        TaskInfoWrapper taskInfoWrapper = new TaskInfoWrapper();

        Task task = getRelatedCancellationTask(policyId);
        if (task != null) {
            taskInfoWrapper.notice = null; // TODO: Get the notice document from the task in the next iteration
            VRNA__Task_Audit_Trail__c taskAuditTrail = getRelatedTaskAuditTrail(task.Id);
            if (taskAuditTrail != null) {
                taskInfoWrapper.comments = taskAuditTrail.VRNA__Audit_Trail__c;
            }
        }

        return taskInfoWrapper;
    }

    /**
     * @method getRelatedCancellationTask
     * @description
     * Returns the most recent cancellation task related to the provided policy ID.
     *
     * @param policyId The ID of the policy to retrieve the cancellation task for.
     * @return Task The most recent cancellation task, or null if not found.
     */
    private static Task getRelatedCancellationTask(Id policyId) {
        List<Task> tasks = [
            SELECT Id
            FROM Task
            WHERE WhatId = :policyId AND RecordType.DeveloperName = 'Save_Cancellation'
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        return tasks.isEmpty() ? null : tasks[0];
    }

    /**
     * @method getRelatedTaskAuditTrail
     * @description
     * Returns the most recent task audit trail related to the provided task ID.
     *
     * @param taskId The ID of the task to retrieve the audit trail for.
     * @return VRNA__Task_Audit_Trail__c The most recent task audit trail, or null if not found.
     */
    private static VRNA__Task_Audit_Trail__c getRelatedTaskAuditTrail(Id taskId) {
        List<VRNA__Task_Audit_Trail__c> taskAuditTrails = [
            SELECT Id, VRNA__Audit_Trail__c
            FROM VRNA__Task_Audit_Trail__c
            WHERE VRNA__Task_ID__c = :taskId
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        return taskAuditTrails.isEmpty() ? null : taskAuditTrails[0];
    }

    /**
     * @class VoiceAIWebhookException
     * @description
     * Custom exception to wrap webhook-specific errors.
     */
    public class VoiceAIWebhookException extends Exception {
    }
}
