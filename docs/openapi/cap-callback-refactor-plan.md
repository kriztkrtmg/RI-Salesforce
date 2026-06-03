# Callback Refactor — Generic Event-Driven Model

**Status:** ✅ Complete on `release/qa-bijaya/1.0.0` (qastageb). All phases (1, 2.1, 2.2) plus legacy class deletion (Step 9) and schema drop (Step 12) shipped 2026-06-03. Sibling sandboxes and prod pending.
**Author:** Aman Maharjan
**Last reviewed:** 2026-06-03
**Companion docs:**

- `webhook-receiver-guide.md` — current receiver contract (URL on submission, NC-based auth, retry semantics).
- `cap-schema-gap-resolution-plan.md` — sibling refactor planning doc; same tone/structure.

## Landed commits

| Commit | Scope |
|---|---|
| `3f0f3e7f8` | Phase 1 — schema (`RI_Callback__c`, `RI_Callback_Event_Handler__mdt`, `RI_Callback_Source_Routing__mdt`) + handler skeleton |
| `c464e4b36` | Phase 1 follow-up — coverage for `primeCache` and base-class no-op hooks |
| `0329cbfe2` | Drop `Named_Credential__c` from `RI_Callback__c`; NC resolved at dispatch via parent source + routing CMT |
| `e39657168` | Phase 2.1 — generic `RI_CallbackService` + `RI_CallbackDispatcher` + `RI_CallbackRetryScheduler` |
| `cb2dc9cf8` | Phase 2.2 — past-tense events (`RI_CallbackEvents.SUBMISSION_CREATED/UPDATED/DELETED`) + call-site cutover in `RI_CapIngestService` / `RI_CapPolicyQueueable` / `RI_CapRestApi` |
| `bd95c516c` | Step 9 cleanup — delete 6 legacy webhook classes + their `_TEST` siblings (`0Af7z00000uLlWjCAK`) |
| `3bce40c94` | Step 12 cleanup — drop `Submission_Callback__c` SObject + `CAP_Webhook_Endpoint__mdt` CMT + 1 CMT row (`0Af7z00000uLlrhCAC`) |

The rest of this document remains as the historical plan — useful when applying the same refactor to other parent types (e.g. `Carrier_Appointment__c`).

---

## Goal

Convert the Submission-bound webhook stack into a generic callback layer that:

1. Has **no foreign key from the callback back to the Submission**. The parent owns the reference instead.
2. Is driven by **explicit event types** (`SUBMISSION.CREATED`, `SUBMISSION.UPDATED`, `SUBMISSION.DELETED`, future `CARRIER_APPOINTMENT.*`, etc.).
3. Dispatches via an **Event Handler interface** with one implementation per event type. New events are added by writing a new handler class and a CMT row — no dispatcher edits.
4. Uses **Named Credentials** for outbound authentication (M2M, typically OAuth client_credentials) instead of CMT-stored signing secrets. If no Named Credential applies, the callout fires without an auth header.
5. Preserves the existing **queue + retry semantics** — backoff schedule (1m → 5m → 30m → 2h → 12h), max attempts, state machine — unchanged.

---

## Current state (as-is)

| Concern | Implementation today |
|---|---|
| SObject | `Submission_Callback__c` — master-detail child of `Submission__c` (cascade-deleted with parent) |
| Registration | `RI_CapCallbackService.schedulePending(submissionId, callbackUrl)` creates one `pending` row per delivery |
| Dispatch trigger | `RI_CapCallbackService.enqueueForSubmission(submissionId)` from `RI_CapPolicyQueueable.finalizeEnvelope` |
| Dispatcher | `RI_CapWebhookDispatcher` — Queueable, fixed payload via `RI_CapWebhookPayloadBuilder.build(submissionId, attempt)` |
| Auth | HMAC-SHA256 via `RI_CapWebhookSignature` using `CAP_Webhook_Endpoint__mdt.Signing_Secret__c` |
| Allowlist | `RI_CapWebhookAllowlist` resolves URL hostname against active `CAP_Webhook_Endpoint__mdt` rows |
| Retry | `RI_CapWebhookRetryScheduler` Schedulable, scans `failed` rows past `Next_Retry_At__c` every 5 min |
| Event derivation | Implicit — `payloadBuilder.deriveEvent(status) = "submission." + status.lowercase()` |

