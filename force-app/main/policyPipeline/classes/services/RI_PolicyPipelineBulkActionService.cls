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
                }
                policies.add(policyToUpdate);
            }
            update policies;
        } catch (Exception e) {
            throw new AuraHandledException('Error marking policies as lost: ' + e.getMessage());
        }
    }

    /**
     * @description Sends portal link emails to insured contacts for selected policies
     * @param policyIds List of policy IDs to send portal links for
     */
    public static void sendPortalLinks(List<String> policyIds) {
        try {
            List<Id> accountIds = getAccountIdsFromPolicies(policyIds);
            if (accountIds.isEmpty()) {
                return;
            }

            // Set the Customer App Link before processing emails
            try {
                RI_Account_SetInsuredUrl.setInsuredUrl(accountIds);
            } catch (Exception e) {
                Logger.error('Error setting insured URL: ' + e.getMessage());
            }

            PortalEmailData emailData = getPortalEmailData(accountIds);
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
            List<Account> accountsToUpdate = new List<Account>();

            // Process accounts and prepare emails
            for (Account acc : emailData.updatedAccounts) {
                if (shouldSendEmail(acc, emailData.accountToContactMap, emailData)) {
                    Contact receiver = emailData.accountToContactMap.get(acc.Id);
                    emailsToSend.add(createEmailMessage(acc, receiver, emailData));

                    // Mark the app link as sent
                    acc.Is_Insured_App_Link_Sent__c = true;
                    accountsToUpdate.add(acc);
                }
            }

            // Send emails and update accounts
            sendEmailsAndUpdateAccounts(emailsToSend, accountsToUpdate);
        } catch (Exception e) {
            throw new AuraHandledException('Error sending portal links: ' + e.getMessage());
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

    /**
     * @description Gets all required data for sending portal emails
     * @param accountIds List of account IDs
     * @return PortalEmailData wrapper containing all required data
     */
    private static PortalEmailData getPortalEmailData(List<Id> accountIds) {
        PortalEmailData emailData = new PortalEmailData();

        // Get updated Account records
        emailData.updatedAccounts = [
            SELECT Id, Insured_App_Link__c
            FROM Account
            WHERE Id IN :accountIds
        ];

        // Get all related Contacts
        emailData.accountToContactMap = new Map<Id, Contact>();
        for (Contact c : [
            SELECT Id, Email, AccountId
            FROM Contact
            WHERE AccountId IN :accountIds AND Email != NULL
        ]) {
            if (!emailData.accountToContactMap.containsKey(c.AccountId)) {
                emailData.accountToContactMap.put(c.AccountId, c);
            }
        }

        // Get EmailTemplate
        List<EmailTemplate> emailTemplates = [
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = 'Insured_Send_App_Login_Details' AND IsActive = TRUE
            LIMIT 1
        ];
        emailData.emailTemplate = emailTemplates.isEmpty() ? null : emailTemplates[0];

        // Get OrgWideEmailAddress
        List<OrgWideEmailAddress> orgWideEmails = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
            LIMIT 1
        ];
        emailData.sender = orgWideEmails.isEmpty() ? null : orgWideEmails[0];

        return emailData;
    }

    /**
     * @description Determines if email should be sent for an account
     * @param acc Account record
     * @param accountToContactMap Map of account to contact
     * @param emailData PortalEmailData containing template and sender info
     * @return Boolean indicating if email should be sent
     */
    private static Boolean shouldSendEmail(
        Account acc,
        Map<Id, Contact> accountToContactMap,
        PortalEmailData emailData
    ) {
        return acc.Insured_App_Link__c != null &&
            accountToContactMap.containsKey(acc.Id) &&
            emailData.emailTemplate != null &&
            emailData.sender != null;
    }

    /**
     * @description Creates an email message for portal link
     * @param acc Account record
     * @param receiver Contact record
     * @param emailData PortalEmailData containing template and sender info
     * @return Messaging.SingleEmailMessage
     */
    private static Messaging.SingleEmailMessage createEmailMessage(
        Account acc,
        Contact receiver,
        PortalEmailData emailData
    ) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTemplateId(emailData.emailTemplate.Id);
        email.setTargetObjectId(receiver.Id);
        email.setReplyTo(emailData.sender.Address);
        email.setSaveAsActivity(true);
        email.setWhatId(acc.Id);
        email.setOrgWideEmailAddressId(emailData.sender.Id);
        return email;
    }

    /**
     * @description Sends emails and updates accounts
     * @param emailsToSend List of emails to send
     * @param accountsToUpdate List of accounts to update
     */
    private static void sendEmailsAndUpdateAccounts(
        List<Messaging.SingleEmailMessage> emailsToSend,
        List<Account> accountsToUpdate
    ) {
        if (!emailsToSend.isEmpty()) {
            Messaging.sendEmail(emailsToSend);
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }

    /**
     * @description Wrapper class to hold all email-related data
     */
    private class PortalEmailData {
        public List<Account> updatedAccounts;
        public Map<Id, Contact> accountToContactMap;
        public EmailTemplate emailTemplate;
        public OrgWideEmailAddress sender;
    }
}
