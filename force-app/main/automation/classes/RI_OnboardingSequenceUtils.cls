/**
 * @description Utility class for onboarding sequence operations.
 * This class contains utility methods extracted from RI_OnboardingSequenceHelper
 * to reduce cyclomatic complexity and improve code organization.
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_OnboardingSequenceUtils {
    /**
     * @description Formats execution date for display
     * @param executionTime The execution time
     * @return String Formatted execution date
     */
    public static String formatExecutionDate(DateTime executionTime) {
        if (executionTime == null) {
            return 'Not scheduled';
        }

        String timezone = UserInfo.getTimeZone().getID();
        return executionTime.format('MMM dd, yyyy h:mm a', timezone);
    }

    /**
     * @description Gets the status class for the automation
     * @param automation The automation
     * @return String The status class
     */
    public static String getStatusClass(Communication_Automation__c automation) {
        if (!automation.Is_Active__c) {
            return 'inactive';
        }
        if (automation.Last_Execution_Time__c != null) {
            return 'completed';
        }
        return 'active';
    }

    /**
     * @description Gets the email template name
     * @param templateId The template ID
     * @return String The template name
     */
    public static String getEmailTemplateName(Id templateId) {
        if (templateId == null || !Schema.sObjectType.EmailTemplate.isAccessible()) {
            return '';
        }

        try {
            EmailTemplate template = [SELECT Name FROM EmailTemplate WHERE Id = :templateId LIMIT 1];
            return template.Name;
        } catch (Exception e) {
            return 'Template not found';
        }
    }

    /**
     * @description Gets SMS template name by ID
     * @param templateId The SMS template ID
     * @return String The SMS template name
     */
    public static String getSMSTemplateName(Id templateId) {
        if (templateId == null) {
            return '';
        }

        try {
            if (!Schema.sObjectType.SMS_Template__c.isAccessible()) {
                return 'SMS Template';
            }

            SMS_Template__c template = [SELECT Name FROM SMS_Template__c WHERE Id = :templateId LIMIT 1];
            return template.Name;
        } catch (Exception e) {
            return 'SMS Template not found';
        }
    }
}
