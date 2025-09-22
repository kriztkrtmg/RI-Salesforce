/**
 * @description Helper class for RI_CommAutomationScheduler
 *              Contains methods for email automation processing
 * @author Binod Mishra
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CommAutomationEmailHelper {
    /**
     * @description Prepares email message for a target record with dual merge process (without sending)
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     * @param bulkData Map containing all related SObject data for custom merge
     * @return Messaging.SingleEmailMessage The prepared email message, or null if preparation failed
     */
    public static Messaging.SingleEmailMessage prepareEmailMessageWithDualMerge(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        try {
            Logger.info('Starting prepareEmailMessageWithDualMerge for target record: ' + targetRecord.Id);
            Logger.info(
                'Automation has Email_Automations__r: ' +
                (automation.Email_Automations__r != null
                    ? 'Yes, ' + automation.Email_Automations__r.size() + ' items'
                    : 'No')
            );
            Logger.info('Bulk data keys: ' + bulkData.keySet());

            // Check if email automation is configured
            if (automation.Email_Automations__r == null || automation.Email_Automations__r.isEmpty()) {
                Logger.info('No email automations configured');
                return null;
            }

            // Determine recipient based on automation configuration
            Logger.info(
                'Getting email recipient for automation with ' +
                    automation.Email_Automations__r.size() +
                    ' email automations'
            );
            Logger.info('First email automation: ' + automation.Email_Automations__r[0]);

            Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
                targetRecord,
                automation.Email_Automations__r[0],
                automation,
                accountContactsMap
            );

            Logger.info('Recipient ID determined: ' + recipientId);

            if (recipientId == null) {
                Logger.info('No recipient found for email automation');
                return null;
            }

            // Step 1: Get the email template from bulk data and perform Salesforce's built-in merge
            Map<Id, EmailTemplate> emailTemplateMap = (Map<Id, EmailTemplate>) bulkData.get('emailTemplateMap');
            EmailTemplate emailTemplate = null;

            Logger.info('Looking for email template ID: ' + automation.Email_Automations__r[0].Email_Template__c);
            Logger.info(
                'Email template map from bulk data: ' +
                (emailTemplateMap != null ? 'Found with ' + emailTemplateMap.size() + ' templates' : 'null')
            );

            if (emailTemplateMap != null) {
                Logger.info('Available template IDs in bulk data: ' + emailTemplateMap.keySet());
                if (emailTemplateMap.containsKey(automation.Email_Automations__r[0].Email_Template__c)) {
                    emailTemplate = emailTemplateMap.get(automation.Email_Automations__r[0].Email_Template__c);
                    Logger.info(
                        'Found email template in bulk data: ' +
                            emailTemplate.Name +
                            ' (Type: ' +
                            emailTemplate.TemplateType +
                            ')'
                    );
                } else {
                    Logger.warn('Email template ID not found in bulk data map');
                }
            } else {
                Logger.warn('Email template map is null in bulk data');
            }

            // Check if email template was found
            if (emailTemplate == null) {
                Logger.error(
                    'Email template not found in bulk data for template ID: ' +
                    automation.Email_Automations__r[0].Email_Template__c
                );
                return null;
            }
            Messaging.SingleEmailMessage finalEmail = new Messaging.SingleEmailMessage();

            // Only apply custom field merger for Custom templates, skip for Visualforce
            if (emailTemplate.TemplateType == 'Custom') {
                // Create a temporary email message for Salesforce's merge process
                Messaging.SingleEmailMessage tempEmail = new Messaging.SingleEmailMessage();
                tempEmail.setTemplateId(emailTemplate.Id);
                tempEmail.setTargetObjectId(recipientId);
                tempEmail.setWhatId(targetRecord.Id);
                tempEmail.setSaveAsActivity(false); // Don't save the temp email

                // Step 2: Use Salesforce's renderStoredEmailTemplate to get merged content
                Logger.info(
                    'Rendering email template with ID: ' +
                        emailTemplate.Id +
                        ', recipientId: ' +
                        recipientId +
                        ', targetRecordId: ' +
                        targetRecord.Id
                );
                Messaging.SingleEmailMessage mergedEmail = Messaging.renderStoredEmailTemplate(
                    emailTemplate.Id,
                    recipientId,
                    targetRecord.Id
                );

                // Check if merged email was created successfully
                if (mergedEmail == null) {
                    Logger.error('Failed to render email template: ' + emailTemplate.Id);
                    return null;
                }

                Logger.info('Successfully rendered email template. To addresses: ' + mergedEmail.getToAddresses());
                Logger.info('Subject: ' + mergedEmail.getSubject());
                Logger.info('Has HTML body: ' + (mergedEmail.getHtmlBody() != null));
                Logger.info('Has plain text body: ' + (mergedEmail.getPlainTextBody() != null));

                // Step 3: Check if we need to apply custom field merger based on template type
                String finalHtmlBody = mergedEmail.getHtmlBody();
                String finalPlainBody = mergedEmail.getPlainTextBody();
                String finalSubject = mergedEmail.getSubject();
                Logger.info('Applying custom field merger for Custom template type');

                // Prepare SObject data for custom merge
                Map<String, SObject> objectRecords = prepareSObjectDataForMerge(
                    targetRecord,
                    recipientId,
                    bulkData,
                    producerUserMap,
                    accountManagerUserMap,
                    accountContactsMap,
                    automation
                );

                // Step 4: Apply custom field merger to the already-merged content
                Logger.info('Merging HTML body with custom field merger');
                finalHtmlBody = RI_FieldMerger.mergeTemplate(mergedEmail.getHtmlBody(), objectRecords);

                Logger.info('Merging plain text body with custom field merger');
                finalPlainBody = RI_FieldMerger.mergeTemplate(mergedEmail.getPlainTextBody(), objectRecords);

                Logger.info('Merging subject with custom field merger');
                finalSubject = RI_FieldMerger.mergeTemplate(mergedEmail.getSubject(), objectRecords);

                Logger.info('Custom field merger completed successfully');

                finalEmail.setHtmlBody(finalHtmlBody);
                finalEmail.setPlainTextBody(finalPlainBody);
                finalEmail.setSubject(finalSubject);
            } else {
                finalEmail.setTemplateId(emailTemplate.Id);
                Logger.info('Skipping custom field merger for template type: ' + emailTemplate.TemplateType);
            }

            // Step 5: Create final email message

            finalEmail.setSaveAsActivity(false);
            finalEmail.setWhatId(targetRecord.Id);
            finalEmail.setTargetObjectId(recipientId);

            // Set sender based on automation configuration
            Id orgWideEmailId = RI_CommAutomationEmailHelperUtils.setEmailSender(
                finalEmail,
                automation.Email_Automations__r[0],
                targetRecord,
                automation,
                orgWideEmailMap,
                producerUserMap,
                accountManagerUserMap
            );

            if (orgWideEmailId != null) {
                finalEmail.setOrgWideEmailAddressId(orgWideEmailId);
            }

            return finalEmail;
        } catch (Exception e) {
            Logger.Error('Error in prepareEmailMessageWithDualMerge: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Processes email automation for a target record with dual merge process
     * @param targetRecord The target record
     * @param automation The automation configuration
     * @param orgWideEmailMap Map of org-wide email addresses
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     * @param bulkData Map containing all related SObject data for custom merge
     * @return Boolean True if email was sent successfully, false otherwise
     */
    public static Boolean processEmailAutomationWithDualMerge(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Id> orgWideEmailMap,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Map<String, Object> bulkData
    ) {
        try {
            // Prepare the email message
            Messaging.SingleEmailMessage emailMessage = prepareEmailMessageWithDualMerge(
                targetRecord,
                automation,
                orgWideEmailMap,
                producerUserMap,
                accountManagerUserMap,
                accountContactsMap,
                bulkData
            );

            if (emailMessage == null) {
                return false;
            }

            // Send the email
            try {
                Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ emailMessage }, false);
                return true;
            } catch (Exception e) {
                Logger.Error('Error sending email: ' + e.getMessage());
                return false;
            }
        } catch (Exception e) {
            Logger.Error('Error in processEmailAutomationWithDualMerge: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Sends a list of email messages in bulk
     * @param emailMessages List of prepared email messages
     * @return Boolean True if all emails were sent successfully, false otherwise
     */
    public static Boolean sendBulkEmails(List<Messaging.SingleEmailMessage> emailMessages) {
        try {
            if (emailMessages == null || emailMessages.isEmpty()) {
                return true; // No emails to send
            }

            // Send all emails in bulk
            Messaging.SendEmailResult[] results = Messaging.sendEmail(emailMessages, false);

            // Check results for any failures
            for (Messaging.SendEmailResult result : results) {
                if (!result.isSuccess()) {
                    Logger.Error('Bulk email send failed: ' + result.getErrors());
                    return false;
                }
            }

            return true;
        } catch (Exception e) {
            Logger.Error('Error in sendBulkEmails: ' + e.getMessage());
            return false;
        }
    }

    /**
     * @description Prepares SObject data for custom field merger
     * @param targetRecord The target record
     * @param recipientId The recipient ID
     * @param bulkData Map containing all related SObject data
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param accountContactsMap Map of account IDs to their contacts
     * @param automation The automation configuration
     * @return Map<String, SObject> Map of object names to their SObject records
     */
    private static Map<String, SObject> prepareSObjectDataForMerge(
        sObject targetRecord,
        Id recipientId,
        Map<String, Object> bulkData,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Map<Id, List<Contact>> accountContactsMap,
        Communication_Automation__c automation
    ) {
        Map<String, SObject> objectRecords = new Map<String, SObject>();

        Logger.info('prepareSObjectDataForMerge called with recipientId: ' + recipientId);
        Logger.info('Bulk data keys: ' + bulkData.keySet());

        // Add target and recipient records
        addTargetRecord(objectRecords, targetRecord);
        addRecipientRecord(objectRecords, recipientId, bulkData);

        // Add related records from bulk data
        addRelatedRecords(objectRecords, targetRecord, bulkData);

        // Add user records based on recipient type
        addUserRecordsByRecipientType(objectRecords, targetRecord, producerUserMap, accountManagerUserMap, automation);

        Logger.info('Object records map keys: ' + objectRecords.keySet());
        for (String key : objectRecords.keySet()) {
            Logger.info(
                'Object record key: "' + key + '" (null: ' + (key == null) + '), value: ' + objectRecords.get(key)
            );
        }

        return objectRecords;
    }

    /**
     * @description Adds target record to the object records map
     * @param objectRecords The map to add records to
     * @param targetRecord The target record
     */
    private static void addTargetRecord(Map<String, SObject> objectRecords, sObject targetRecord) {
        if (targetRecord.getSObjectType() == VRNA__Policy__c.sObjectType) {
            objectRecords.put('VRNA__Policy__c', targetRecord);
        } else if (targetRecord.getSObjectType() == Account.sObjectType) {
            objectRecords.put('Account', targetRecord);
        }
    }

    /**
     * @description Adds recipient record to the object records map
     * @param objectRecords The map to add records to
     * @param recipientId The recipient ID
     * @param bulkData Map containing all related SObject data
     */
    private static void addRecipientRecord(
        Map<String, SObject> objectRecords,
        Id recipientId,
        Map<String, Object> bulkData
    ) {
        Logger.info('addRecipientRecord called with recipientId: ' + recipientId);
        Logger.info('RecipientId SObjectType: ' + recipientId.getSObjectType());

        if (recipientId.getSObjectType() == Contact.sObjectType) {
            Contact recipientContact = (Contact) bulkData.get('recipientContact');
            Logger.info('Looking for recipientContact in bulk data: ' + recipientContact);
            if (recipientContact != null) {
                objectRecords.put('Contact', recipientContact);
                Logger.info('Added Contact to object records');
            } else {
                Logger.warn('recipientContact not found in bulk data');
            }
        } else if (recipientId.getSObjectType() == User.sObjectType) {
            User recipientUser = (User) bulkData.get('recipientUser');
            Logger.info('Looking for recipientUser in bulk data: ' + recipientUser);
            if (recipientUser != null) {
                objectRecords.put('User', recipientUser);
                Logger.info('Added User to object records');
            } else {
                Logger.warn('recipientUser not found in bulk data');
            }
        } else {
            Logger.warn('Unknown recipient type: ' + recipientId.getSObjectType());
        }
    }

    /**
     * @description Adds related records from bulk data to the object records map
     * @param objectRecords The map to add records to
     * @param targetRecord The target record
     * @param bulkData Map containing all related SObject data
     */
    private static void addRelatedRecords(
        Map<String, SObject> objectRecords,
        sObject targetRecord,
        Map<String, Object> bulkData
    ) {
        if (bulkData.containsKey('policyMap')) {
            Map<Id, VRNA__Policy__c> policyMap = (Map<Id, VRNA__Policy__c>) bulkData.get('policyMap');
            if (policyMap.containsKey(targetRecord.Id)) {
                objectRecords.put('VRNA__Policy__c', policyMap.get(targetRecord.Id));
            }
        }

        if (bulkData.containsKey('accountMap')) {
            Map<Id, Account> accountMap = (Map<Id, Account>) bulkData.get('accountMap');
            if (accountMap.containsKey(targetRecord.Id)) {
                objectRecords.put('Account', accountMap.get(targetRecord.Id));
            }
        }
    }

    /**
     * @description Adds user records to the object records map based on recipient type
     * @param objectRecords The map to add records to
     * @param targetRecord The target record
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     * @param automation The automation configuration
     */
    private static void addUserRecordsByRecipientType(
        Map<String, SObject> objectRecords,
        sObject targetRecord,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap,
        Communication_Automation__c automation
    ) {
        if (automation.Email_Automations__r.isEmpty()) {
            return;
        }

        String recipientType = automation.Email_Automations__r[0].Recipient_Type__c;

        // Map recipient types to appropriate user records
        switch on recipientType {
            when 'Primary Contact' {
                // For Primary Contact, the contact is already added in addRecipientRecord
                // No additional user records needed - this is intentional
                return;
            }
            when 'Primary Producer' {
                addProducerUser(objectRecords, targetRecord, producerUserMap);
            }
            when 'Account Manager' {
                addAccountManagerUser(objectRecords, targetRecord, accountManagerUserMap);
            }
            when 'Owner' {
                addOwnerUser(objectRecords, targetRecord, producerUserMap, accountManagerUserMap);
            }
            when 'CSR' {
                // CSR user mapping not currently implemented
                addDefaultUserRecords(objectRecords, targetRecord, producerUserMap, accountManagerUserMap);
            }
            when else {
                addDefaultUserRecords(objectRecords, targetRecord, producerUserMap, accountManagerUserMap);
            }
        }
    }

    /**
     * @description Adds producer user to object records
     * @param objectRecords The map to add records to
     * @param targetRecord The target record
     * @param producerUserMap Map of producer users
     */
    private static void addProducerUser(
        Map<String, SObject> objectRecords,
        sObject targetRecord,
        Map<Id, User> producerUserMap
    ) {
        if (producerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('User', producerUserMap.get(targetRecord.Id));
        }
    }

    /**
     * @description Adds account manager user to object records
     * @param objectRecords The map to add records to
     * @param targetRecord The target record
     * @param accountManagerUserMap Map of account manager users
     */
    private static void addAccountManagerUser(
        Map<String, SObject> objectRecords,
        sObject targetRecord,
        Map<Id, User> accountManagerUserMap
    ) {
        if (accountManagerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('User', accountManagerUserMap.get(targetRecord.Id));
        }
    }

    /**
     * @description Adds owner user to object records
     * @param objectRecords The map to add records to
     * @param targetRecord The target record
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     */
    private static void addOwnerUser(
        Map<String, SObject> objectRecords,
        sObject targetRecord,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        if (targetRecord.get('OwnerId') == null) {
            return;
        }

        Id ownerId = (Id) targetRecord.get('OwnerId');

        // Check if producer is the owner
        if (producerUserMap.containsKey(targetRecord.Id)) {
            User producerUser = producerUserMap.get(targetRecord.Id);
            if (producerUser.Id == ownerId) {
                objectRecords.put('User', producerUser);
                return;
            }
        }

        // Check if account manager is the owner
        if (accountManagerUserMap.containsKey(targetRecord.Id)) {
            User accountManagerUser = accountManagerUserMap.get(targetRecord.Id);
            if (accountManagerUser.Id == ownerId) {
                objectRecords.put('User', accountManagerUser);
            }
        }
    }

    /**
     * @description Adds default user records (producer and account manager)
     * @param objectRecords The map to add records to
     * @param targetRecord The target record
     * @param producerUserMap Map of producer users
     * @param accountManagerUserMap Map of account manager users
     */
    private static void addDefaultUserRecords(
        Map<String, SObject> objectRecords,
        sObject targetRecord,
        Map<Id, User> producerUserMap,
        Map<Id, User> accountManagerUserMap
    ) {
        if (producerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('Producer', producerUserMap.get(targetRecord.Id));
        }
        if (accountManagerUserMap.containsKey(targetRecord.Id)) {
            objectRecords.put('AccountManager', accountManagerUserMap.get(targetRecord.Id));
        }
    }
}
