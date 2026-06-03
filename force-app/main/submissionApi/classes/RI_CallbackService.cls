/**
 * @description Generic registration + dispatch-enqueue + GET-projection facade
 *              for the callback stack. Parent-type-specific knowledge lives
 *              in RI_CallbackParentAdapter implementations, looked up via
 *              RI_CallbackParentRegistry by the parent Id's SObject prefix.
 *              Adding a new parent type (Carrier Appointment Request, etc.)
 *              requires one new adapter class + one registry line — no
 *              changes to this service.
 *
 *              Schedule flow:
 *                1. Caller passes (eventType, parentId, url).
 *                2. Service resolves the parent adapter via the registry.
 *                3. Service inserts an RI_Callback__c row (Status__c = pending).
 *                4. Service re-queries to read the auto-numbered Name.
 *                5. Adapter writes the Name back to the parent record's
 *                   callback-reference field. Whole sequence inside a
 *                   savepoint so an orphaned callback row can't survive a
 *                   failed parent update.
 *
 *              Dispatch flow:
 *                1. Caller passes the parent Id (post-finalize).
 *                2. Adapter reads the callback Name off the parent.
 *                3. Service queues RI_CallbackDispatcher for the matching
 *                   pending RI_Callback__c row.
 *
 *              GET projection:
 *                loadForParent returns a list-of-maps that REST consumers
 *                serialize into the callbacks array on the envelope.
 *
 *              See docs/openapi/cap-callback-refactor-plan.md.
 */