The dispatcher hardcodes Submission semantics throughout: SOQL on `Submission__c`, payload shape with Submission fields. Adding a second parent type today means duplicating most of the stack.

---

## Target state (to-be)

### New SObject: `RI_Callback__c`

Replaces `Submission_Callback__c`. Generic — **no FK to any parent**. Each parent type that needs callbacks stores the callback's `Name` in a field on its own record (one-way reference, parent → callback).

| Field | Type | Purpose |
|---|---|---|
| `Name` | AutoNumber `CBK-{00000000}` | Identifier. Stored in the parent record's `Callback_Name__c` field. |
| `Event_Type__c` | Text(80) | `SUBMISSION.CREATED`, `SUBMISSION.UPDATED`, `SUBMISSION.DELETED`, future `CARRIER_APPOINTMENT.*`. Drives handler resolution. |
| `URL__c` | URL(255) | Destination — preserved from current model. |
| `Status__c` | Picklist | `pending`, `delivered`, `failed`, `abandoned`, `in_flight` — same state machine as today. |
| `Attempt_Number__c` | Number(2,0) | Same — increments after each failed attempt. |
| `HTTP_Status_Code__c` | Number(3,0) | Last response code. |
| `Request_Payload__c` | LongTextArea(131072) | Last POST body sent. |
| `Response_Body__c` | LongTextArea(32768) | Last response body (truncated). |
| `Error_Message__c` | LongTextArea(2000) | Last failure message. |
| `Last_Attempted_At__c` | DateTime | Stamp from the last dispatch attempt. |
| `Next_Retry_At__c` | DateTime | Scheduler key. |
| `Delivered_At__c` | DateTime | Set when status transitions to `delivered`. |

**Sharing:** standard `ReadWrite` (was `ControlledByParent` — no longer applicable). Callbacks survive parent deletion as an audit trail. If a parent type ever needs cascade cleanup, an `after delete` trigger on that parent can null out / archive callbacks by joining through the parent's `Callback_Name__c`.

### Parent → callback reference

Each parent type that wants callbacks gets a `Callback_Name__c` text field storing the callback's `Name`:

- `Submission__c.Callback_Name__c` — Text(12) — stores `CBK-XXXXXXXX`.
- Future: `Carrier_Appointment_Request__c.Callback_Name__c` (or whatever the SObject is called) — same shape.

This is a **one-way** relationship by design:

