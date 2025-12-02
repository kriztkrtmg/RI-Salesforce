/**
 * @description Options controller for Communication Automation operations
 *              Handles template and options-related operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationOptionsController {
    /**
     * @description Gets available email templates filtered by lifecycle stage.
     * @param lifecycleStage The lifecycle stage to filter templates by.
     * @return List<Map<String, String>> List of email templates with ID and name.
     */
    @AuraEnabled
    public static List<Map<String, String>> getEmailTemplatesByLifecycle(String lifecycleStage) {
        return RI_CommAutomationEmailTemplateHelper.getEmailTemplates(lifecycleStage);
    }

    /**
     * @description Gets available SMS templates filtered by folder/lifecycle
     * @param folder The folder/lifecycle stage to filter by
     * @return List<Map<String, String>> List of SMS templates with ID, Name, Body, and Folder
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getSMSTemplates(String folder) {
        return RI_CommAutomationSMSTemplateHelper.getSMSTemplates(folder);
    }

    /**
     * @description Gets an SMS template preview using the default 'Primary Contact' recipient type.
     *              This is the legacy entry point used by existing callers and tests.
     * @param templateId The ID of the SMS template.
     * @param recordId The ID of the record to use for merge field resolution.
     * @return String The preview of the SMS with merge fields resolved.
     */
    @AuraEnabled
    public static String getSMSTemplatePreview(String templateId, String recordId) {
        // Preserve legacy behavior: no explicit recipient type from caller.
        // We reuse the recipient-aware helper with a default type so that
        // merge fields still resolve in a consistent way.
        return RI_CommAutomationSMSTemplateHelper.getSMSTemplatePreviewWithRecipient(
            templateId,
            recordId,
            'Primary Contact'
        );
    }

    /**
     * @description Gets SMS template preview with merge fields resolved, honoring the
     *              configured recipient type from the UI. Used by newer LWCs that pass
     *              recipientType explicitly.
     * @param templateId The ID of the SMS template
     * @param recordId The ID of the record to use for merge field resolution
     * @param recipientType The configured recipient type
     * @return String The preview of the SMS with merge fields resolved
     */
    @AuraEnabled
    public static String getSMSTemplatePreviewWithRecipient(String templateId, String recordId, String recipientType) {
        String effectiveRecipientType = String.isNotBlank(recipientType) ? recipientType : 'Primary Contact';
        return RI_CommAutomationSMSTemplateHelper.getSMSTemplatePreviewWithRecipient(
            templateId,
            recordId,
            effectiveRecipientType
        );
    }

    /**
     * @description Returns field options for the specified target object
     * @param targetObject The API name of the target object
     * @return List<Map<String, Object>> List of field options for the object
     */
    @AuraEnabled(cacheable=false)
    public static List<Map<String, Object>> getFieldOptions(String targetObject) {
        return RI_CommunicationAutomationFieldHelper.getFieldOptions(targetObject);
    }

    /**
     * @description Returns a curated list of fields for Policy object for building conditions
     * @return List<Map<String, Object>> List of field options for Policy object
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getPolicyFieldOptions() {
        return RI_CommunicationAutomationFieldHelper.getPolicyFieldOptions();
    }
}
