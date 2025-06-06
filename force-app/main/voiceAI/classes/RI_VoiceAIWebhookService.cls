/**
 * @class RI_VoiceAIWebhookService
 * @description
 * This service class orchestrates the end-to-end process of sending a Voice AI webhook
 * triggered by cancellation-related emails in Salesforce.
 *
 * It is typically invoked by a Queueable job that processes batches of `EmailMessage` records.
 *
 * The service performs the following steps:
 * 1. Retrieves the related policy (`VRNA__Policy__c`) based on the `EmailMessage.RelatedToId`.
 * 2. Fetches related metadata such as `Task` and `VRNA__Task_Audit_Trail__c`.
 * 3. Builds the webhook payload using `RI_VoiceAIPayloadFactory`.
 * 4. Sends the payload to the external Voice AI service via `RI_VoiceAIAdapter`.
 * 5. Logs the webhook response in a custom `RI_Event__c` object using `RI_EventLogger`.
 * 6. Updates the `EmailMessage` record to indicate processing status or capture any errors.
 *
 * @author Ranjan
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_VoiceAIWebhookService {
    /**
     * @class TaskInfoWrapper
     * @description
     * Wrapper class to hold task-related metadata such as cancellation comments or notices.
     * Currently serves as a placeholder with potential for future enrichment.
     */
    public class TaskInfoWrapper {
        public String notice;
        public String comments;
    }

    /**
     * @method processCallWebhook
     * @description
     * Entry point to process a single `EmailMessage`. It retrieves the related policy,
     * enriches it with optional task data, constructs the payload, and triggers
     * an asynchronous webhook call.
     *
     * @param email The `EmailMessage` record initiating the webhook process.
     * @throws VoiceAIWebhookException If the related policy is missing or any failure occurs.
     *
     * @example
     * RI_VoiceAIWebhookService.processCallWebhook(emailMessage);
     */
    public static void processCallWebhook(EmailMessage email) {
        try {
            // Get related policy
            VRNA__Policy__c policy = getRelatedPolicy(email.RelatedToId);
            if (policy == null) {
                throw new VoiceAIWebhookException('No related Policy found for email: ' + email.Id);
            }

            // Get related task info
            TaskInfoWrapper taskInfoWrapper = getRelatedTaskInfo(policy.Id);

            // Build payload
            RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(
                email,
                policy,
                taskInfoWrapper
            );

            // Process webhook asynchronously
            processWebhookAsync(email.Id, JSON.serialize(payload));
        } catch (VoiceAIWebhookException e) {
            Logger.error('Error processing webhook for email ' + email.Id + ': ' + e.getMessage());
            Logger.saveLog();
            throw e;
        } catch (Exception e) {
            Logger.error('Error processing webhook for email ' + email.Id + ': ' + e.getMessage());
            Logger.saveLog();
            throw new VoiceAIWebhookException('Error processing webhook: ' + e.getMessage());
        }
    }

    /**
     * @method processWebhookAsync
     * @description
     * Asynchronous method to send the webhook request and update the email with result logs.
     * Handles callout via `RI_VoiceAIAdapter` and response logging via `RI_EventLogger`.
     *
     * @param emailId The Id of the `EmailMessage` record being processed.
     * @param payloadJson The serialized JSON payload to be sent to the Voice AI service.
     */
    @Future(callout=true)
    private static void processWebhookAsync(Id emailId, String payloadJson) {
        try {
            RI_VoiceAIPayloadFactory.VoiceAIPayload payload = (RI_VoiceAIPayloadFactory.VoiceAIPayload) JSON.deserialize(
                payloadJson,
                RI_VoiceAIPayloadFactory.VoiceAIPayload.class
            );

            RI_VoiceAIResponseWrapper response = RI_VoiceAIAdapter.sendWebhook(payload);

            EmailMessage email = [
                SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
                FROM EmailMessage
                WHERE Id = :emailId
            ];

            RI_EventLogger.logWebhookResult(email, response);

            // Mark the email as processed
            email.Is_Webhook_Triggered__c = true;
            update email;
        } catch (Exception e) {
            Logger.error('Error in async webhook processing for email ' + emailId + ': ' + e.getMessage());
            Logger.saveLog();
            // Don't throw the exception as it would be lost in the async context
            // Instead, log it and update the email with error status
            try {
                EmailMessage email = [
                    SELECT Id, Subject, MessageDate, RelatedToId, Is_Webhook_Triggered__c, Webhook_Error__c
                    FROM EmailMessage
                    WHERE Id = :emailId
                ];
                email.Is_Webhook_Triggered__c = false;
                email.Webhook_Error__c = e.getMessage();
                update email;
            } catch (Exception updateError) {
                Logger.error('Error updating email status for ' + emailId + ': ' + updateError.getMessage());
                Logger.saveLog();
            }
        }
    }

    /**
     * @method getRelatedPolicy
     * @description
     * Queries the related `VRNA__Policy__c` record using the given Id.
     * Includes key fields such as policy number, account info, and agency details.
     *
     * @param policyId The Id of the policy record to fetch.
     * @return VRNA__Policy__c The policy record or `null` if not found.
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
                VRNA__Account__r.Normalized_Phone_Number__c,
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
     * Returns metadata related to a recent cancellation task linked to the given policy.
     * Fetches cancellation audit comments if available.
     *
     * @param policyId The Id of the policy to search for task info.
     * @return TaskInfoWrapper Metadata wrapper with optional `notice` and `comments`.
     */
    private static TaskInfoWrapper getRelatedTaskInfo(Id policyId) {
        TaskInfoWrapper taskInfoWrapper = new TaskInfoWrapper();

        Task task = getRelatedCancellationTask(policyId);
        if (task != null) {
            taskInfoWrapper.notice = null; // TODO: Implement logic to extract notice document
            VRNA__Task_Audit_Trail__c taskAuditTrail = getRelatedTaskAuditTrail(task.Id);
            if (taskAuditTrail != null) {
                taskInfoWrapper.comments = taskAuditTrail.VRNA__Audit_Trail__c.replaceAll('\\s+', '');
            }
        }

        return taskInfoWrapper;
    }

    /**
     * @method getRelatedCancellationTask
     * @description
     * Retrieves the most recent `Task` related to cancellation using RecordType `Save_Cancellation`.
     *
     * @param policyId The policy Id linked to the task.
     * @return Task The most recent related cancellation task or `null` if not found.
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
     * Retrieves the latest `VRNA__Task_Audit_Trail__c` entry for a given task.
     *
     * @param taskId The task Id whose audit trail is to be retrieved.
     * @return VRNA__Task_Audit_Trail__c The related audit trail or `null` if not found.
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
     * Custom exception class for Voice AI webhook processing errors.
     * Used to explicitly signal failure scenarios like missing policy records.
     */
    public class VoiceAIWebhookException extends Exception {
    }
}
