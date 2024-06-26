@SuppressWarnings('PMD.CognitiveComplexity, PMD.ApexCRUDViolation')
public with sharing  class RI_EmailHandler {

    public enum RecipientType { OWNER, EMPLOYEE, QUEUE , CONTACT}

    /**
    * @Describe Sends an email notification for a given task ID, template name, and recipient ID
    */
    public static void sendEmailNotification(Id taskId, String templateName, Id recipientId) {
        try {
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            
            Task task = [SELECT Id, Policy__c, Policy__r.Id, CreatedById, OwnerId, Owner.Email, Subject, WhatId, What.Name, Description 
                         FROM Task 
                         WHERE Id = :taskId];
            
            EmailTemplate template = [SELECT Id, Subject, Body 
                        FROM EmailTemplate 
                        WHERE DeveloperName = :templateName LIMIT 1];

            List<OrgWideEmailAddress> owea = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'donotreply@renegadeinsurance.com' LIMIT 1];

            if (null != owea && !owea.isEmpty()) {
                mail.setOrgWideEmailAddressId(owea[0].Id);
            }
            
            List<String> recipientEmails = getRecipientEmails(recipientId);
            if (recipientEmails != null && task != null){
                mail.setTargetObjectId(task.CreatedById);
                mail.setTreatTargetObjectAsRecipient(false);
                mail.setWhatId(task.Policy__r.Id);
                mail.setTemplateId(template.Id);
                mail.setToAddresses(recipientEmails);
                mail.setSaveAsActivity(true);
                
                Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });  
            }
        } catch (Exception ex) {
            // Log the error, but don't throw an exception
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
    }

    /**
     * Returns a list of recipient emails based on the recipient ID and type
     */
    @SuppressWarnings ('PMD.CyclomaticComplexity')
    private static List<String> getRecipientEmails(Id recipientId) {

        RecipientType type = getRecipientType(recipientId);
        if (type == null){
            return null;
        }

        List<String> emails = new List<String>();

        switch on type {
            when OWNER, EMPLOYEE {
                User recipient = [SELECT Email FROM User WHERE Id = :recipientId LIMIT 1];
                if (recipient != null && recipient.Email != null) {
                    emails.add(recipient.Email);
                }
            }
            when CONTACT {
                Contact recipient = [SELECT Email FROM Contact WHERE Id = :recipientId LIMIT 1];
                if (recipient != null && recipient.Email != null) {
                    emails.add(recipient.Email);
                }
            }
            when QUEUE {
                List<GroupMember> queueMembers = [SELECT UserOrGroupId 
                                                  FROM GroupMember 
                                                  WHERE GroupId = :recipientId];
                Set<Id> userIds = new Set<Id>();
                for (GroupMember member : queueMembers) {
                    if (String.valueOf(member.UserOrGroupId).startsWith('005')) {
                        userIds.add(member.UserOrGroupId);
                    }
                }
                if (!userIds.isEmpty()) {
                    for (User user : [SELECT Email FROM User WHERE Id IN :userIds AND IsActive = true]) {
                        if (user.Email != null) {
                            emails.add(user.Email);
                        }
                    }
                }
            }
        }
        return emails;
    }

    /**
     * Returns the recipient type based on the recipient ID
     */
    private static RecipientType getRecipientType(Id recipientId) {
        if (recipientId != null){
            String prefix = recipientId.toString().substring(0,3);
        //  String prefix = recipientId.getSObjectType().getDescribe().getKeyPrefix();
            switch on prefix {
                when '005' {
                    return RecipientType.OWNER;
                }
                when '00G' {
                    return RecipientType.QUEUE;
                }
                when '003' {
                    return RecipientType.CONTACT;
                }
                when else {
                    return RecipientType.EMPLOYEE;
                }
            }
        }
        return null;
    }
}