public with sharing class RI_CallbackService {
    /**
     * @description Schedules a callback against any parent record whose
     *              SObject type has an adapter registered with
     *              RI_CallbackParentRegistry. Returns null when the parent
     *              type has no adapter or when required inputs are missing.
     */
    public static RI_Callback__c schedule(String eventType, Id parentId, String url) {
        if (String.isBlank(eventType) || parentId == null || String.isBlank(url)) {
            return null;
        }
        RI_CallbackParentAdapter adapter = RI_CallbackParentRegistry.forParentId(parentId);
        if (adapter == null) {
            return null;
        }

        Savepoint sp = Database.setSavepoint();
        try {
            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = eventType,
                URL__c = url,
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            Database.insert(cb, true);

            // Re-query so the auto-numbered Name lands before we back-link.
            cb = [
                SELECT Id, Name, Event_Type__c, URL__c, Status__c, Attempt_Number__c
                FROM RI_Callback__c
                WHERE Id = :cb.Id
                LIMIT 1
            ];

            adapter.writeCallbackName(parentId, cb.Name);
            return cb;
        } catch (Exception e) {
            Database.rollback(sp);
            throw e;
        }
    }

    /**
     * @description Looks up the parent's callback-reference field via the
     *              registered adapter and queues a dispatcher for the matching
     *              pending row. No-op when the parent type has no adapter,
     *              the parent has no callback registered, or the row is
     *              already past pending (the RetryScheduler handles `failed`).
     */
    public static void enqueueForParent(Id parentId) {
        if (parentId == null) {
            return;
        }
        RI_CallbackParentAdapter adapter = RI_CallbackParentRegistry.forParentId(parentId);
        if (adapter == null) {
            return;
        }
        String callbackName = adapter.readCallbackName(parentId);
        if (String.isBlank(callbackName)) {
            return;
        }
        enqueueByCallbackName(callbackName);
    }

    /**
     * @description Lower-level enqueue keyed by the callback's Name. Filters
     *              to `pending` rows — `failed` retries are handled by
     *              RI_CallbackRetryScheduler on its own cadence.
     */
    public static void enqueueByCallbackName(String callbackName) {
        if (String.isBlank(callbackName)) {
            return;
        }
        List<RI_Callback__c> rows = [
            SELECT Id
            FROM RI_Callback__c
            WHERE Name = :callbackName AND Status__c = 'pending'
            LIMIT 1
        ];
        if (rows.isEmpty()) {
            return;
        }
        RI_CallbackDispatcher.enqueue(rows[0].Id);
    }

    /**
     * @description Re-dispatches the parent's existing RI_Callback__c row with
     *              a new Event_Type__c. Used for every event AFTER the initial
     *              registration (which still goes through `schedule()`):
     *              SF-side status transitions, inbound PATCH/DELETE echoes,
     *              etc. **Does NOT insert a new row.** The model is one
     *              callback row per submission; that row carries the URL set
     *              at registration and the current dispatch state.
     *
     *              Resets dispatch state on the row (Attempt_Number__c=1,
     *              HTTP_Status_Code__c=null, etc.) so the dispatcher treats
     *              this as a fresh attempt. The URL is preserved.
     *
     *              Returns null when the parent type has no adapter, the
     *              parent never registered a callback, or required inputs are
     *              missing.
     */
    public static RI_Callback__c dispatchEvent(Id parentId, String eventType) {
        if (parentId == null || String.isBlank(eventType)) {
            return null;
        }
        RI_CallbackParentAdapter adapter = RI_CallbackParentRegistry.forParentId(parentId);
        if (adapter == null) {
            return null;
        }
        String callbackName = adapter.readCallbackName(parentId);
        if (String.isBlank(callbackName)) {
            // Parent never registered a callback — nothing to dispatch.
            return null;
        }
        List<RI_Callback__c> rows = [
            SELECT Id, Name, Event_Type__c, URL__c, Status__c, Attempt_Number__c
            FROM RI_Callback__c
            WHERE Name = :callbackName
            LIMIT 1
        ];
        if (rows.isEmpty()) {
            return null;
        }
        RI_Callback__c cb = rows[0];
        cb.Event_Type__c = eventType;
        cb.Status__c = 'pending';
        cb.Attempt_Number__c = 1;
        cb.HTTP_Status_Code__c = null;
        cb.Error_Message__c = null;
        cb.Last_Attempted_At__c = null;
        cb.Delivered_At__c = null;
        cb.Next_Retry_At__c = null;
        cb.Request_Payload__c = null;
        cb.Response_Body__c = null;
        update cb;
        RI_CallbackDispatcher.enqueue(cb.Id);
        return cb;
    }

    /**
     * @description GET-projection helper. Returns null when the parent type
     *              has no adapter or no callback is registered. The list-of-
     *              maps shape is what REST consumers serialize into the
     *              callbacks array on the envelope.
     */
    public static List<Map<String, Object>> loadForParent(Id parentId) {
        if (parentId == null) {
            return null;
        }
        RI_CallbackParentAdapter adapter = RI_CallbackParentRegistry.forParentId(parentId);
        if (adapter == null) {
            return null;
        }
        String callbackName = adapter.readCallbackName(parentId);
        if (String.isBlank(callbackName)) {
            return null;
        }
        return loadByCallbackName(callbackName);
    }

    /**
     * @description Lower-level load keyed by callback Name. Returns at most
     *              one entry (the model has one callback row per parent),
     *              wrapped in a list for parity with the legacy API shape.
     */
    public static List<Map<String, Object>> loadByCallbackName(String callbackName) {
        if (String.isBlank(callbackName)) {
            return null;
        }
        List<RI_Callback__c> rows = [
            SELECT
                Id,
                Name,
                Event_Type__c,
                URL__c,
                Status__c,
                Attempt_Number__c,
                HTTP_Status_Code__c,
                Last_Attempted_At__c,
                Next_Retry_At__c,
                Delivered_At__c,
                Error_Message__c
            FROM RI_Callback__c
            WHERE Name = :callbackName
            LIMIT 1
        ];
        if (rows.isEmpty()) {
            return null;
        }
        List<Map<String, Object>> out = new List<Map<String, Object>>();
        for (RI_Callback__c r : rows) {
            Map<String, Object> entry = new Map<String, Object>();
            entry.put('callbackId', r.Id);
            entry.put('callbackName', r.Name);
            entry.put('eventType', r.Event_Type__c);
            entry.put('url', r.URL__c);
            entry.put('status', r.Status__c);
            entry.put('attemptNumber', r.Attempt_Number__c);
            entry.put('httpStatusCode', r.HTTP_Status_Code__c);
            entry.put('lastAttemptedAt', r.Last_Attempted_At__c);
            entry.put('nextRetryAt', r.Next_Retry_At__c);
            entry.put('deliveredAt', r.Delivered_At__c);
            entry.put('errorMessage', r.Error_Message__c);
            out.add(entry);
        }
        return out;
    }
}
