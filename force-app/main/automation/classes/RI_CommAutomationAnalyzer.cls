/**
 * @description Analyzer class for RI_CommAutomationSchedulerHelper
 *              Contains methods for analyzing automation configurations and determining data requirements
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationAnalyzer {
    /**
     * @description Analyzes what user types are required based on automation configurations
     * @param automation The automation configuration
     * @return Set of required user types
     */
    public static Set<String> analyzeRequiredUserTypes(Communication_Automation__c automation) {
        Set<String> requiredTypes = new Set<String>();

        // Check email automations
        if (automation.Email_Automations__r != null) {
            requiredTypes.addAll(analyzeRequiredUserTypesForEmailAutomations(automation.Email_Automations__r));
        }

        // Check task automations
        if (automation.Task_Automations__r != null) {
            requiredTypes.addAll(analyzeRequiredUserTypesForTaskAutomations(automation.Task_Automations__r));
        }

        return requiredTypes;
    }

    /**
     * @description Analyzes what user types are required based on task automation configurations
     * @param taskAutomations The task automation configurations
     * @return Set of required user types
     */
    public static Set<String> analyzeRequiredUserTypesForTaskAutomations(List<Task_Automation__c> taskAutomations) {
        Set<String> requiredTypes = new Set<String>();

        for (Task_Automation__c taskAuto : taskAutomations) {
            switch on taskAuto.Assignee_Type__c {
                when 'Primary Producer' {
                    requiredTypes.add('PrimaryProducer');
                    // House policies have no Primary Producer and resolve to the Account
                    // Manager, so its bulk-data map must also be built.
                    requiredTypes.add('AccountManager');
                }
                when 'Account Manager' {
                    requiredTypes.add('AccountManager');
                }
                when 'CSR' {
                    requiredTypes.add('CSR');
                }
                // Record Owner and Queue don't need user data
            }
        }

        return requiredTypes;
    }

    /**
     * @description Analyzes what user types are required based on email automation configurations
     * @param emailAutomations The email automation configurations
     * @return Set of required user types
     */
    public static Set<String> analyzeRequiredUserTypesForEmailAutomations(List<Email_Automation__c> emailAutomations) {
        Set<String> requiredTypes = new Set<String>();

        for (Email_Automation__c emailAuto : emailAutomations) {
            // Check sender types
            switch on emailAuto.Sender_Type__c {
                when 'PrimaryProducer' {
                    requiredTypes.add('PrimaryProducer');
                    // House policies have no Primary Producer and resolve to the Account
                    // Manager, so its bulk-data map must also be built.
                    requiredTypes.add('AccountManager');
                }
                when 'AccountManager' {
                    requiredTypes.add('AccountManager');
                }
                // DoNotReply and Owner don't need user data
            }

            // Check recipient types
            switch on emailAuto.Recipient_Type__c {
                when 'Primary Producer' {
                    requiredTypes.add('PrimaryProducer');
                    // House policies have no Primary Producer and resolve to the Account
                    // Manager, so its bulk-data map must also be built.
                    requiredTypes.add('AccountManager');
                }
                when 'Account Manager' {
                    requiredTypes.add('AccountManager');
                }
                // Primary Contact, Owner, and Custom Field don't need user data
            }
        }

        return requiredTypes;
    }

    /**
     * @description Analyzes if account contacts are needed for email automations
     * @param automation The automation configuration
     * @return Boolean indicating if account contacts are needed
     */
    public static Boolean analyzeNeedsAccountContacts(Communication_Automation__c automation) {
        // Check if email automations need contacts
        if (automation.Email_Automations__r != null) {
            for (Email_Automation__c emailAuto : automation.Email_Automations__r) {
                switch on emailAuto.Recipient_Type__c {
                    when 'Primary Contact', 'Custom Field' {
                        return true;
                    }
                }
            }
        }

        // Check if SMS automations need contacts (they always do for phone numbers)
        if (automation.SMS_Automations__r != null && !automation.SMS_Automations__r.isEmpty()) {
            return true;
        }

        return false;
    }

    /**
     * @description Analyzes if org-wide emails are needed for email automations
     * @param automation The automation configuration
     * @return Boolean indicating if org-wide emails are needed
     */
    public static Boolean analyzeNeedsOrgWideEmails(Communication_Automation__c automation) {
        // Org-wide emails are needed for ALL email automations
        // All sender types (DoNotReply, PrimaryProducer, AccountManager, Owner) use org-wide emails
        return automation.Email_Automations__r != null && !automation.Email_Automations__r.isEmpty();
    }

    /**
     * @description Analyzes if email templates are needed for email automations
     * @param automation The automation configuration
     * @return Boolean indicating if email templates are needed
     */
    public static Boolean analyzeNeedsEmailTemplates(Communication_Automation__c automation) {
        Logger.info('Analyzing if email templates are needed for automation');

        if (automation.Email_Automations__r == null || automation.Email_Automations__r.isEmpty()) {
            Logger.info('No email automations found, email templates not needed');
            return false;
        }

        Logger.info('Found ' + automation.Email_Automations__r.size() + ' email automations');

        // Check if any email automation has a template ID
        for (Email_Automation__c emailAuto : automation.Email_Automations__r) {
            if (emailAuto.Email_Template__c != null) {
                Logger.info(
                    'Email automation has template ID: ' + emailAuto.Email_Template__c + ', email templates needed'
                );
                return true;
            } else {
                Logger.warn('Email automation has null template ID');
            }
        }

        Logger.info('No email automations have template IDs, email templates not needed');
        return false;
    }

    /**
     * @description Analyzes if SMS templates are needed for SMS automations
     * @param automation The automation configuration
     * @return Boolean indicating if SMS templates are needed
     */
    public static Boolean analyzeNeedsSMSTemplates(Communication_Automation__c automation) {
        Logger.info('Analyzing if SMS templates are needed for automation');

        if (automation.SMS_Automations__r == null || automation.SMS_Automations__r.isEmpty()) {
            Logger.info('No SMS automations found, SMS templates not needed');
            return false;
        }

        Logger.info('Found ' + automation.SMS_Automations__r.size() + ' SMS automations');

        // Check if any SMS automation has a template ID
        for (SMS_Automation__c smsAuto : automation.SMS_Automations__r) {
            if (smsAuto.SMS_Template__c != null) {
                Logger.info('SMS automation has template ID: ' + smsAuto.SMS_Template__c + ', SMS templates needed');
                return true;
            } else {
                Logger.warn('SMS automation has null template ID');
            }
        }

        Logger.info('No SMS automations have template IDs, SMS templates not needed');
        return false;
    }
}
