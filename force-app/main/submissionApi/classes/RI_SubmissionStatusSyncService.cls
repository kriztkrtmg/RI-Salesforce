/**
 * @description Orchestrator for SF → AH outbound status callbacks.
 *
 *              Trigger entry: RI_Submission_Policy_Status_Trigger (after update)
 *              calls handleAfterUpdate. The service:
 *                1. Filters to rows whose Status__c changed (and where the
 *                   skipOutboundCallback flag is false — the PATCH inbound
 *                   path sets it to suppress echo).
 *                2. Resolves the past-tense Event_Type for each transition
 *                   via RI_SubmissionStatusMapSelector.
 *                3. Backtraces the callback URL via the parent Submission's
 *                   Callback_Name__c → RI_Callback__c.URL__c.
 *                4. Schedules a new RI_Callback__c row per transition via
 *                   RI_CallbackService.schedule, then enqueues dispatch once
 *                   per submission.
 *                5. Emits a structured log entry via RI_LoggingBuilder for
 *                   each transition (and for skipped / failed paths).
 *
 *              LWC controllers that drive UW actions ("Claim", "Send Quote",
 *              "Mark Lost", etc.) call recordTransition(policyId, newStatus)
 *              instead of mutating the link row directly — the service looks
 *              up the active link for that policy and updates it.
 */
public with sharing class RI_SubmissionStatusSyncService {
    /**
     * @description Set TRUE by the PATCH /api/v2/cap/submissions/{id} handler
     *              while it propagates inbound AH state changes onto the
     *              link rows, so the trigger does not echo the change back
     *              out as an outbound callback.
     */
    public static Boolean skipOutboundCallback = false;

    private static final String LOG_ACTION_TRANSITION = 'cap_status_transition';
    private static final String LOG_ACTION_SKIP = 'cap_status_skip_no_callback';

    /**
     * @description Trigger entry. Reads old + new maps, isolates changed
     *              rows, dispatches outbound callbacks for each transition.
     */
    public static void handleAfterUpdate(
        Map<Id, RI_Submission_Policy_Status__c> oldMap,
        Map<Id, RI_Submission_Policy_Status__c> newMap
    ) {
        if (skipOutboundCallback || oldMap == null || newMap == null || newMap.isEmpty()) {
            return;
        }

        Set<Id> changedIds = new Set<Id>();
        for (Id linkId : newMap.keySet()) {
            RI_Submission_Policy_Status__c before = oldMap.get(linkId);
            RI_Submission_Policy_Status__c after = newMap.get(linkId);
            if (before == null || after == null) {
                continue;
            }
            if (before.Status__c != after.Status__c) {
                changedIds.add(linkId);
            }
        }
        if (changedIds.isEmpty()) {
            return;
        }

        dispatchTransitions(changedIds);
    }

    /**
     * @description Explicit entry for LWC / Apex callers that already know
     *              the Policy.Id and the desired new status. Updates the
     *              link row's Status__c; the trigger handles the outbound
     *              dispatch.
     */
    public static void recordTransition(Id policyId, String newSubStatus) {
        if (policyId == null || String.isBlank(newSubStatus)) {
            throw new AuraHandledException('policyId and newSubStatus are required.');
        }
        List<RI_Submission_Policy_Status__c> links = RI_SubmissionPolicyStatusSelector.byPolicyIds(
            new Set<Id>{ policyId }
        );
        if (links.isEmpty()) {
            throw new AuraHandledException(
                'No RI_Submission_Policy_Status__c link found for Policy ' +
                    policyId +
                    ' — policy was not created via the CAP ingest path.'
            );
        }
        // Bulk-safe even though we update one row — keeps DML count predictable.
        List<RI_Submission_Policy_Status__c> toUpdate = new List<RI_Submission_Policy_Status__c>();
        for (RI_Submission_Policy_Status__c link : links) {
            if (link.Status__c == newSubStatus) {
                continue;
            }
            toUpdate.add(new RI_Submission_Policy_Status__c(Id = link.Id, Status__c = newSubStatus));
        }
        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }
    }

    private static void dispatchTransitions(Set<Id> changedIds) {
        List<RI_Submission_Policy_Status__c> changed = RI_SubmissionPolicyStatusSelector.byIds(changedIds);
        if (changed.isEmpty()) {
            return;
        }

        // Pull URLs for all referenced callback names in one query.
        Set<String> callbackNames = new Set<String>();
        for (RI_Submission_Policy_Status__c link : changed) {
            if (link.Submission__r != null && String.isNotBlank(link.Submission__r.Callback_Name__c)) {
                callbackNames.add(link.Submission__r.Callback_Name__c);
            }
        }
        Map<String, String> urlByCallbackName = new Map<String, String>();
        if (!callbackNames.isEmpty()) {
            for (RI_Callback__c cb : [
                SELECT Name, URL__c
                FROM RI_Callback__c
                WHERE Name IN :callbackNames
            ]) {
                if (String.isNotBlank(cb.URL__c)) {
                    urlByCallbackName.put(cb.Name, cb.URL__c);
                }
            }
        }

        Set<Id> submissionsToEnqueue = new Set<Id>();
        List<RI_Log__c> logs = new List<RI_Log__c>();

        for (RI_Submission_Policy_Status__c link : changed) {
            String eventType = RI_SubmissionStatusMapSelector.eventTypeFor(link.Status__c);
            if (String.isBlank(eventType)) {
                continue;
            }
            String cbName = link.Submission__r == null ? null : link.Submission__r.Callback_Name__c;
            String url = String.isBlank(cbName) ? null : urlByCallbackName.get(cbName);
            if (String.isBlank(url)) {
                logs.add(buildLog(LOG_ACTION_SKIP, link, eventType, 'no_callback_url'));
                continue;
            }
            RI_Callback__c scheduled = RI_CallbackService.schedule(eventType, link.Submission__c, url);
            if (scheduled != null) {
                submissionsToEnqueue.add(link.Submission__c);
                logs.add(buildLog(LOG_ACTION_TRANSITION, link, eventType, scheduled.Name));
            }
        }

        for (Id submissionId : submissionsToEnqueue) {
            RI_CallbackService.enqueueForParent(submissionId);
        }

        if (!logs.isEmpty()) {
            try {
                insert logs;
            } catch (DmlException dmlEx) {
                System.debug(
                    LoggingLevel.WARN,
                    'RI_SubmissionStatusSyncService: log insert failed: ' + dmlEx.getMessage()
                );
            }
        }
    }

    private static RI_Log__c buildLog(
        String action,
        RI_Submission_Policy_Status__c link,
        String eventType,
        String detail
    ) {
        String message =
            'submission=' +
            link.Submission__c +
            ' policy=' +
            link.Policy__c +
            ' status=' +
            link.Status__c +
            ' eventType=' +
            eventType +
            ' detail=' +
            detail;
        return new RI_LoggingBuilder()
            .setAction(action)
            .setApiPath('/api/v2/cap/submissions/status')
            .setStatus(action == LOG_ACTION_TRANSITION ? 'scheduled' : 'skipped')
            .setDescription(message)
            .setRecordId(link.Id)
            .setSObjectType('RI_Submission_Policy_Status__c')
            .setNumberOfRecords(1)
            .build();
    }
}
