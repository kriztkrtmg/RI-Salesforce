/**
 * @description Builder class for creating payloads for AI email composition.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_AIEmailComposerPayloadBuilder {
    private String userIntent;
    private String currentEmailDraft;
    private String policyId;

    /**
     * @description Constructor for RI_AIEmailComposerPayloadBuilder.
     * @param userIntent The user's intent for the email.
     * @param policyId The ID of the policy to generate content for.
     */
    public RI_AIEmailComposerPayloadBuilder(String userIntent, String policyId) {
        this.userIntent = userIntent;
        this.policyId = policyId;
        this.currentEmailDraft = '';
    }

    /**
     * @description Constructor with current email draft.
     * @param userIntent The user's intent for the email.
     * @param policyId The ID of the policy to generate content for.
     * @param currentEmailDraft Current email draft content.
     */
    public RI_AIEmailComposerPayloadBuilder(String userIntent, String policyId, String currentEmailDraft) {
        this(userIntent, policyId);
        this.currentEmailDraft = currentEmailDraft != null ? currentEmailDraft : '';
    }

    /**
     * @description Builds the payload for AI email composition.
     * @return RI_AIEmailComposerPayload The constructed payload.
     */
    public RI_AIEmailComposerPayload build() {
        // Get the current user's role
        String userRole = getUserRole();

        // Create a new payload with the mandatory fields
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload(
            this.userIntent,
            userRole,
            this.currentEmailDraft
        );

        // Add context objects if available
        if (String.isNotBlank(this.policyId)) {
            addPolicyContext(payload);
            addAccountContext(payload);
            addOpenTasksContext(payload);
            addCallLogContext(payload);
            addEmailContext(payload);
            addSMSContext(payload);
        }

        return payload;
    }

    /**
     * @description Gets the current user's role from Salesforce.
     * @return String The user's role name or a default role.
     */
    private String getUserRole() {
        try {
            User currentUser = [
                SELECT Id, UserRole.Name, Profile.Name
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            // Return the user role name if available, otherwise use profile name
            if (currentUser.UserRole != null && String.isNotBlank(currentUser.UserRole.Name)) {
                return currentUser.UserRole.Name;
            } else if (String.isNotBlank(currentUser.Profile.Name)) {
                return currentUser.Profile.Name;
            } else {
                return 'User'; // Default fallback
            }
        } catch (Exception e) {
            Logger.error('Error getting user role: ' + e.getMessage());
            return 'User'; // Default fallback
        }
    }

    /**
     * @description Adds policy context to the payload.
     * @param payload The payload to add context to.
     */
    private void addPolicyContext(RI_AIEmailComposerPayload payload) {
        try {
            List<VRNA__Policy__c> policies = [
                SELECT
                    Id,
                    Name,
                    VRNA__Policy_Number__c,
                    VRNA__Policy_Type__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Status__c,
                    VRNA__Initial_Premium_Amount__c,
                    VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :this.policyId
                LIMIT 1
            ];

            if (!policies.isEmpty()) {
                payload.addContextObject('policy', policies[0]);
            }
        } catch (Exception e) {
            Logger.error('Error adding policy context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds account context to the payload.
     * @param payload The payload to add context to.
     */
    private void addAccountContext(RI_AIEmailComposerPayload payload) {
        try {
            List<VRNA__Policy__c> policies = [
                SELECT
                    VRNA__Account__r.Id,
                    VRNA__Account__r.Name,
                    VRNA__Account__r.BillingAddress,
                    VRNA__Account__r.Phone,
                    VRNA__Account__r.VRNA__Email__c,
                    VRNA__Account__r.Type
                FROM VRNA__Policy__c
                WHERE Id = :this.policyId
                LIMIT 1
            ];

            if (!policies.isEmpty() && policies[0].VRNA__Account__r != null) {
                payload.addContextObject('account', policies[0].VRNA__Account__r);
            }
        } catch (Exception e) {
            Logger.error('Error adding account context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds open tasks context to the payload.
     * @param payload The payload to add context to.
     */
    private void addOpenTasksContext(RI_AIEmailComposerPayload payload) {
        try {
            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :this.policyId
                LIMIT 1
            ];

            if (!policies.isEmpty()) {
                List<Task> openTasks = [
                    SELECT Id, Subject, Description, Priority, Status, ActivityDate, WhatId, WhoId
                    FROM Task
                    WHERE WhatId = :policies[0].Id AND Status != 'Completed' AND Status != 'Closed'
                    ORDER BY CreatedDate DESC
                    LIMIT 10
                ];

                if (!openTasks.isEmpty()) {
                    payload.addContextObject('open_tasks', openTasks);
                }
            }
        } catch (Exception e) {
            Logger.error('Error adding open tasks context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds call log context to the payload.
     * @param payload The payload to add context to.
     */
    private void addCallLogContext(RI_AIEmailComposerPayload payload) {
        try {
            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :this.policyId
                LIMIT 1
            ];

            if (!policies.isEmpty()) {
                Date sevenDaysAgo = Date.today().addDays(-7);
                List<Task> callLogs = [
                    SELECT Id, Subject, Description, CallDurationInSeconds, CallType, CallDisposition, CreatedDate
                    FROM Task
                    WHERE WhatId = :policies[0].Id AND CallType != NULL AND CreatedDate >= :sevenDaysAgo
                    ORDER BY CreatedDate DESC
                    LIMIT 10
                ];

                if (!callLogs.isEmpty()) {
                    payload.addContextObject('call_log', callLogs);
                }
            }
        } catch (Exception e) {
            Logger.error('Error adding call log context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds email context to the payload.
     * @param payload The payload to add context to.
     */
    private void addEmailContext(RI_AIEmailComposerPayload payload) {
        try {
            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :this.policyId
                LIMIT 1
            ];

            if (!policies.isEmpty()) {
                Date sevenDaysAgo = Date.today().addDays(-7);
                List<EmailMessage> recentEmails = [
                    SELECT Id, Subject, TextBody, HtmlBody, MessageDate, FromAddress, ToAddress, RelatedToId
                    FROM EmailMessage
                    WHERE RelatedToId = :policies[0].Id AND MessageDate >= :sevenDaysAgo
                    ORDER BY MessageDate DESC
                    LIMIT 10
                ];

                if (!recentEmails.isEmpty()) {
                    payload.addContextObject('email', recentEmails);
                }
            }
        } catch (Exception e) {
            Logger.error('Error adding email context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds SMS context to the payload.
     * @param payload The payload to add context to.
     */
    private void addSMSContext(RI_AIEmailComposerPayload payload) {
        try {
            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :this.policyId
                LIMIT 1
            ];

            if (!policies.isEmpty()) {
                Date sevenDaysAgo = Date.today().addDays(-7);
                // Note: Replace with actual SMS object if available
                // This is a placeholder for SMS functionality
                List<Task> smsTasks = [
                    SELECT Id, Subject, Description, CreatedDate
                    FROM Task
                    WHERE WhatId = :policies[0].Id AND Subject LIKE '%SMS%' AND CreatedDate >= :sevenDaysAgo
                    ORDER BY CreatedDate DESC
                    LIMIT 10
                ];

                if (!smsTasks.isEmpty()) {
                    payload.addContextObject('sms', smsTasks);
                }
            }
        } catch (Exception e) {
            Logger.error('Error adding SMS context: ' + e.getMessage());
        }
    }
}
