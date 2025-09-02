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
    private static final Integer SLA_HOURS = 8; // SLA of 24 hrs -> 1 working day -> 8 hrs (working hours adjusted SLA hours)

    /**
     * @description Response wrapper for Quote Assist processing
     */
    public class QuoteAssistResponse {
        @AuraEnabled
        public Id taskId;
        @AuraEnabled
        public Id redirectRecordId;
        @AuraEnabled
        public String redirectType; // 'superseding', 'shell', 'same', 'warning'
        @AuraEnabled
        public String warningMessage;
        @AuraEnabled
        public Boolean shouldRedirect;

        /**
         * @description Constructor for QuoteAssistResponse
         * @param taskId The ID of the task
         * @param redirectRecordId The ID of the record to redirect to
         * @param redirectType The type of redirect
         * @param warningMessage The warning message
         */
        public QuoteAssistResponse(Id taskId, Id redirectRecordId, String redirectType, String warningMessage) {
            this.taskId = taskId;
            this.redirectRecordId = redirectRecordId;
            this.redirectType = redirectType;
            this.warningMessage = warningMessage;
            this.shouldRedirect = redirectRecordId != null;
        }
    }

    /**
     * @description Creates a Quote Assist task for a policy
     * @param policyId The ID of the policy to create a task for
     * @param quoteSpecialistId The ID of the quote specialist to assign the task to
     * @param supportType The type of support requested
     * @param carriersRequested The carriers requested
     * @param additionalInfo Additional information
     * @return QuoteAssistResponse The response containing task ID and redirect information
     */
    @AuraEnabled
    public static QuoteAssistResponse processQuoteAssist(
        String policyId,
        String quoteSpecialistId,
        String supportType,
        String carriersRequested,
        String additionalInfo
    ) {
        try {
            // Get policy details
            VRNA__Policy__c policy = getPolicyDetails(policyId);

            // Determine the action based on business rules
            QuoteAssistResponse response = determineAction(
                policy,
                quoteSpecialistId,
                supportType,
                carriersRequested,
                additionalInfo
            );

            return response;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating Quote Assist task: ' + e.getMessage());
        }
        return null;
    }

    /**
     * @description Determines the action to take based on business rules
     * @param policy The policy record
     * @param quoteSpecialistId The quote specialist ID
     * @param supportType The support type
     * @param carriersRequested The carriers requested
     * @param additionalInfo Additional information
     * @return QuoteAssistResponse The response with action details
     */
    private static QuoteAssistResponse determineAction(
        VRNA__Policy__c policy,
        String quoteSpecialistId,
        String supportType,
        String carriersRequested,
        String additionalInfo
    ) {
        String recordType = policy.RecordType.DeveloperName;

        // Case 1: Non-Written Policy - Create task on same policy, refresh current policy
        if (!recordType.startsWith('Written_')) {
            Id taskId = createQuoteAssistTask(
                policy,
                quoteSpecialistId,
                supportType,
                carriersRequested,
                additionalInfo,
                policy.Id
            );
            updateTargetPolicyQuoteSpecialist(policy.Id, quoteSpecialistId);
            return new QuoteAssistResponse(taskId, policy.Id, 'same', null);
        }

        // Case 2: Written Policy - Check for superseding policy
        if (policy.VRNA__Superseded_By__c != null) {
            VRNA__Policy__c supersedingPolicy = getSupersedingPolicyDetails(policy.VRNA__Superseded_By__c);
            String supersedingRecordType = supersedingPolicy.RecordType.DeveloperName;

            // Case 2a: Written Policy + Written Superseding - Show warning, redirect to superseding
            if (supersedingRecordType.startsWith('Written_')) {
                String warningMessage = 'This policy has been superseded by a Written policy. Please use the Quote Assist feature on the superseding policy instead.';
                return new QuoteAssistResponse(null, policy.VRNA__Superseded_By__c, 'warning', warningMessage);
            }

            // Case 2b: Written Policy + Non-Written Superseding - Create task on superseding policy
            Id taskId = createQuoteAssistTask(
                policy,
                quoteSpecialistId,
                supportType,
                carriersRequested,
                additionalInfo,
                policy.VRNA__Superseded_By__c
            );
            updateTargetPolicyQuoteSpecialist(policy.VRNA__Superseded_By__c, quoteSpecialistId);
            return new QuoteAssistResponse(taskId, policy.VRNA__Superseded_By__c, 'superseding', null);
        }

        // Case 3: Written Policy + No Superseding - Create renewal shell and task
        Id remarketShellId = createRemarketShell(policy.Id);
        try {
            Id taskId = createQuoteAssistTask(
                policy,
                quoteSpecialistId,
                supportType,
                carriersRequested,
                additionalInfo,
                remarketShellId
            );
            updateTargetPolicyQuoteSpecialist(remarketShellId, quoteSpecialistId);
            return new QuoteAssistResponse(taskId, remarketShellId, 'shell', null);
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating Quote Assist task: ' + e.getMessage());
            return new QuoteAssistResponse(null, null, null, null);
        }
    }

    /**
     * @description Gets policy details with necessary fields
     * @param policyId The policy ID
     * @return VRNA__Policy__c The policy record
     */
    private static VRNA__Policy__c getPolicyDetails(Id policyId) {
        VRNA__Policy__c policy = null;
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
                RI_ExceptionUtils.throwAuraHandledException('Policy not found.');
            }

            policy = policies[0];
        } else {
            RI_ExceptionUtils.throwAuraHandledException('You do not have access to this policy.');
        }

        return policy;
    }

    /**
     * @description Gets superseding policy details
     * @param supersedingPolicyId The superseding policy ID
     * @return VRNA__Policy__c The superseding policy record
     */
    private static VRNA__Policy__c getSupersedingPolicyDetails(Id supersedingPolicyId) {
        VRNA__Policy__c supersedingPolicy = null;
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            List<VRNA__Policy__c> policies = [
                SELECT Id, Name, VRNA__Status__c, RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE Id = :supersedingPolicyId
                LIMIT 1
            ];

            if (policies.isEmpty()) {
                RI_ExceptionUtils.throwAuraHandledException('Superseding policy not found.');
            }

            supersedingPolicy = policies[0];
        } else {
            RI_ExceptionUtils.throwAuraHandledException('You do not have access to the superseding policy.');
        }

        return supersedingPolicy;
    }

    /**
     * @description Creates a remarket shell for the given policy
     * @param policyId The policy ID
     * @return Id The created remarket shell ID
     */
    private static Id createRemarketShell(Id policyId) {
        Id remarketShellId = null;
        try {
            // Use existing remarket shell creation logic
            remarketShellId = RI_RemarketController.createRemarketingShell(policyId);
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating remarket shell: ' + e.getMessage());
        }

        return remarketShellId;
    }

    /**
     * @description Removes existing Quote Assist/Remarket tasks for the policy
     * @param policyId The policy ID
     * @param targetRecordId The target record ID
     */
    private static void removeExistingTasks(Id policyId, Id targetRecordId) {
        if (Schema.sObjectType.Task.isAccessible() && Schema.sObjectType.Task.isUpdateable()) {
            // For Written policies, we need to check both the original policy and any remarket shells
            Set<Id> recordIdsToCheck = new Set<Id>{ policyId, targetRecordId };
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
     * @return Id The created task ID
     */
    private static Id createQuoteAssistTask(
        VRNA__Policy__c policy,
        String quoteSpecialistId,
        String supportType,
        String carriersRequested,
        String additionalInfo,
        Id targetRecordId
    ) {
        // Remove existing tasks before creating new one
        removeExistingTasks(policy.Id, targetRecordId);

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
            RI_ExceptionUtils.throwAuraHandledException('You do not have access to create a task.');
        }

        return quoteAssistTask.Id;
    }

    /**
     * @description Updates the quote specialist on the target policy
     * @param targetRecordId The target record ID
     * @param quoteSpecialistId The quote specialist ID
     */
    private static void updateTargetPolicyQuoteSpecialist(Id targetRecordId, Id quoteSpecialistId) {
        if (targetRecordId == null || quoteSpecialistId == null || !Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            return;
        }

        VRNA__Policy__c toUpdate = new VRNA__Policy__c(Id = targetRecordId, Quote_Specialist__c = quoteSpecialistId);
        update toUpdate;
    }
}
