/**
 * @description Persists Spotlight Smart Filter interaction events to
 * Spotlight_Analytics_Event__c. Called from the LWC layer; uses without sharing
 * so users can record their own interactions without bumping into shared-record rules.
 */
public without sharing class RI_SpotlightAnalyticsLogger {
    @TestVisible
    private static final Set<String> ALLOWED_EVENTS = new Set<String>{
        'filter_selected',
        'filter_deselected',
        'banner_dismissed',
        'learn_more_clicked',
        'record_opened'
    };

    /**
     * @description Logs a single Spotlight analytics event. Silently no-ops on bad input
     * — analytics must never break the user's workflow.
     * @param eventName One of ALLOWED_EVENTS.
     * @param filterKey Spotlight_Filter__mdt.Filter_Key__c (nullable for non-filter events).
     * @param pipeline 'Prospect' | 'Cancellation' | 'Renewal' (nullable).
     * @param urgency Urgency string of the active filter (nullable).
     */
    @AuraEnabled
    public static void logEvent(String eventName, String filterKey, String pipeline, String urgency) {
        if (String.isBlank(eventName) || !ALLOWED_EVENTS.contains(eventName)) {
            return;
        }
        if (!Schema.sObjectType.Spotlight_Analytics_Event__c.isCreateable()) {
            return;
        }

        String userBranch = null;
        List<User> users = [
            SELECT VRNA__Branch__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        if (!users.isEmpty()) {
            userBranch = users[0].VRNA__Branch__c;
        }

        try {
            Spotlight_Analytics_Event__c evt = new Spotlight_Analytics_Event__c(
                Event_Name__c = eventName,
                Filter_Key__c = filterKey,
                Pipeline__c = pipeline,
                Urgency__c = urgency,
                User__c = UserInfo.getUserId(),
                User_Branch__c = userBranch
            );
            insert evt;
        } catch (DmlException e) {
            // Don't surface analytics failures to the user.
            Logger.error('Spotlight analytics insert failed: ' + e.getMessage());
            Logger.saveLog();
        }
    }
}