- **Parent → callback:** `SELECT … FROM RI_Callback__c WHERE Name = :parent.Callback_Name__c LIMIT 1`. O(1) lookup.
- **Callback → parent:** the dispatched handler is event-type-specific (`RI_SubmissionCreateCallbackHandler` knows it's for Submission), so reverse lookup happens inside the handler:
  ```apex
  Submission__c parent = [
      SELECT Id, Status__c, Account__c, Source__c, …
      FROM Submission__c
      WHERE Callback_Name__c = :callback.Name
      LIMIT 1
  ];
  ```

This is why we **don't** carry `Parent_Object_Type__c` / `Parent_Record_Id__c` columns on `RI_Callback__c`. The earlier draft of this plan proposed them for debuggability; the redundancy with `Callback_Name__c` on the parent and the drift risk between the two stores outweighed the convenience. Each handler queries the parent type it knows about.

**Trade-off accepted:** ad-hoc SOQL that asks "what parent owns this callback row?" without knowing the event type requires querying each candidate parent type one at a time. Acceptable — debugging from a callback Id is rare; we mostly trace parent → callback.

### Event types and handler interface

Event types are uppercase, dotted, `OBJECT.VERB` shaped. Initial set:

| Event Type | Triggered by | Handler |
|---|---|---|
| `SUBMISSION.CREATED` | `POST /api/v2/cap` ingest finalize | `RI_SubmissionCreateCallbackHandler` |
| `SUBMISSION.UPDATED` | `PATCH /api/v2/cap/submissions/{id}` (Phase 4) | `RI_SubmissionUpdateCallbackHandler` |
| `SUBMISSION.DELETED` | `DELETE /api/v2/cap/submissions/{id}` (Phase 4) | `RI_SubmissionDeleteCallbackHandler` |
| `CARRIER_APPOINTMENT.CREATED` | future | `RI_CarrierAppointmentCreateCallbackHandler` |

Interface:

```apex
public interface RI_CallbackEventHandler {
    /** Builds the JSON body that gets POSTed. Called once per delivery attempt. */
    String buildPayload(RI_Callback__c callback, Integer attemptNumber);

    /** Post-success hook (e.g., update parent record state). Optional — default no-op. */
    void onDelivered(RI_Callback__c callback, HttpResponse response);

    /** Post-abandon hook fired after the retry cap is reached. Optional — default no-op. */
    void onAbandoned(RI_Callback__c callback);
}
```

Convention: provide an abstract base `RI_CallbackEventHandlerBase` with no-op defaults for `onDelivered` and `onAbandoned` so handlers only override what they need.

### Handler resolution — `RI_Callback_Event_Handler__mdt`

New custom metadata mapping event type → handler class:

| Field | Example |
|---|---|
| `DeveloperName` | `Submission_Create` |
| `Event_Type__c` | `SUBMISSION.CREATED` |
| `Handler_Class__c` | `RI_SubmissionCreateCallbackHandler` |
| `Active__c` | `true` |

Dispatcher:

```apex
RI_Callback_Event_Handler__mdt row = lookup(callback.Event_Type__c);
Type t = Type.forName(row.Handler_Class__c);
RI_CallbackEventHandler handler = (RI_CallbackEventHandler) t.newInstance();
String body = handler.buildPayload(callback, attempt);
// … HTTP send …
handler.onDelivered(callback, resp); // or handler.onAbandoned(callback);
```

If no row matches `Event_Type__c`, the callback is marked `abandoned` with an explicit error — never silently dropped.

### Auth via Named Credentials

`CAP_Webhook_Endpoint__mdt` and `RI_CapWebhookSignature` get deprecated and then deleted. Replaced by:

- **One Named Credential per partner** (`Agency_Height_Webhook`, `Carrier_X_Webhook`, etc.) configured with OAuth client_credentials, base URL, token endpoint — all admin-managed in Setup.
- **Single source of truth: `RI_Callback_Source_Routing__mdt`** maps partner identifier (`Submission__c.Source__c`) → NC API name.
- **Late binding at dispatch.** The callback row carries **no** NC reference. The handler queries its parent record, reads the partner identifier, and resolves the NC via `RI_CallbackRouter.resolveByPartnerSource(source)` at dispatch time. Admin updates to the routing CMT apply to in-flight retries.
- Dispatcher resolution:

```apex
String nc = handler.resolveNamedCredential(callback);  // delegates to RI_CallbackRouter
if (String.isNotBlank(nc)) {
    req.setEndpoint('callout:' + nc + path);  // SF injects auth header
} else {
    req.setEndpoint(callback.URL__c);          // no auth header (per spec)
}
```

If a NC was specified but doesn't exist at callout time, Salesforce raises a `CalloutException` — captured by the existing failure path and retried per the backoff schedule (so a temporarily-misnamed NC self-heals if added later).

The callback row deliberately does NOT carry a `Named_Credential__c` field — that would create two stores of the same routing info and drift between the CMT and the row when admin updates the mapping. The handler resolves fresh on every attempt.

### Allowlist disposition

Drop `RI_CapWebhookAllowlist` and `CAP_Webhook_Endpoint__mdt` entirely. SSRF protection moves to:

- The wire validator — `submission.callbackUrl` is already validated for shape; tighten to require HTTPS and either a known hostname or a registered NC.
- Named Credential semantics — any callout going through `callout:NC` is implicitly trusted because NCs are admin-managed.

For callbacks scheduled internally (not from wire input), the URL is server-controlled so SSRF doesn't apply.

---

## Class topology

```
                       ┌──────────────────────────────────┐
                       │       RI_CallbackService         │
                       │   (registration + enqueue)       │
                       │  + schedule(eventType, parent,   │
                       │     url, namedCred): RI_Callback │
                       │  + enqueueForParent(parentId)    │
                       │  + load(parentId): summary list  │
                       └─────────────────┬────────────────┘
                                         │ inserts
                                         ▼
                       ┌──────────────────────────────────┐
                       │       RI_Callback__c (row)       │
                       │   Event_Type, URL, NC, Status,   │
                       │   Attempt_Number, Next_Retry_At, │
                       │   …                              │
                       └─────────────────┬────────────────┘
                                         │ dispatched by
                                         ▼
            ┌──────────────────────────────────────────────────────┐
            │       RI_CallbackDispatcher (Queueable)              │
            │  1. resolve handler via                              │
            │     RI_Callback_Event_Handler__mdt[Event_Type__c]    │
            │  2. handler.buildPayload(row, attempt)               │
            │  3. POST via callout:NC or raw URL                   │
            │  4. handler.onDelivered / onAbandoned                │
            │  5. status + retry bookkeeping (1m→5m→30m→2h→12h)    │
            └──────────────────────────────────────────────────────┘
                                         ▲
                                         │ scheduled retries
                                         │
            ┌──────────────────────────────────────────────────────┐
            │     RI_CallbackRetryScheduler (Schedulable)          │
            │     every 5 min — picks failed past Next_Retry_At    │
            └──────────────────────────────────────────────────────┘

            Handlers (one class per event type):
            ┌──────────────────────────────────────────────────────┐
            │ RI_CallbackEventHandler  (interface)                 │
            │   + buildPayload(callback, attempt) : String         │
            │   + onDelivered(callback, response) : void           │
            │   + onAbandoned(callback) : void                     │
            └──────────────┬───────────────────────────────┬───────┘
                           │                               │
            ┌──────────────▼──────────────┐  ┌─────────────▼────────────────┐
            │ RI_SubmissionCreate         │  │ RI_CarrierAppointmentCreate  │
            │ CallbackHandler             │  │ CallbackHandler (later)      │
            └─────────────────────────────┘  └──────────────────────────────┘
```

---

## Phasing

Implemented in independently-deployable phases so production is never broken in flight.

### Phase 1 — Schema + handler skeleton (safe, additive)

- Create `RI_Callback__c` SObject + 12 fields listed above.
- Create `RI_Callback_Event_Handler__mdt` CMT + 1 row for `SUBMISSION.CREATED`.
- Create `RI_CallbackEventHandler` interface + optional `RI_CallbackEventHandlerBase` abstract class.
- Create `RI_SubmissionCreateCallbackHandler` (initially returns the same payload shape as today's `RI_CapWebhookPayloadBuilder` so receivers don't notice a change at cutover).
- Add `Submission__c.Callback_Name__c` Text(12).
- Permset (`RI_CAP_API_User`) entries for the new SObject, CMT, and field.
- **No behavior change.** Old `Submission_Callback__c` stack still runs in parallel.

**Tests:** unit test for handler resolution (event type → class), unit test for `RI_SubmissionCreateCallbackHandler.buildPayload` parity with the old payload.

### Phase 2 — Dispatcher + service rewrite (the actual switchover)

- `RI_CallbackService` (new):
  - `schedule(eventType, parentRecordId, url, namedCred): RI_Callback__c` — creates the row, populates the parent's `Callback_Name__c` field with the auto-numbered Name.
  - `enqueueForParent(parentRecordId)` — finds the callback via the parent's `Callback_Name__c` and kicks off the dispatcher.
  - `loadForParent(parentRecordId)` — for GET response embedding.
- `RI_CallbackDispatcher` (new) — Queueable mirroring the current dispatcher's state machine + backoff, but with handler-driven payload and NC-driven auth.
- `RI_CallbackRetryScheduler` (new) — same logic on the new SObject.
- Update `RI_CapIngestService.insertEnvelope` to call `RI_CallbackService.schedule` (with `Event_Type__c = 'SUBMISSION.CREATED'`).
- Update `RI_CapPolicyQueueable.finalizeEnvelope` to call `RI_CallbackService.enqueueForParent(envelope.Id)`.
- Update GET projection to use `RI_CallbackService.loadForParent`.
- **Feature flag:** Custom Setting `CAP_Settings__c.Use_Generic_Callbacks__c` (Boolean). New code paths gated on the flag; default false on deploy, flip to true after smoke verifies the new flow.

**Tests:** end-to-end POST → flag-on path → `RI_Callback__c` row created, handler invoked, dispatcher state transitions correctly. Plus retain old-path tests until Phase 3.

### Phase 3 — Remove old stack

- Delete `RI_CapCallbackService`, `RI_CapWebhookDispatcher`, `RI_CapWebhookPayloadBuilder`, `RI_CapWebhookAllowlist`, `RI_CapWebhookRetryScheduler`, `RI_CapWebhookSignature`.
- Destructive manifest entry for `CAP_Webhook_Endpoint__mdt` (mirrors the pattern in `manifest/destructive-envelope-cleanup/`).
- Optional one-shot Apex to copy historical `Submission_Callback__c` rows into `RI_Callback__c` if forensic history matters; otherwise leave on the old SObject until the SObject itself is dropped in a later destructive cycle.
- Drop `Submission_Callback__c` SObject (separate destructive manifest, paced for safety).
- Update permset (`RI_CAP_API_User`).
- Remove the feature flag.

### Phase 4 — UPDATE / DELETE handlers (ongoing)

Whenever PATCH and DELETE on `/api/v2/cap/submissions/{id}` start emitting callbacks:

- Add `Submission_Update` and `Submission_Delete` rows to `RI_Callback_Event_Handler__mdt`.
- Add `RI_SubmissionUpdateCallbackHandler` and `RI_SubmissionDeleteCallbackHandler` classes implementing `RI_CallbackEventHandler`.
- The infrastructure already supports them — no changes to dispatcher, scheduler, or service.

---

## Decisions locked

| # | Decision | Rationale |
|---|---|---|
| 1 | Object name `RI_Callback__c` | Matches the recent `RI_*` SObject convention (`RI_Additional_Insured__c`, `RI_Classification_Code__c`, `RI_Submission_Attribute__c`). |
| 2 | **No `Parent_Object_Type__c` / `Parent_Record_Id__c` on callback** | Handler is event-type-specific and knows its parent type. Carrying both fields would duplicate the parent's `Callback_Name__c` and introduce drift risk. Reverse lookup uses SOQL inside the handler. |
| 3 | Parent stores callback `Name`, not Id | Stable, human-readable, easy to echo in API responses. |
| 4 | Allowlist dropped — SSRF guarded at wire validator + implicit via NCs | Aligns with "use NCs instead of CMT". The CMT-based allowlist was load-bearing only because the old model trusted any URL the dispatcher saw. |
| 5 | HMAC signing removed at Phase 3 | Replaced by NC bearer tokens. Receivers that already verify HMAC are notified and migrated in the cycle before Phase 3 deletes the signer. |
| 6 | Feature flag = Custom Setting (instance-level) | Per-sandbox flip without a deploy. |
| 7 | No automatic backfill of `Submission_Callback__c` → `RI_Callback__c` | Forensic value of historical rows is low; if needed, a one-shot Apex script before the destructive Phase 3 deploy. |
| 8 | One callback per parent (today) | The new model permits N-per-parent without schema changes (parent's `Callback_Name__c` would become a list / child relationship later); not in scope for the initial refactor. |

---

## Migration

| What | When | How |
|---|---|---|
| Existing partners' receiver code | Before Phase 3 | Communicate NC-based auth migration. Partners that today verify HMAC need to either switch to OAuth verification or be granted a single-tenant NC. |
| Old callback rows in `Submission_Callback__c` | Phase 3 destructive | Decide per the team's audit needs: discard (acceptable), or one-shot copy into `RI_Callback__c` with derived `Event_Type__c = 'SUBMISSION.CREATED'`. |
| `Submission__c` rows already in flight | Phase 2 cutover | The feature flag gates new behavior. Pre-flag submissions keep their old callbacks running through the old stack. Post-flag submissions use the new stack. No mid-flight conversion. |
| `CAP_Webhook_Endpoint__mdt` rows | Phase 3 | Drop via destructive manifest after partner migration confirmed. |

---

## Estimated effort

| Phase | Effort | Risk |
|---|---|---|
| 1 — Schema + handler skeleton | ~half-day | Low — purely additive |
| 2 — Dispatcher + service rewrite + cutover | ~1 day | Medium — exercises the feature flag; needs smoke test against qastageb |
| 3 — Destructive cleanup | ~half-day + destructive deploy window | Medium — depends on partner migration timing |
| 4 — UPDATE/DELETE handlers (per event) | ~2 hours each | Low — new code only |

Total core refactor: **~2 dev days** excluding Phase 4 add-ons and partner-coordination time for Phase 3.

---

## Open questions

None blocking Phase 1. The Phase 3 destructive cleanup is gated on partner migration off HMAC verification — track that separately.

---

## Related

- `webhook-receiver-guide.md` — receiver-side contract (HMAC verification today; rewrite at Phase 3 to describe OAuth/NC verification).
- `cap-schema-gap-resolution-plan.md` — sibling refactor doc; same author, same shape.
- `manifest/destructive-envelope-cleanup/` — destructive-manifest pattern reused for Phase 3.
- `cap-post-required-fields.md` — `submission.callbackUrl` validator rules; tightened during Phase 2 to require HTTPS + (allowlisted host OR registered NC).
