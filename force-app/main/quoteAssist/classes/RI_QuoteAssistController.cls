/**
 * @description This class is used to create a Quote Assist task for a policy.
 * It will create a new task if one does not exist, or update an existing task if one does.
 * It will also create a remarketing shell if one is needed.
 *
 * @author Ranjan Koirala
 * @date 2025-08-13
 * @group Quote Assist
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_QuoteAssistController {
    private static final Id QUOTE_ASSIST_TASK_RECORD_TYPE_ID = UTILS_RecordTypeCache.getRecordTypeId(
        'Task',
        'Quote_Assist_Task'
    );
    private static final String TASK_SUBJECT_PREFIX = 'Quote Assist Request - ';
    private static final String QUOTE_ASSIST_TYPE = 'Quote Assist Request';
    private static final Integer SLA_HOURS = 24;

    @AuraEnabled
    /**
     * @description Creates a Quote Assist task for a policy
     * @param policyId The ID of the policy to create a task for
     * @param quoteSpecialistId The ID of the quote specialist to assign the task to
     * @param supportType The type of support requested
     * @param carriersRequested The carriers requested
     * @param additionalInfo Additional information
     * @param fileDataJson JSON string containing document IDs
     * @return The ID of the created task
     */
    public static Id processQuoteAssist(
        String policyId,
        String quoteSpecialistId,
        String supportType,
        String carriersRequested,
        String additionalInfo,
        String fileDataJson
    ) {
        Id taskId = null;
        try {
            // Get policy details
            VRNA__Policy__c policy = getPolicyDetails(policyId);

            // Determine target record for task creation and document attachment
            Id targetRecordId = determineTargetRecord(policy);

            // Persist the selected Quote Specialist on the target policy/shell
            updateTargetPolicyQuoteSpecialist(targetRecordId, quoteSpecialistId);

            // Remove existing Quote Assist/Remarket tasks
            removeExistingTasks(policyId, targetRecordId);

            // Create Quote Assist task
            Task quoteAssistTask = createQuoteAssistTask(
                policy,
                quoteSpecialistId,
                supportType,
                carriersRequested,
                additionalInfo,
                targetRecordId
            );

            // Link documents if provided
            RI_QuoteAssistDocumentService.linkDocumentsIfProvided(quoteAssistTask.Id, fileDataJson, policyId);

            taskId = quoteAssistTask.Id;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating Quote Assist task: ' + e.getMessage());
        }

        return taskId;
    }

    /**
     * @description Gets policy details with necessary fields
     * @param policyId The policy ID
     * @return VRNA__Policy__c The policy record
     */
    private static VRNA__Policy__c getPolicyDetails(Id policyId) {
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            List<VRNA__Policy__c> policies = [
                SELECT
                    Id,
                    Name,
                    VRNA__Status__c,
                    RecordType.DeveloperName,
                    VRNA__Superseded_By__c,
                    VRNA__Superseded_By__r.RecordType.DeveloperName,
                    VRNA__Superseded_By__r.VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (policies.isEmpty()) {
                throw new AuraHandledException('Policy not found.');
            }

            return policies[0];
        } else {
            throw new AuraHandledException('You do not have access to this policy.');
        }
    }

    /**
     * @description Determines the target record for task creation based on business rules
     * @param policy The policy record
     * @return Id The target record ID (policy or shell)
     */
    private static Id determineTargetRecord(VRNA__Policy__c policy) {
        String rt = policy.RecordType.DeveloperName;
        // Prospective and Remarket: use same policy
        if (rt.startsWith('Prospective_') || rt.startsWith('Remarket')) {
            return policy.Id;
        }
        // Written: use superseding if exists; else create shell and use it
        if (rt.startsWith('Written_')) {
            if (policy.VRNA__Superseded_By__c != null) {
                return policy.VRNA__Superseded_By__c;
            }
            return createRemarketShell(policy.Id);
        }
        // Fallback: use policy
        return policy.Id;
    }

    /**
     * @description Creates a remarket shell for the given policy
     * @param policyId The policy ID
     * @return Id The created remarket shell ID
     */
    private static Id createRemarketShell(Id policyId) {
        try {
            // Use existing remarket shell creation logic
            return RI_RemarketController.createRemarketingShell(policyId);
        } catch (Exception e) {
            throw new AuraHandledException('Error creating remarket shell: ' + e.getMessage());
        }
    }

    /**
     * @description Removes existing Quote Assist/Remarket tasks for the policy
     * @param policyId The policy ID
     * @param targetRecordId The target record ID
     */
    private static void removeExistingTasks(Id policyId, Id targetRecordId) {
        if (Schema.sObjectType.Task.isAccessible() && Schema.sObjectType.Task.isUpdateable()) {
            // Get the policy to check if it's a Written record type
            VRNA__Policy__c policy = getPolicyDetails(policyId);

            // For Written policies, we need to check both the original policy and any remarket shells
            Set<Id> recordIdsToCheck = new Set<Id>{ policyId, targetRecordId };

            // If this is a Written policy and we're creating a new remarket shell,
            // also check for existing remarket shells that might have tasks
            if (policy.RecordType.DeveloperName.startsWith('Written_')) {
                List<VRNA__Policy__c> existingRemarketShells = [
                    SELECT Id
                    FROM VRNA__Policy__c
                    WHERE VRNA__Prior_Expired_Policy__c = :policyId AND RecordType.DeveloperName LIKE 'Remarket%'
                ];
                for (VRNA__Policy__c shell : existingRemarketShells) {
                    recordIdsToCheck.add(shell.Id);
                }
            }

            List<Task> existingTasks = [
                SELECT Id, Status
                FROM Task
                WHERE
                    WhatId IN :recordIdsToCheck
                    AND (Subject LIKE 'Quote Assist Request%'
                    OR Subject LIKE 'Remarket Request%')
                    AND Status NOT IN ('Completed - Won', 'Completed - Lost', 'Completed - Back to Agent')
            ];

            if (!existingTasks.isEmpty()) {
                // Update status to completed instead of deleting to preserve history
                for (Task task : existingTasks) {
                    task.Status = 'Completed - Back to Agent';
                }
                update existingTasks;
            }
        }
    }

    /**
     * @description Creates a new Quote Assist task
     * @param policy The policy record
     * @param quoteSpecialistId The quote specialist ID
     * @param supportType The support type
     * @param carriersRequested The carriers requested
     * @param additionalInfo Additional information
     * @param targetRecordId The target record ID
     * @return Task The created task
     */
    private static Task createQuoteAssistTask(
        VRNA__Policy__c policy,
        String quoteSpecialistId,
        String supportType,
        String carriersRequested,
        String additionalInfo,
        Id targetRecordId
    ) {
        Task quoteAssistTask = new Task();
        quoteAssistTask.RecordTypeId = QUOTE_ASSIST_TASK_RECORD_TYPE_ID;
        quoteAssistTask.WhatId = targetRecordId;
        quoteAssistTask.Subject = TASK_SUBJECT_PREFIX + policy.Name;
        quoteAssistTask.Description = additionalInfo;
        quoteAssistTask.Priority = 'High';
        quoteAssistTask.Status = 'Not Started';
        quoteAssistTask.Type = QUOTE_ASSIST_TYPE;
        quoteAssistTask.OwnerId = quoteSpecialistId;

        // Set custom fields
        quoteAssistTask.Support_Type__c = supportType;
        quoteAssistTask.Carriers_Requested__c = carriersRequested;

        // Set SLA to 24 hours
        quoteAssistTask.SLA_1__c = TFS_TaskSLAService.calculateTaskSL1(System.now(), SLA_HOURS, false);

        // Set activity date to SLA due date
        if (quoteAssistTask.SLA_1__c != null) {
            quoteAssistTask.ActivityDate = quoteAssistTask.SLA_1__c.date();
        }

        if (Schema.sObjectType.Task.isCreateable()) {
            insert quoteAssistTask;
        } else {
            throw new AuraHandledException('You do not have access to create a task.');
        }

        return quoteAssistTask;
    }

    private static void updateTargetPolicyQuoteSpecialist(Id targetRecordId, Id quoteSpecialistId) {
        if (targetRecordId == null || quoteSpecialistId == null || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        VRNA__Policy__c toUpdate = new VRNA__Policy__c(Id = targetRecordId, Quote_Specialist__c = quoteSpecialistId);
        update toUpdate;
    }
}
