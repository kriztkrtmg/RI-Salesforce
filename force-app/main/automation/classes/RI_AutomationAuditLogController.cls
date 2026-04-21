/**
 * @description Controller for the Communication Automation audit log panel.
 *              Merges Field-History rows across Communication/Email/SMS/Task automation
 *              objects plus synthesized Created entries into a single read-only timeline.
 */
public with sharing class RI_AutomationAuditLogController {
    @AuraEnabled(cacheable=false)
    public static RI_AutomationAuditLogHelper.AuditLogResult getAuditLog(
        String automationId,
        Datetime startDate,
        Datetime endDate,
        String userId,
        Integer maxRecords
    ) {
        return RI_AutomationAuditLogHelper.loadAuditLog(automationId, startDate, endDate, userId, maxRecords);
    }

    @AuraEnabled(cacheable=true)
    public static List<RI_AutomationAuditLogHelper.UserOption> getAuditLogUsers(String automationId) {
        return RI_AutomationAuditLogHelper.loadUsers(automationId);
    }
}
