/**
 * @description Controller for managing user-specific automation activations
 *              Delegates to helper class for business logic
 * @author Renegade Product Team
 * @date 2025
 */
public with sharing class RI_CommAutoUserActivationController {
    /**
     * @description Gets all active automations available to the current user
     *              Only returns automations that are globally active (admin activated)
     * @return List of automations with user activation status
     */
    @AuraEnabled
    public static List<AutomationWithUserStatus> getAutomationsForUser() {
        return RI_CommAutomationUserActivationHelper.getAutomationsForUser();
    }

    /**
     * @description Toggles automation activation for the current user
     * @param automationId The automation to activate/deactivate
     * @param isActive Whether to activate or deactivate
     * @return The activation record ID
     */
    @AuraEnabled
    public static String toggleUserAutomation(String automationId, Boolean isActive) {
        return RI_CommAutomationUserActivationHelper.toggleUserAutomation(automationId, isActive);
    }

    /**
     * @description Gets the count of records that would be affected by user activations
     * @param automationId The automation ID
     * @param targetObject The target object
     * @param whereClause The automation's where clause
     * @return Number of records that would be affected
     */
    @AuraEnabled
    public static Integer getUserActivationRecordCount(String automationId, String targetObject, String whereClause) {
        return RI_CommAutomationUserActivationHelper.getUserActivationRecordCount(
            automationId,
            targetObject,
            whereClause
        );
    }

    /**
     * @description Retrieves subscriber details for the specified automation.
     * @param automationId The automation Id whose subscribers should be returned.
     * @return List of subscriber details including user and activation metadata.
     */
    @AuraEnabled
    public static List<RI_CommAutomationWrapperHelper.AutomationSubscriberInfo> getAutomationSubscribers(
        String automationId
    ) {
        return RI_CommAutomationUserActivationHelper.getAutomationSubscribers(automationId);
    }

    /**
     * @description Gets active subscriber counts for the specified automations (used for lifecycle dashboard pills).
     * @param automationIds List of automation Ids whose subscriber counts are required.
     * @return Map keyed by automation Id with active subscriber totals.
     */
    @AuraEnabled(cacheable=true)
    public static Map<Id, Integer> getSubscriptionCounts(List<Id> automationIds) {
        if (automationIds == null || automationIds.isEmpty()) {
            return new Map<Id, Integer>();
        }
        return RI_CommAutomationUserFilterHelper.countActiveUserSubscriptions(new Set<Id>(automationIds));
    }

    /**
     * @description Wrapper class for automation with user activation status
     */
    public class AutomationWithUserStatus {
        @AuraEnabled
        public Communication_Automation__c automation;
        @AuraEnabled
        public String userActivationId;
        @AuraEnabled
        public Boolean isUserActivated;
        @AuraEnabled
        public Boolean isAdmin;
        @AuraEnabled
        public Boolean isAgencyManager;
        @AuraEnabled
        public Integer subscriptionCount;
        @AuraEnabled
        public Boolean showSubscriptionPill;
    }
}
