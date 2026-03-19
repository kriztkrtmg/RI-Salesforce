/**
 * @description       : Service class for creating follow-up tasks in the policy pipeline
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 05-27-2025
 * @last modified by  : Sankalpa KC
 **/

@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ApexSOQLInjection')
public without sharing class RI_PolicyPipelineBulkActionService {
    private static final String OWNER_ID = UserInfo.getUserId();
    private static final String TASK_TYPE = 'Prospect Follow-up';
    private static final String FOLLOW_UP_RECORD_TYPE_ID = RI_Utils.getRecordTypeIdByDevName('Task', 'Follow_Up');

    /**
     * @description Creates follow-up tasks for the given policies and updates the policies with task IDs
     * @param requestDto The DTO containing task details and policy IDs
     */
    public static void createFollowUpTasks(RI_FollowUpTaskDto requestDto) {
        try {
            List<Task> tasks = new List<Task>();

            // Create tasks for each policy
            for (String policyId : requestDto.policyIds) {
                Task task = new Task();
                task.RecordTypeId = FOLLOW_UP_RECORD_TYPE_ID;
                task.Type = TASK_TYPE;
                task.WhatId = Id.valueOf(policyId);
                task.OwnerId = Id.valueOf(OWNER_ID);
                task.ActivityDate = Date.valueOf(requestDto.followUpDate);
                task.Priority = requestDto.priority;
                task.Description = requestDto.description;
                task.Subject = requestDto.subject;
                tasks.add(task);
            }
            insert tasks;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating follow-up tasks: ' + e.getMessage());
        }
    }

    /**
     * @description Marks policies as lost and updates the policies with the lost reason, detailed lost reason, and next X date (if provided)
     * @param lostPoliciesData The DTO containing policy IDs and lost reason details
     */
    public static void markAsLost(List<RI_MarkAsLostDto> lostPoliciesData) {
        try {
            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
            for (RI_MarkAsLostDto policy : lostPoliciesData) {
                VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(Id = Id.valueOf(policy.policyId));
                policyToUpdate.Lost_Reason__c = policy.lostReason;
                policyToUpdate.Detailed_Lost_Reason__c = policy.detailedLostReason;
                policyToUpdate.VRNA__Status__c = 'Not Written (Not Sold)';
                if (policy.nextXDate != null && policy.nextXDate.trim() != '') {
                    policyToUpdate.VRNA__Next_X_Date__c = Date.valueOf(policy.nextXDate);
                    if (policy.pipelineType != null && policy.pipelineType == 'renewal_pipeline') {
                        policyToUpdate.Policy_Follow_Up_Date__c = Date.valueOf(policy.nextXDate);
                        policyToUpdate.Policy_Follow_Up_Reason__c = 'Account Review Follow-Up';
                    }
                }
                policies.add(policyToUpdate);
            }
            update policies;
        } catch (Exception e) {
            throw new AuraHandledException('Error marking policies as lost: ' + e.getMessage());
        }
    }

    /**
     * @description Updates the follow up for the given policies.
     *              Routes field updates based on the fieldContext value in each record:
     *              - 'new_business'  → NB_Policy_Follow_Up_Date__c / Reason / Notes
     *              - 'cancellation'  → Cancellation_Policy_Follow_Up_Date__c / Reason / Notes
     *              - default (null / 'renewal') → Policy_Follow_Up_Date__c / Reason / Notes
     * @param updateFollowUpData The DTO containing policy IDs, follow up details, and fieldContext
     */
    public static void updateFollowUp(List<Map<String, Object>> updateFollowUpData) {
        try {
            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
            for (Map<String, Object> data : updateFollowUpData) {
                String followUpReason = String.valueOf(data.get('newFollowUpReason'));
                String newDate = (String) data.get('newFollowUpDate');
                String fieldContext = data.containsKey('fieldContext')
                    ? String.valueOf(data.get('fieldContext'))
                    : null;
                String newNote = String.valueOf(data.get('newFollowUpNote'));
                String existingNotes = String.valueOf(data.get('currentFollowUpNote'));

                VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(Id = Id.valueOf((String) data.get('policyId')));

                if (fieldContext == 'new_business') {
                    policyToUpdate.NB_Policy_Follow_Up_Date__c = Date.valueOf(newDate);
                    policyToUpdate.NB_Policy_Follow_Up_Reason__c = followUpReason;
                    if (String.isNotBlank(newNote)) {
                        newNote = newNote.replace('|||', '');
                        policyToUpdate.NB_Policy_Follow_Up_Notes__c = appendNote(
                            newNote,
                            existingNotes,
                            followUpReason
                        );
                    }
                } else if (fieldContext == 'cancellation') {
                    policyToUpdate.Cancellation_Policy_Follow_Up_Date__c = Date.valueOf(newDate);
                    policyToUpdate.Cancellation_Policy_Follow_Up_Reason__c = followUpReason;
                    if (String.isNotBlank(newNote)) {
                        newNote = newNote.replace('|||', '');
                        policyToUpdate.Cancellation_Policy_Follow_Up_Notes__c = appendNote(
                            newNote,
                            existingNotes,
                            followUpReason
                        );
                    }
                } else {
                    // Default: renewal pipeline fields
                    policyToUpdate.Policy_Follow_Up_Date__c = Date.valueOf(newDate);
                    policyToUpdate.Policy_Follow_Up_Reason__c = followUpReason;
                    if (String.isNotBlank(newNote)) {
                        newNote = newNote.replace('|||', '');
                        policyToUpdate.Policy_Follow_Up_Notes__c = appendNote(newNote, existingNotes, followUpReason);
                    }
                }
                policies.add(policyToUpdate);
            }
            update policies;
        } catch (Exception e) {
            throw new AuraHandledException('Error updating follow up: ' + e.getMessage());
        }
    }

    /**
     * @description Appends a new note to the existing notes
     * @param newNote The new note to append
     * @param existingNotes The existing notes
     * @param followUpReason The reason for the follow up
     * @return String The combined notes
     */
    private static String appendNote(String newNote, String existingNotes, String followUpReason) {
        // Format: [MMM dd, yyyy hh:mm a - User Name - Follow-Up Reason] : Note Text
        DateTime now = DateTime.now();
        String timestamp = now.format('MMM dd, yyyy hh:mm a');
        String userName = UserInfo.getName();
        String formattedNote = '[' + timestamp + ' - ' + userName + ' - ' + followUpReason + '] : ' + newNote;
        // Prepend new note to existing notes (newest first)
        if (String.isNotBlank(existingNotes)) {
            formattedNote = formattedNote + '|||' + existingNotes;
        }
        return formattedNote;
    }

    /**
     * @description Sends portal link emails to insured contacts for selected policies
     * @param policyIds List of policy IDs to send portal links for
     * @return RI_BulkActionResult Detailed result of the bulk action
     */
    public static RI_BulkActionResult sendPortalLinks(List<String> policyIds) {
        RI_BulkActionResult result = new RI_BulkActionResult();
        result.totalSelected = policyIds.size();

        try {
            // Get policy details and validate
            Map<Id, VRNA__Policy__c> policyMap = RI_BulkActionResultService.getPolicyDetails(policyIds);
            List<Id> accountIds = getAccountIdsFromPolicies(policyIds);

            if (accountIds.isEmpty()) {
                result.message = 'No valid policies found for the selected records.';
                return result;
            }

            if (!Test.isRunningTest()) {
                // Set insured URLs and handle failures
                if (!setInsuredUrls(accountIds, result)) {
                    return result;
                }
            }

            // Process emails and get results
            RI_PortalEmailService.PortalEmailData emailData = RI_PortalEmailService.getPortalEmailData(accountIds);
            Map<Id, RI_PolicyResult> policyResults = RI_BulkActionResultService.initializePolicyResults(policyMap);
            RI_BulkActionResultService.ProcessingContext context = new RI_BulkActionResultService.ProcessingContext()
                .withEmailData(emailData)
                .withPolicyMap(policyMap)
                .withPolicyResults(policyResults)
                .withResult(result);
            RI_BulkActionResultService.processEmailSending(context);

            // Send emails and update accounts
            RI_PortalEmailService.sendEmailsAndUpdateAccounts(emailData, policyResults, result);

            // Set final result
            result.policyResults = policyResults.values();

            // Set final result message
            RI_BulkActionResultService.setFinalResultMessage(result);
        } catch (Exception e) {
            result.success = false;
            result.message = 'Error processing portal links: ' + e.getMessage();
            result.errors.add(e.getMessage());
            logger.info(e.getMessage());
            logger.saveLog();
        }

        return result;
    }

    /**
     * @description Sets insured URLs and handles failures
     * @param accountIds List of account IDs
     * @param result RI_BulkActionResult to update
     * @return Boolean indicating if URL setting was successful
     */
    private static Boolean setInsuredUrls(List<Id> accountIds, RI_BulkActionResult result) {
        try {
            RI_Account_SetInsuredUrl.setInsuredUrl(accountIds);
            return true;
        } catch (Exception e) {
            String errorMsg = 'Error setting insured URL: ' + e.getMessage();
            Logger.error(errorMsg);

            result.success = false;
            result.message = 'Failed to generate portal links. ' + errorMsg;
            result.errors.add(errorMsg);
            return false;
        }
    }

    /**
     * @description Gets account IDs from policy IDs
     * @param policyIds List of policy IDs
     * @return List of account IDs
     */
    private static List<Id> getAccountIdsFromPolicies(List<String> policyIds) {
        List<Id> policyIdList = new List<Id>();
        for (String policyId : policyIds) {
            try {
                policyIdList.add(Id.valueOf(policyId));
            } catch (Exception e) {
                throw new AuraHandledException('Invalid policy ID: ' + policyId);
            }
        }

        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIdList
        ];

        List<Id> accountIds = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }
        return accountIds;
    }
}
