# CAP API — Implementation Guide

A complete reference for the Carrier Application Platform (CAP) callback integration: architecture, configuration, deployment, and operations. Use this document when standing up CAP in a new Salesforce org, migrating between sandboxes, or onboarding to the codebase.

> **Companion docs**
> - [`submission-api.yaml`](submission-api.yaml) — OpenAPI 3 spec (request/response shapes, error codes)
> - [`cap-sf-schema-mapping.md`](cap-sf-schema-mapping.md) — JSON ↔ Salesforce field-by-field mapping
> - [`cap-callback-refactor-plan.md`](cap-callback-refactor-plan.md) — historical record of the Phase 1–2.2 callback refactor
> - [`webhook-receiver-guide.md`](webhook-receiver-guide.md) — guide for partners receiving CAP callbacks
> - [`department-lob-matrix.md`](department-lob-matrix.md) — allowed `department × lineOfBusiness` combinations

---

## 1. Overview

CAP exposes a versioned REST API (`/api/v2/cap/*`) that lets partners (Agency Height, Bold Penguin, future integrations) push insurance submissions into Salesforce. The ingest path creates `Submission__c`, `VRNA__Policy__c`, `Account`, `Contact`, and per-policy `RI_Submission_Policy_Status__c` link rows. As underwriters work the submission inside Salesforce, status transitions emit **outbound callbacks** back to the originating partner — a Stripe-style webhook stream of past-tense events (`SUBMISSION.CLAIMED`, `SUBMISSION.QUOTE_SENT`, `SUBMISSION.BOUND`, …).

### Key properties

- **Server-owned identities.** Partners never dictate Salesforce IDs. POST bodies may carry caller-controlled correlation IDs (`xSubmissionId`, `xPolicyId`) which are persisted and echoed back, but Salesforce always generates and surfaces its own 18-char `Id`. See [`feedback_cap_api_no_legacy_ids`].
- **Stateful callbacks.** One `RI_Callback__c` row per submission, mutated in place on every event. The callback URL is registered at the initial POST and reused for every subsequent dispatch.
- **Auth via Auth0 mint pattern.** Per-partner OAuth client_credentials flow handled by the shared `RI_Auth0TokenService` / `RI_Auth0MintHelper` infrastructure (reused from the `ratingMaster` module). Secrets stay in Salesforce's External Credential vault — never in code, never in metadata.
- **Late-binding routing.** Source identifier on the `Submission__c` maps to a `Service_API_Setting__mdt` row that determines the audience, NC, and EC at dispatch time. Adding a new partner integration is a single CMT row + an EC/NC pair — zero Apex change.
- **Resilient retry.** Failed deliveries are retried by `RI_CallbackRetryScheduler` on a 1m → 5m → 30m → 2h → 12h backoff schedule (5 attempts max) before transitioning to `abandoned`.

---

## 2. High-level architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              PARTNER (e.g. Agency Height)                   │
└─┬─────────────────────────────────────────────────────────────────────▲─────┘
  │ 1. POST /api/v2/cap                                                 │
  │    (envelope + callbackUrl + xSubmissionId + policies[].xPolicyId)  │ 5. Outbound webhook
  │                                                                     │    (past-tense event +
  │                                                                     │     per-policy snapshot)
┌─▼─────────────────────────────────────────────────────────────────────┴─────┐
│                              SALESFORCE (CAP module)                        │
│                                                                             │
│   RI_CapRestApi.handlePost                                                  │
│       ↓                                                                     │
│   RI_CapJsonSanitizer ────► allowlist-based JSON normalization              │
│       ↓                                                                     │
│   RI_CapApiValidator ─────► business-rule validation (LOB/dept matrix, …)   │
│       ↓                                                                     │
│   RI_CapIngestService                                                       │
│       ├── Account dedupe + insert/update                                    │
│       ├── Contact insert/upsert                                             │
│       ├── Submission__c envelope insert (incl. External_Submission_Id__c)   │
│       └── RI_CallbackService.schedule(SUBMISSION.CREATED, env.Id, URL)      │
│                ↓ inserts ONE RI_Callback__c row,                            │
│                  writes its Name onto Submission.Callback_Name__c           │
│                                                                             │
│   RI_CapPolicyQueueable (one per policy, async)                             │
│       ├── insert VRNA__Policy__c + drivers + vehicles + coverages           │
│       ├── insertStatusLink → RI_Submission_Policy_Status__c (Status=Unclaimed)│
│       └── finalize → RI_CallbackService.enqueueForParent(envelope)          │
│                                                                             │
│   UW action in SF UI (Claim / Send Quote / Confirm Payment / Mark Lost)     │
│       ↓                                                                     │
│   RI_SubmissionStatusSyncService.recordTransition(policyId, newStatus)      │
│       └── updates RI_Submission_Policy_Status__c.Status__c                  │
│                                                                             │
│   RI_Submission_Policy_Status_Trigger (after update)                        │
│       └── RI_SubmissionStatusSyncService.handleAfterUpdate                  │
│             ├── lookup event type via RI_Submission_Status_Map__mdt         │
│             └── RI_CallbackService.dispatchEvent(parentId, eventType)       │
│                    └── MUTATES the existing RI_Callback__c row              │
│                        (Event_Type__c ← past-tense constant; resets state)  │
│                        then RI_CallbackDispatcher.enqueue                   │
│                                                                             │
│   RI_CallbackDispatcher (Queueable)                                         │
│       ├── resolve handler via RI_Callback_Event_Handler__mdt                │
│       ├── handler.buildPayload(callback, attempt)                           │
│       ├── lookupParentSource → Submission.Source__c                         │
│       ├── RI_Auth0TokenService.getToken(source)                             │
│       │      └── Service_API_Setting__mdt.getInstance(source) lookup        │
│       │      └── RI_Auth0MintHelper.mint → callout:NC/oauth/token           │
│       │             body: grant_type + audience + {!$Credential.…}          │
│       │             cache token in Cache.Org (local.auth0Tokens)            │
│       ├── HTTP POST → RI_Callback__c.URL__c                                 │
│       │             headers: Content-Type, User-Agent,                      │
│       │                      Authorization: Bearer <jwt>                    │
│       └── persist outcome on RI_Callback__c (delivered/failed/abandoned)    │
│                                                                             │
│   RI_CallbackRetryScheduler (Schedulable, ~5m cadence)                      │
│       └── re-enqueue rows where Status='failed' AND Next_Retry_At__c<=now   │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Component inventory

### 3.1 Apex classes

| Class | Role |
|---|---|
| `RI_CapRestApi` | REST controller — `@HttpPost`, `@HttpGet`, `@HttpPatch` on `/api/v2/cap/*` (ingest, read, update) |
| `RI_CapSupportRestApi` | Separate REST controller on `/api/v2/cap/support/*` for support-only operations (callback retry). Class-level access is the entire authorization model — only granted by `RI_CAP_Support_User`. |
| `RI_CapDTO`, `RI_CapPolicyDTO`, `RI_PolicyReadDTO` | Typed DTOs for inbound/outbound JSON |
| `RI_CapJsonSanitizer` | Pre-deserialize allowlist filter (drops unknown keys with a warning) |
| `RI_CapApiValidator` | Business rule validation (LOB×department, required fields) |
| `RI_CapIngestService` | Orchestrates envelope insert, account dedupe, contacts, kick off policy queueables |
| `RI_CapPolicyQueueable` | Per-policy async upsert (`VRNA__Policy__c` + children + link row) |
| `RI_CapSearchService` | GET projection helpers (list / search) |
| `RI_CapUnderwritingService` | `underwriting` attribute persistence |
| `RI_CapDuplicateDetector` | Natural-key account dedupe |
| `RI_CapTierCExtractor` | Captures wire-only fields with no SObject column (→ `RI_Submission_Attribute__c`) |
| `RI_CapNaturalKeyHasher` | Account fingerprint hashing |
| `RI_CapExternalIdGenerator` | Server-side external-id assignment for child entities |
| **Callback layer** | |
| `RI_CallbackEvents` | Canonical event-type constants (past-tense, `OBJECT.VERB`) |
| `RI_CallbackService` | Public facade: `schedule(eventType, parentId, url)`, `dispatchEvent(parentId, eventType)`, `enqueueForParent`, `loadForParent` |
| `RI_CallbackParentRegistry` / `RI_CallbackParentAdapter` / `RI_SubmissionCallbackAdapter` | Generic parent-type adapter pattern |
| `RI_CallbackEventHandlerResolver` | Looks up handler class by `Event_Type__c` via `RI_Callback_Event_Handler__mdt` |
| `RI_CallbackEventHandler` (interface) / `RI_CallbackEventHandlerBase` | Handler contract |
| `RI_SubmissionCreateCallbackHandler` | `SUBMISSION.CREATED` payload builder |
| `RI_SubmissionUpdateCallbackHandler` | `SUBMISSION.UPDATED` + all 7 per-status events (`CLAIMED`, `INFO_REQUESTED`, `QUOTE_SENT`, `BIND_REQUESTED`, `BOUND`, `LOST`, `EXPIRED`) |
| `RI_SubmissionDeleteCallbackHandler` | `SUBMISSION.DELETED` |
| `RI_CallbackDispatcher` | Queueable: handler + auth + HTTP + state transitions |
| `RI_CallbackRetryScheduler` | Scans `failed` rows on cron schedule, re-enqueues due retries |
| `RI_CallbackEventTypeMapSelector` | Per-source `eventType` translation cache. `translate(source, internalEventType) → externalEventType` from `RI_Callback_Event_Type_Map__mdt`. Returns null when no mapping configured — handlers fall back to the internal value. |
| **Status sync** | |
| `RI_SubmissionStatusMapSelector` | Caches `RI_Submission_Status_Map__mdt` rows by status picklist value |
| `RI_SubmissionPolicyStatusSelector` | Selectors for the per-policy link table |
| `RI_SubmissionStatusSyncService` | Trigger orchestrator: `handleAfterUpdate`, `recordTransition`, `skipOutboundCallback` static guard |
| **Auth0 mint (shared with ratingMaster)** | |
| `RI_Auth0TokenService` | `getToken(serviceKey)`, `getTokenForceRefresh(serviceKey)`, `invalidate(serviceKey)` — cached in `Cache.Org` partition `local.auth0Tokens` |
| `RI_Auth0MintHelper` | Wraps the `client_credentials` POST to the partner's auth0 with `{!$Credential.…}` merge fields |
| `RI_Auth0TokenDTO` / `RI_Auth0Exception` | Helpers |

### 3.2 Triggers

| Trigger | Object | Body |
|---|---|---|
| `RI_Submission_Policy_Status_Trigger` | `RI_Submission_Policy_Status__c` (after update) | `RI_SubmissionStatusSyncService.handleAfterUpdate(Trigger.oldMap, Trigger.newMap)` |

### 3.3 Custom Objects

| Object | Purpose |
|---|---|
| `Submission__c` | Ingest envelope — one row per `POST /api/v2/cap`. Holds source/channel/agent metadata, account FK, raw payload JSON, per-policy outcomes JSON, callback name back-reference, caller-supplied `External_Submission_Id__c`. |
| `RI_Submission_Policy_Status__c` | Per-policy join between `Submission__c` (Master-Detail) and `VRNA__Policy__c` (Lookup). Carries the AH-facing business status (`Unclaimed → Claimed → Info Needed → Quotes Sent → Bind Requested → Bound`; terminal `Lost` / `Expired`) and the caller-supplied `External_Policy_Id__c`. The trigger driver. |
| `RI_Callback__c` | One row per submission (created at registration, mutated on every event). Holds the URL, current `Event_Type__c`, dispatch state (`pending → in_flight → delivered / failed / abandoned`), attempt counter, retry timestamp, request/response payload for diagnostics. |
| `RI_Submission_Attribute__c` | Catch-all key-value rows for wire-accepted scalars with no dedicated SObject column. |
| `RI_Coverage__c`, `RI_Location__c`, `RI_Beneficiary__c`, `RI_Additional_Insured__c`, `RI_Classification_Code__c` | Per-policy child collections — schemas in [`cap-sf-schema-mapping.md`](cap-sf-schema-mapping.md). |
| `Underwriting_Disclosure__c` / `Underwriting_Attribute__c` | Lenient key/value persistence for the `underwriting` block. |

### 3.4 Custom Metadata Types

| CMT | Records | Purpose |
|---|---|---|
| `RI_Callback_Event_Handler__mdt` | Per event type | Maps `Event_Type__c` (e.g. `SUBMISSION.CLAIMED`) → `Handler_Class__c` (Apex class name). Deployed seed rows for all 10 supported events. |
| `RI_Submission_Status_Map__mdt` | Per status | Maps `RI_Submission_Status__c` picklist value (e.g. `Claimed`) → past-tense `Event_Type__c` constant. Deployed seed rows for 8 statuses. Includes reference columns `Policy_Status__c`, `X_Stage__c`. |
| `Service_API_Setting__mdt` | Per partner | Maps `DeveloperName` (e.g. `Agency_Height`) — which equals `Submission.Source__c` — to `Audience__c`, `Named_Credential_Name__c`, `External_Credential_Name__c`. The single source of truth for partner OAuth routing. Shared with `ratingMaster` module. |
| `RI_Callback_Event_Type_Map__mdt` | Per (source, internal event) | Translates the internal `Event_Type__c` constant to a partner-facing `eventType` string in the outbound payload. Composite key `(Source__c, Internal_Event_Type__c)`. Falls back to the internal value when no row exists. Seeded for `Agency_Height` (10 rows — one per outbound event) with the `SUBMISSION.X` → `SUBMISSION_X` underscore convention their gateway requires. |

### 3.5 Named Credentials & External Credentials (per partner)

| Component | Purpose | Notes |
|---|---|---|
| External Credential (Custom protocol) | Holds `client_id` and `client_secret` as Authentication Parameters | Secrets stay in Salesforce's encrypted vault. Apex never sees them — they're injected at callout time via the `{!$Credential.<EC>.<param>}` merge syntax. |
| Named Credential | URL = the auth0 tenant host (e.g. `https://agencyheight-dev.us.auth0.com`). References the EC. | Used ONLY for the token mint POST (`callout:<NC>/oauth/token`). NOT used for the actual webhook delivery — those POSTs go to `RI_Callback__c.URL__c` directly. |

### 3.6 Remote Site Settings

Per partner webhook host. Required because the dispatcher POSTs to `RI_Callback__c.URL__c` directly (not via `callout:NC`).

### 3.7 Permission Sets

| Permset | Purpose |
|---|---|
| `RI_CAP_API_User` | The integration user (OAuth Run-As of the partner's connected app). Grants exactly the access needed for `/api/v2/cap/*` — field-level + object-level + class accesses for ingest/GET/PATCH. Includes the `UserExternalCredential` read permission required for the dispatcher's Auth0 mint chain (see §8.1 — missing this used to silently fail every callback with a generic 401). |
| `RI_CAP_Support_User` | Standalone, narrowly-scoped permset for support operators using the manual-retry endpoint (§4.6). Grants class access to **`RI_CapSupportRestApi`** + `RI_CallbackDispatcher`, R/W on `RI_Callback__c`, R on the resolution chain (`Submission__c`, `RI_Submission_Policy_Status__c`, `VRNA__Policy__c`), `UserExternalCredential` read, and the `Agency_Height_Webhook_Auth-Renegade Outbound` ECPA grant. Class access alone is the authorization gate — Salesforce returns `INSUFFICIENT_ACCESS` to callers without it. Does NOT grant `RI_CapRestApi` (support callers cannot ingest/PATCH); assign on its own or layer alongside `RI_CAP_API_User` for users who need both. |

---

## 4. Inbound API flow

### 4.1 `POST /api/v2/cap` — submission ingest

Request body shape (canonical fields only — see `submission-api.yaml` for the full schema):

```jsonc
{
  "submission": {
    "source": "Agency_Height",                  // matches Service_API_Setting.DeveloperName
    "agentCode": "AGT-001",
    "channel": "API",
    "callbackUrl": "https://hooks.partner.example/v1/renegade",  // outbound webhook target
    "xSubmissionId": "AH-SUB-12345"             // optional caller correlation id
  },
  "account": { /* mailing address, contact info, etc. */ },
  "contacts": [ /* ≥1, primary_insured required */ ],
  "policies": [
    {
      "lineOfBusiness": "personal_auto",
      "department": "personal",
      "xPolicyId": "AH-POL-001",                // optional per-policy correlation id
      // … LOB-specific fields
    }
  ],
  "underwriting": { /* lenient key/value bag */ }
}
```

**Server-side processing:**

1. **Sanitization** — `RI_CapJsonSanitizer.sanitize` drops unknown keys per a per-shape allowlist. Unknown fields produce a warning log entry but never fail the request. `xSubmissionId` and `xPolicyId` are in the allowlist; adding new partner-specific fields requires updating the sanitizer.
2. **Validation** — `RI_CapApiValidator` checks required fields, LOB×department matrix, etc. Returns 400 with a structured `errors[]` array on failure.
3. **Account dedupe** — natural-key match on email + phone + name; existing accounts are matched, new ones inserted.
4. **Envelope insert** — `Submission__c` row with `Source__c`, `Channel__c`, `External_Submission_Id__c` (from `xSubmissionId`), raw payload JSON, natural-key hash.
5. **Callback registration** — if `callbackUrl` is present, `RI_CallbackService.schedule(SUBMISSION.CREATED, env.Id, callbackUrl)` inserts a `RI_Callback__c` row and writes its `Name` (e.g. `CBK-00012345`) onto `Submission__c.Callback_Name__c`. This is the **only** insert into `RI_Callback__c` for this submission's lifetime — every subsequent event mutates this same row.
6. **Per-policy enqueue** — `RI_CapPolicyQueueable` for each policy: upserts `VRNA__Policy__c` + drivers/vehicles/coverages/locations/beneficiaries, then inserts the `RI_Submission_Policy_Status__c` link row with `Status__c='Unclaimed'`, `External_Submission_Id__c` (from envelope), `External_Policy_Id__c` (from `policies[i].xPolicyId`).
7. **Finalize** — after the last policy queueable completes, `RI_CallbackService.enqueueForParent(env.Id)` queues `RI_CallbackDispatcher` to deliver the `SUBMISSION.CREATED` event.

**Response (HTTP 202 Accepted on success, 206 Partial Content if some policies failed):**

```jsonc
{
  "statusCode": 202,
  "message": "CAP envelope accepted; policies queued",
  "data": {
    "submission": {
      "submissionId": "a8P7z00000iDXjBEAW",     // Salesforce 18-char Id
      "xSubmissionId": "AH-SUB-12345",          // echoed back
      "source": "Agency_Height",
      "createdAt": "2026-06-04T15:54:32.000Z"
    },
    "callbacks": [{ "callbackName": "CBK-00012345", "status": "pending", "url": "..." }],
    "policyJobIds": ["7077z0000B5BOHBAQ4"],
    "contactIds": ["0037z00001MyP6ZAAV"]
  }
}
```

### 4.2 `GET /api/v2/cap/{accountId}` — read envelope

Returns the most recent `Submission__c` for the account with overlaid live state from `VRNA__Policy__c`. Surfaces:

- `submission.xSubmissionId` (echoed)
- `policies[].subStatus` (current AH-facing status, read from `RI_Submission_Policy_Status__c.Status__c`)
- `policies[].xPolicyId` (echoed)
- `callbacks[]` — dispatch history (statuses + timestamps, no payload bodies)

### 4.3 `PATCH /api/v2/cap/submissions/{salesforceId}` — update + status sync

Mutable fields: `status`, `remarks`, `policies[].subStatus`.

`policies[]` array enables partner-driven status updates (e.g. agent marks the submission Lost on the partner side). Matches by `xPolicyId` or `policyId`. **Outbound callbacks are suppressed** for the duration of the inbound DML via `RI_SubmissionStatusSyncService.skipOutboundCallback = true` — the partner already knows; no echo.

### 4.4 `DELETE /api/v2/cap/submissions/{salesforceId}` — soft-delete

(Phase 4 surface. Not yet exercised in production.)

### 4.5 `GET /api/v2/cap/submissions/{id}` — read by submission id

Sibling to `GET /api/v2/cap/{accountId}` but keyed by the submission itself. `{id}` accepts either:

- Salesforce `Submission__c.Id` (18-char `a8P…`), or
- `xSubmissionId` (caller-supplied `External_Submission_Id__c` from the POST body).

Auto-detected via a single OR-filtered SOQL — no separate route. When the same `xSubmissionId` was used on multiple POSTs (idempotent re-submissions, manual replays), the most-recently-created snapshot wins.

Response shape is identical to the accountId GET (routes through the same `buildSubmissionDetail` builder). Returns 404 if the id resolves to no submission.

### 4.6 `POST /api/v2/cap/support/policies/{id}/callback/retry` — support retry

Lives on a **separate `@RestResource` class** (`RI_CapSupportRestApi`, URL prefix `/api/v2/cap/support/*`) so authorization is **declarative class-level access**, not a code-side check. Salesforce returns `401 INSUFFICIENT_ACCESS` before the handler runs for any caller whose permsets don't grant access to the class. Today only `RI_CAP_Support_User` grants it.

Manually trigger an immediate redispatch of the callback associated with a policy, bypassing the scheduled retry timing. Resolves the policy via `RI_Submission_Policy_Status__c → Submission__c.Callback_Name__c → RI_Callback__c`, then runs `RI_CallbackDispatcher.execute(null)` synchronously with the `resetAttempts=true` constructor flag (gives abandoned rows a fresh retry budget). Returns the post-dispatch state so the caller sees the actual result without polling.

`{id}` accepts SF Policy Id or `xPolicyId` (auto-detected — same pattern as §4.5).

Optional body `{"force": true}` allows re-firing an already-delivered callback (default rejects with 409). Default usage:

```bash
curl -X POST 'https://<org>/services/apexrest/api/v2/cap/support/policies/AH-POL-2026-0005/callback/retry' \
  -H "Authorization: Bearer ${TOKEN}"
```

Errors:
- **400** — link row exists but its Submission has no `Callback_Name__c` (envelope never registered a callback URL).
- **401** — caller lacks Apex class access to `RI_CapSupportRestApi` (Salesforce-enforced, before Apex runs).
- **404** — no link row matches the policy id, or callback row not found.
- **409** — callback is already `delivered` and `force` is not set.

Implementation note: the reset semantics are pushed into the dispatcher via the `RI_CallbackDispatcher(callbackId, resetAttempts=true)` constructor — Apex forbids DML before callouts in the same transaction, so the handler can't do the row reset itself. The dispatcher's existing post-callout DML writes the final state.

**Auth — class access is the gate.** No in-code permission check. To extend retry access to another permset, copy the `<classAccesses>RI_CapSupportRestApi</classAccesses>` and `<classAccesses>RI_CallbackDispatcher</classAccesses>` blocks into that permset's XML; no Apex change required. **`RI_CAP_API_User` alone does NOT grant retry access** because the retry endpoint lives in a different class. Permset assignment is per-org and per-user; deploying the metadata does NOT auto-assign it. Use **Setup → Permission Sets → RI CAP Support User → Manage Assignments**, the `sf org assign permset` CLI, or anonymous Apex to grant.

---

## 5. Outbound callback flow

Every dispatched event mutates the **same** `RI_Callback__c` row that was created at the initial `POST`. The Submission's `Callback_Name__c` is written once at registration and never overwritten — so the handler's reverse-lookup (`WHERE Callback_Name__c = :callback.Name`) is stable across the submission's lifetime.

### 5.1 Lifecycle

```
INITIAL POST                  STATUS TRANSITIONS                       RETRY (if delivery fails)
─────────                     ──────────────────                       ─────────────────────────
schedule(eventType, parent,   dispatchEvent(parent, newEventType)      RI_CallbackRetryScheduler
        url)                  ──────────────────────────               (cron, ~5 min cadence)
─────────                     - finds the existing callback row        ─────────
- INSERT RI_Callback__c       - mutates Event_Type__c                  - scans Status='failed'
- Status='pending'            - resets Status='pending',                 AND Next_Retry_At__c <= now
- writes Name onto              Attempt_Number__c=1, …                 - re-enqueues dispatcher
  Submission.Callback_Name__c - enqueues RI_CallbackDispatcher         - max 5 attempts before
                                                                         Status='abandoned'
```

### 5.2 Dispatcher steps

For each `RI_CallbackDispatcher` execution:

1. Read the `RI_Callback__c` row (Event_Type__c, URL__c, attempt counter).
2. Resolve the handler class via `RI_CallbackEventHandlerResolver.resolve(Event_Type__c)` → looks up `RI_Callback_Event_Handler__mdt`. Missing handler → mark `abandoned` with a clear error.
3. `handler.buildPayload(callback, attemptNumber)` — produces the JSON body. The handler reverse-looks-up the parent `Submission__c` and emits a per-policy snapshot. **Per-source `eventType` translation** happens inside the handler — see §5.3 for the mapping mechanics.
4. `lookupParentSource(callback.Name)` — reads `Submission.Source__c` (e.g. `Agency_Height`).
5. **Two-stage token acquisition** (`Source__c` known):
   - **Stage 1** — `RI_Auth0TokenService.getToken(source)`:
     - Cache hit (Cache.Org partition `local.auth0Tokens`) → return cached Bearer token.
     - Cache miss → `Service_API_Setting__mdt.getInstance(source)` → `RI_Auth0MintHelper.mint(cfg)`:
       - POST to `callout:<NC>/oauth/token`
       - Body: `grant_type=client_credentials&audience=<URL-encoded audience>&client_id={!$Credential.<EC>.client_id}&client_secret={!$Credential.<EC>.client_secret}`
       - Cache the returned `access_token` with TTL = `expires_in − 60s`.
   - **Stage 2 — pre-flight refresh** (only if Stage 1 returned blank or threw): `getTokenForceRefresh(source)` skips the cache read and mints fresh. Catches the "EC misconfig / Auth0 5xx / stale cache" cases at the cost of one extra callout, avoiding a wasted POST + receiver 401 round-trip.
   - **All exceptions logged via `Logger.warn`** (no silent swallow). The stage error is captured into a local `tokenStageError` string for use in step 7.
6. Build `HttpRequest`:
   - `endpoint = row.URL__c` (the partner's webhook URL as registered)
   - `Content-Type: application/json`, `User-Agent: Renegade-Callback/1`
   - If token resolved: `Authorization: Bearer <jwt>`
   - 30s timeout
7. Send. **401 inline force-refresh:** if the receiver responds 401, run `getTokenForceRefresh` once and re-POST inline before declaring failure (catches mid-cache audience / scope changes). Then persist outcome:
   - `2xx` → `Status__c = 'delivered'`, `Delivered_At__c = now`.
   - `non-2xx` or IO exception → `Status__c = 'failed'`, `Next_Retry_At__c = now + backoff(attempt)`, increment `Attempt_Number__c`. After 5 attempts → `Status__c = 'abandoned'`.
   - **`Error_Message__c` prefix.** When both token stages failed AND the receiver returned non-2xx, the error message is prefixed `Token: <stage error> | HTTP <code>: <status>` so post-mortem inspection shows the real cause (permset gap, missing CMT, Auth0 5xx) instead of the receiver's pass-through complaint. Examples:
     - `HTTP 404: null` → clean (auth chain healthy; receiver routed)
     - `Token: getToken failed: You don't have read permissions on the User External Credential object.; force-refresh failed: …  | HTTP 401: Unauthorized` → permset gap (see §8.1)
8. Invoke `handler.onDelivered(callback, response)` or `handler.onAbandoned(callback)` lifecycle hooks (best-effort, exceptions swallowed).

#### Support retry (`resetAttempts=true`)

The §4.6 retry endpoint instantiates the dispatcher via `new RI_CallbackDispatcher(callbackId, /*resetAttempts*/ true)`. This forces step 7's `attempted` value to 1 regardless of the row's stored Attempt_Number__c — giving abandoned rows a real retry budget without doing a pre-callout DML (Apex would reject that as "uncommitted work pending"). The post-callout DML writes the final state as usual.

### 5.3 Event types

| Constant | Fired when |
|---|---|
| `SUBMISSION.CREATED` | Initial POST completes (after envelope + policies persist) |
| `SUBMISSION.UPDATED` | PATCH mutates submission-level fields |
| `SUBMISSION.DELETED` | DELETE marks submission for soft-delete |
| `SUBMISSION.CLAIMED` | UW claims a policy in SF |
| `SUBMISSION.INFO_REQUESTED` | UW sends a doc/info request via SF |
| `SUBMISSION.QUOTE_SENT` | UW delivers quotes to the agent/insured |
| `SUBMISSION.BIND_REQUESTED` | Agent submits a bind request and UW acknowledges |
| `SUBMISSION.BOUND` | Payment confirmed → policy bound |
| `SUBMISSION.LOST` | SF-side decision to mark the policy lost |
| `SUBMISSION.EXPIRED` | Manual UW expiration of a policy |

All constants are defined in `RI_CallbackEvents.cls`. Only `RI_CapIngestService` references constants directly (for `SUBMISSION.CREATED` at envelope finalize); all other events flow through CMT data: `RI_Submission_Status_Map__mdt` → `RI_Callback_Event_Handler__mdt` → `RI_Callback_Event_Type_Map__mdt`.

#### Per-source `eventType` translation

Partners receive their own naming convention via `RI_Callback_Event_Type_Map__mdt`. The translation is keyed on `(Submission.Source__c, callback.Event_Type__c)`:

```
Internal constant ──────► RI_CallbackEventTypeMapSelector ──────► External string
SUBMISSION.CLAIMED        (lookup by source)                       SUBMISSION_CLAIMED  (for Agency_Height)
                                                                   SUBMISSION.CLAIMED   (for any unmapped source)
```

Only the payload's `eventType` field is translated. The `event` field (lowercased dotted form, e.g. `submission.claimed`) always uses the canonical internal value regardless of source — it's the partner-agnostic identifier suitable for log greps and dashboards. Receivers should route on `eventType` and reconcile by `event` if they consolidate logs across multiple partners.

### 5.4 Payload shape (per-status events)

```jsonc
{
  "event": "submission.claimed",                // canonical lowercase dotted form (never translated)
  "eventType": "SUBMISSION_CLAIMED",            // partner-facing — per-source mapping applies (Agency_Height shown)
  "submissionId": "a8P7z00000...",
  "accountId": "0017z00001...",
  "xSubmissionId": "AH-SUB-12345",
  "status": "completed",                        // envelope-level ingest status
  "source": "Agency_Height",
  "channel": "API",
  "agentCode": "AGT-001",
  "submittedAt": "2026-06-04T15:54:32.000Z",
  "policies": [
    {
      "policyId": "a017z00001...",
      "xPolicyId": "AH-POL-001",
      "status": "Claimed",                      // AH-facing sub-status from the link row
      "policyStatus": "Quoting"                 // current VRNA__Policy__c.VRNA__Status__c
    }
  ],
  "policyOutcomes": [...],                       // ingest outcomes per policy
  "attemptNumber": 1,                            // 1-based delivery attempt
  "timestamp": 1749051872000                     // epoch ms
}
```

Receivers should route on `eventType` and reconcile entries in `policies[]` by `xPolicyId` (or `policyId`).

---

## 6. Status lifecycle on `RI_Submission_Policy_Status__c`

| # | Status | Triggered by | Outbound event |
|---|---|---|---|
| 1 | `Unclaimed` | `RI_CapPolicyQueueable` at envelope finalize (initial state) | *(none — initial state)* |
| 2 | `Claimed` | UW Claim action (LWC controller → `recordTransition(policyId, 'Claimed')`) | `SUBMISSION.CLAIMED` |
| 3 | `Info Needed` | UW sends info request | `SUBMISSION.INFO_REQUESTED` |
| 4 | `Quotes Sent` | UW delivers quotes | `SUBMISSION.QUOTE_SENT` |
| 5 | `Bind Requested` | Agent submits bind request | `SUBMISSION.BIND_REQUESTED` |
| 6 | `Bound` | `RI_PaymentConfirmationController.savePaymentConfirmation` (payment confirmed) | `SUBMISSION.BOUND` |
| 7 | `Lost` | `ri_policyMarkAsLost` action / PATCH from partner | `SUBMISSION.LOST` (only if SF-initiated) |
| 8 | `Expired` | Manual UW action | `SUBMISSION.EXPIRED` |

Mapping is driven by `RI_Submission_Status_Map__mdt` (one row per status; the `Event_Type__c` column is the past-tense constant; blank for `Unclaimed`).

### Wired controller call sites

Per the latest implementation (commits `b053cf7ea`, `89c190f69`):

| Status target | File | Method |
|---|---|---|
| `Claimed` | `force-app/main/LeadBank/classes/RI_LeadBankPipelineController.cls` | `claimLeadInternal` |
| `Info Needed` | `force-app/main/default/classes/RI_DocumentRequestHandler.cls` | `saveDocumentRequest` |
| `Bound` | `force-app/main/renewalPipeline/classes/RI_PaymentConfirmationController.cls` | `savePaymentConfirmation` (guarded by `confirmed=true`) |
| `Lost` | `force-app/main/policyPipeline/classes/RI_PolicyPipelineExtractor.cls` | `markAsLost` (bulk-safe, looped) |

`Quotes Sent`, `Bind Requested`, `Expired` — entry points pending corresponding SF UI controllers. Wire `RI_SubmissionStatusSyncService.recordTransition(policyId, '<status>')` into those controllers' success paths when they ship.

---

## 7. Configuration reference

### 7.1 `Service_API_Setting__mdt` rows (per partner)

One row per outbound partner integration. The `DeveloperName` is the source key — partners send their submission with `submission.source = "<DeveloperName>"`.

| Field | Example value | Notes |
|---|---|---|
| `DeveloperName` | `Agency_Height` | Must match `Submission.Source__c` exactly (case-sensitive) |
| `MasterLabel` | `Agency Height` | UI label |
| `Audience__c` | `https://agencyheight-dev.us.auth0.com/api/v2/` | Sent in the OAuth token request body |
| `Named_Credential_Name__c` | `Agency_Height_Webhook` | Used as `callout:<NC>/oauth/token` for mint |
| `External_Credential_Name__c` | `Agency_Height_Webhook_Auth` | Holds the encrypted `client_id` / `client_secret` |

Existing rows on qastageb: `Phoenix`, `Prism_Next` (used by `ratingMaster`), `Agency_Height` (CAP outbound).

The seed file for new partners lives at `force-app/main/submissionApi/customMetadata/Service_API_Setting.<DeveloperName>.md-meta.xml`.

### 7.2 Named Credential setup (per partner)

**Setup → Named Credentials → New** (or use the **Modern** model: External Credential + Named Credential):

| Field | Value |
|---|---|
| Label | `<Partner> Webhook` (e.g. `Agency Height Webhook`) |
| Name | `<Partner>_Webhook` (must match `Service_API_Setting.Named_Credential_Name__c`) |
| URL | The partner's **auth0 tenant host** (e.g. `https://agencyheight-dev.us.auth0.com`). The NC's URL is ONLY used for token mint — `callout:<NC>/oauth/token`. |
| External Credential | the matching EC (below) |
| Enabled For Callouts | ✅ |
| Generate Authorization Header | ❌ unchecked — auth is attached manually to the actual webhook POST |

### 7.3 External Credential setup (per partner)

**Setup → Named Credentials → External Credentials → New**:

| Field | Value |
|---|---|
| Label | `<Partner> Webhook Auth` |
| Name | `<Partner>_Webhook_Auth` (must match `Service_API_Setting.External_Credential_Name__c`) |
| Authentication Protocol | **Custom** |

After creation, on the EC detail page → **Principals** → New:

| Field | Value |
|---|---|
| Parameter Name | `Renegade_Outbound` (or any label) |
| Identity Type | Named Principal |
| Sequence Number | 1 |

Then add **Authentication Parameters** under the principal:

| Name | Value |
|---|---|
| `client_id` | Partner's OAuth client_id |
| `client_secret` | Partner's OAuth client_secret |

> Why Custom protocol, not OAuth 2.0? The OAuth 2.0 protocol's built-in flow doesn't expose a way to add custom token-request parameters (e.g. `audience` for Auth0 client_credentials). The Custom protocol stores the credentials in the encrypted vault and exposes them as `{!$Credential.<EC>.<param>}` merge fields — `RI_Auth0MintHelper` builds the token request body itself, with full control over what gets sent.

### 7.4 Permission Set grants

**Setup → Permission Sets → `RI_CAP_API_User`** → **External Credential Principal Access** → Edit → add `<Partner>_Webhook_Auth — <Principal Name>`.

Without this grant, the `{!$Credential.<EC>.…}` merge fields resolve to empty strings and the token mint POST fails with `invalid_client`.

### 7.5 Remote Site Settings (per partner)

**Setup → Security → Remote Site Settings → New**:

| Field | Value |
|---|---|
| Name | `<Partner>_Webhook_Receiver` (e.g. `Agency_Height_Webhook_Receiver`) |
| URL | The host of the partner's webhook receiver (the host portion of `Submission.callbackUrl` — typically a **different** host from the NC's auth0 URL) |
| Active | ✅ |

The dispatcher posts the actual webhook payload to `RI_Callback__c.URL__c` directly (not via `callout:NC`). Salesforce requires an RSS for any outbound HTTP host that isn't covered by a Named Credential. Without this, the dispatcher fails with `Unauthorized endpoint, please check Setup→Security→Remote site settings`.

### 7.6 `RI_Callback_Event_Type_Map__mdt` rows (per partner, per event)

Optional per-partner translation of the outbound payload's `eventType` field. Only needed when a partner expects a non-default naming convention (e.g. Agency Height accepts `SUBMISSION_CREATED` but not `SUBMISSION.CREATED`).

| Field | Example | Notes |
|---|---|---|
| `DeveloperName` | `Agency_Height_Submission_Claimed` | Composite identifier — no dots permitted in CMT dev names |
| `MasterLabel` | `AH SUBMISSION.CLAIMED` | ≤40 chars (Salesforce limit) |
| `Source__c` | `Agency_Height` | Matches `Submission.Source__c` |
| `Internal_Event_Type__c` | `SUBMISSION.CLAIMED` | The Apex constant (see `RI_CallbackEvents.cls`) |
| `External_Event_Type__c` | `SUBMISSION_CLAIMED` | What the receiver actually wants |
| `Active__c` | `true` | Soft-disable without deleting |

Each row is read once per Apex transaction by `RI_CallbackEventTypeMapSelector`. No row for a `(source, internal)` pair → handler falls back to the internal value (the dotted default). New partners that accept the canonical dotted form need NO rows at all.

Seed files: `force-app/main/submissionApi/customMetadata/RI_Callback_Event_Type_Map.<DeveloperName>.md-meta.xml`. Agency_Height ships with 10 rows (one per outbound event).

---

## 8. Pre-deployment checklist

Before deploying to a new org:

### 8.1 Org-level prerequisites

- [ ] Salesforce edition supports Custom Metadata Types, Platform Cache (Cache.Org), Queueable Apex (any current Enterprise/Unlimited).
- [ ] Platform Cache partition `local.auth0Tokens` exists. If not, create one (any size > 0 KB) at **Setup → Platform Cache → New Platform Cache Partition** with namespace `local` and name `auth0Tokens`. Used by `RI_Auth0TokenService`.
- [ ] The managed package `VRNA` (Veruna) is installed and the version is compatible with what `VRNA__Policy__c` / `VRNA__Account__c` / etc. references in `cap-sf-schema-mapping.md` expect.
- [ ] The deploying user has at least these permissions: Deploy Metadata, Customize Application, Modify All Data (for the deploy itself; the integration user gets the much narrower `RI_CAP_API_User`).
- [ ] **`UserExternalCredential` SObject** read access is granted to whichever user the dispatcher runs as (the API user enqueuing callbacks). `RI_CAP_API_User` and `RI_CAP_Support_User` both declare this explicitly. Without it, `RI_Auth0MintHelper.mint` throws `You don't have read permissions on the User External Credential object` on every dispatch — the silent-swallow regression that masked the real cause as a generic 401 for hours. The dispatcher now surfaces this via `Error_Message__c` (see §5.2), but the deploy gate should still catch missing grants.

### 8.2 Partner-side info to gather

For each partner you'll integrate (e.g. Agency Height):

- [ ] **OAuth token endpoint URL** (the partner's auth0 tenant) — e.g. `https://agencyheight-dev.us.auth0.com/oauth/token`
- [ ] **`client_id`** for the client_credentials grant
- [ ] **`client_secret`**
- [ ] **`audience`** — the identifier of the API the token will access
- [ ] **Webhook receiver URL** — where outbound CAP events should be POSTed
- [ ] **Sample curl** of an expected webhook POST (lets you verify the auth header format the receiver expects)

### 8.3 Source-side prerequisites

- [ ] Branch is clean and rebased onto the target environment's base branch.
- [ ] Local validation run completes (see §9.2).
- [ ] All Apex tests passing locally (or in a sandbox prior to staging).

---

## 9. Deployment procedure

### 9.1 What to deploy

The CAP module lives under `force-app/main/submissionApi/`. Related shared infrastructure lives in:

- `force-app/main/shared/classes/RI_Auth0*` (token service + helper + DTO)
- `force-app/main/default/objects/Service_API_Setting__mdt/` (CMT schema)
- `force-app/main/customExceptions/classes/RI_Auth0Exception.cls`

A typical CAP deploy bundles all of these. The simplest single-shot:

```bash
sf project deploy start \
  --source-dir force-app/main/submissionApi \
  --target-org <alias> \
  --test-level RunSpecifiedTests \
  --tests RI_SubmissionStatusMapSelector_TEST \
  --tests RI_SubmissionStatusSyncService_TEST \
  --tests RI_SubmissionPolicyStatusSelector_TEST \
  --tests RI_StatusEventPayload_TEST \
  --tests RI_CapRestApi_PatchPolicies_TEST \
  --wait 30
```

For production, use `--test-level RunLocalTests` (Salesforce requires it for prod deploys). Adjust the wait time as needed.

### 9.2 Validate-only first

Recommended for any non-sandbox target:

```bash
sf project deploy validate \
  --source-dir force-app/main/submissionApi \
  --target-org <alias> \
  --test-level RunLocalTests \
  --wait 60
```

Validation runs all the same checks (compile + tests) but doesn't commit. Catches compilation errors, missing-field references, and test failures without leaving the org in a half-deployed state.

### 9.3 Source-tracking conflicts

Common on sandboxes where other admins / sources have made changes. Symptom: `There are changes in the org that conflict with the local changes you're trying to deploy.`

Recovery:

- **If your branch should be authoritative**: add `--ignore-conflicts` to overwrite remote changes. Be deliberate — this clobbers any uncommitted org-side admin changes.
- **If you want to inspect remote changes first**: `sf project retrieve start --target-org <alias> --ignore-conflicts` (pulls remote changes into your working tree), inspect the diff, decide.

### 9.4 Post-deploy partner setup (per partner)

Do these in the org's Setup UI after the metadata deploy lands. Order matters — Named Credential needs the External Credential to exist first.

1. **Create the External Credential**:
   - Setup → Named Credentials → External Credentials → New
   - Label: `<Partner> Webhook Auth`, Name: `<Partner>_Webhook_Auth`, Protocol: Custom
   - Save
   - Add a Principal (any label, e.g. `Renegade_Outbound`)
   - Add Authentication Parameters: `client_id` = `<value>`, `client_secret` = `<value>`

2. **Create the Named Credential**:
   - Setup → Named Credentials → Named Credentials → New
   - Label: `<Partner> Webhook`, Name: `<Partner>_Webhook`
   - URL: `<partner's auth0 tenant host>` (e.g. `https://agencyheight-dev.us.auth0.com`)
   - External Credential: the one created above
   - Enabled for Callouts: ✅
   - Generate Authorization Header: ❌ unchecked
   - Save

3. **Add the Service_API_Setting CMT row** (or deploy via metadata seed):
   - Setup → Custom Metadata Types → Service API Setting → Manage → New
   - DeveloperName: `<Partner>` (e.g. `Agency_Height`)
   - Label: `<Partner>`
   - `Audience__c`: `<partner's audience>`
   - `Named_Credential_Name__c`: `<Partner>_Webhook`
   - `External_Credential_Name__c`: `<Partner>_Webhook_Auth`
   - Save

4. **Add the Remote Site Setting**:
   - Setup → Security → Remote Site Settings → New
   - Name: `<Partner>_Webhook_Receiver`
   - URL: the host of the partner's webhook receiver (e.g. `https://hooks.partner.example.com`)
   - Active: ✅
   - Save

5. **Grant External Credential principal access**:
   - Setup → Permission Sets → `RI_CAP_API_User` → External Credential Principal Access → Edit
   - Add `<Partner>_Webhook_Auth — <Principal Name>`
   - Save

6. **Assign the permission set** to the integration user (the OAuth Run-As of the partner's connected app).

7. **Create the Platform Cache partition** (one-time per org):
   - Setup → Platform Cache → New Platform Cache Partition
   - Name: `auth0Tokens`, Namespace: `local`, Size: 1 MB or more
   - Save

---

## 10. Post-deployment verification

### 10.1 Smoke tests

Run these in order. Each one isolates a layer.

**A. Token mint** (verifies auth0 + EC + audience + Service_API_Setting wiring):

```apex
RI_Auth0TokenService.invalidate('<Partner DeveloperName>');
String token = RI_Auth0TokenService.getToken('<Partner DeveloperName>');
System.assert(String.isNotBlank(token), 'token mint failed');
System.debug('token length=' + token.length());
```

Expected: ~900-char RS256-signed JWT.

**B. Apex tests** (verifies the implementation classes):

```bash
sf apex run test --target-org <alias> --test-level RunSpecifiedTests \
  --tests RI_SubmissionStatusMapSelector_TEST \
  --tests RI_SubmissionStatusSyncService_TEST \
  --tests RI_SubmissionPolicyStatusSelector_TEST \
  --tests RI_StatusEventPayload_TEST \
  --tests RI_CapRestApi_PatchPolicies_TEST \
  --result-format human --wait 15
```

Expected: 25 methods, 100% pass.

**C. End-to-end via API** (verifies ingest + status transitions + delivery):

```bash
# 1. POST a CAP submission with callbackUrl pointing at a known receiver
TOKEN=$(sf org display --target-org <alias> --json \
  | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['accessToken'])")
INSTANCE=$(sf org display --target-org <alias> --json \
  | python3 -c "import json,sys; print(json.load(sys.stdin)['result']['instanceUrl'])")

curl -s -X POST "$INSTANCE/services/apexrest/api/v2/cap" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d @smoke-body.json
# → grab the returned submissionId
```

Then drive a transition:

```apex
List<RI_Submission_Policy_Status__c> links = [
    SELECT Id FROM RI_Submission_Policy_Status__c WHERE Submission__c = '<smoke submissionId>'
];
update new RI_Submission_Policy_Status__c(Id = links[0].Id, Status__c = 'Claimed');
```

Wait ~10s, then check the callback:

```bash
sf data query --target-org <alias> --query "
    SELECT Name, Event_Type__c, Status__c, HTTP_Status_Code__c, Error_Message__c
    FROM RI_Callback__c WHERE Name = '<the callback>'"
```

Expected `Event_Type__c = SUBMISSION.CLAIMED`, `Status__c = delivered`, `HTTP_Status_Code__c = 2xx`.

### 10.2 Health-check queries

```sql
-- Currently active callbacks awaiting first delivery
SELECT Name, Event_Type__c, URL__c FROM RI_Callback__c WHERE Status__c = 'pending'

-- Failed callbacks pending retry
SELECT Name, Event_Type__c, Attempt_Number__c, Next_Retry_At__c, Error_Message__c
FROM RI_Callback__c WHERE Status__c = 'failed' ORDER BY Next_Retry_At__c

-- Abandoned (gave up — investigate)
SELECT Name, Event_Type__c, Error_Message__c, LastModifiedDate
FROM RI_Callback__c WHERE Status__c = 'abandoned' ORDER BY LastModifiedDate DESC LIMIT 50

-- Recent transition audit
SELECT Action__c, Status__c, Description__c, CreatedDate FROM RI_Log__c
WHERE Action__c LIKE 'cap_status%' ORDER BY CreatedDate DESC LIMIT 100
```

### 10.3 Schedule the retry job

If not already scheduled in the org, run once:

```apex
System.schedule(
    'CAP Callback Retry',
    '0 5 * * * ?',                    // every hour at :05 — adjust to taste
    new RI_CallbackRetryScheduler()
);
```

Per [`feedback_sf_schedule_minutes_no_lists`]: cron minutes field accepts only a single integer, so for sub-hour cadences (e.g. every 15 min), schedule four separate jobs at `:00`, `:15`, `:30`, `:45`.

---

## 11. Operations & monitoring

### 11.1 Where to look

| Symptom | Where to look |
|---|---|
| Inbound POST returns 4xx/5xx | Salesforce debug logs on the integration user; `RI_Log__c` rows; org request logs |
| Outbound callback never fires | `Submission__c.Callback_Name__c` should be set; check `RI_Callback__c.Status__c` |
| Callback `failed` repeatedly | `Error_Message__c` + `HTTP_Status_Code__c` + `Response_Body__c` on the row |
| Token mint failing | Enable Apex Debug Log; `RI_Auth0MintHelper.mint` throws `RI_Auth0Exception` with the auth0 response body |
| Status transitions not emitting events | Check the trigger `RI_Submission_Policy_Status_Trigger` is Active; check `RI_SubmissionStatusSyncService.skipOutboundCallback` isn't pinned `true`; check the row's `Status__c` actually changed (the trigger filters on diff) |

### 11.2 Common errors

| Error | Cause | Fix |
|---|---|---|
| `Unable to fetch the OAuth token. Error: access_denied. … No audience parameter` | `Service_API_Setting.Audience__c` is blank for the source | Populate the CMT row |
| `invalid_client` from auth0 | `client_id`/`client_secret` wrong on EC, OR permset principal access not granted | Re-enter the EC's Authentication Parameters; re-grant principal access |
| `Unauthorized endpoint, please check Setup→Security→Remote site settings` | The partner's webhook host isn't whitelisted | Add a Remote Site Setting for that host |
| `Handler returned null payload (parent record likely missing)` | `Submission__c.Callback_Name__c` doesn't match this callback (rare under the single-callback-per-submission model — investigate manual edits) | Inspect the parent; rebuild the back-reference if needed |
| Callback stuck `pending` | Dispatcher Queueable didn't fire; check Apex job queue and async limits | Manually re-enqueue: `RI_CallbackDispatcher.enqueue(callbackId)` |

### 11.3 Logging

`RI_LoggingBuilder` writes to `RI_Log__c`. The CAP-specific entries use `Action__c LIKE 'cap_%'`:

- `cap_status_transition` — successful outbound dispatch scheduled
- `cap_status_skip_no_callback` — transition fired but no callback registered

For more verbose diagnostics, enable Apex Debug Log on the integration user; relevant classes log at `LoggingLevel.DEBUG` / `WARN`.

---

## 12. Migration to a new org

### 12.1 Migration checklist

1. **Inventory source org**: list the partners currently configured.
   ```sql
   SELECT DeveloperName, Audience__c, Named_Credential_Name__c, External_Credential_Name__c
   FROM Service_API_Setting__mdt
   ```
   For each partner: the EC name, NC name, RSS hosts.

2. **Deploy metadata**: the full `force-app/main/submissionApi` module + shared `RI_Auth0*` classes + `Service_API_Setting__mdt` schema. Use the validate-then-deploy procedure from §9.

3. **Recreate per-partner config** (UI work — not deployable):
   - External Credentials with their `client_id`/`client_secret` (re-enter from your secrets vault — these are NOT in the source org's metadata export)
   - Named Credentials
   - Remote Site Settings
   - Platform Cache partition `local.auth0Tokens`
   - Permission set External Credential Principal Access grants

4. **Verify the Service_API_Setting rows** are present after deploy. They're deployable as CMT seed files at `force-app/main/submissionApi/customMetadata/Service_API_Setting.<DeveloperName>.md-meta.xml` — if your branch carries them, they auto-deploy. If not, create them manually via Setup → Custom Metadata Types → Manage Records.

5. **Run the smoke** from §10.1 against the new org.

6. **Schedule `RI_CallbackRetryScheduler`** per §10.3.

7. **Update partner-side config** if applicable: the partner needs to point their POST to the new org's REST endpoint, and they may need to whitelist the new Salesforce instance's outbound IP range.

### 12.2 What does NOT migrate automatically

- **EC client_id / client_secret** — Salesforce encrypts and refuses to export them. Must be re-entered manually in the new org.
- **Named Credential URL** — modern NCs store URLs in a way the metadata API sometimes doesn't round-trip cleanly. Verify after deploy.
- **Remote Site Settings** — deployable (`RemoteSiteSetting` metadata) but often managed by org admins outside the source-controlled repo. Add to git if you want them version-controlled.
- **Platform Cache partition** — org-level setting, not metadata-deployable. Create manually once per org.
- **Scheduled Apex jobs** (e.g. `RI_CallbackRetryScheduler`) — `System.schedule` calls live in setup, not metadata. Re-schedule per §10.3 after deploy.

### 12.3 Per-environment differences to expect

| Setting | Sandbox | Production |
|---|---|---|
| Partner audience | typically `https://<partner>-dev.us.auth0.com/...` | `https://<partner>.us.auth0.com/...` |
| Partner client_id / secret | sandbox credentials | production credentials (rotate independently) |
| Webhook receiver URL | partner's sandbox receiver | partner's prod receiver |
| `RI_CallbackDispatcher.MAX_ATTEMPTS` | 5 (default) | 5 (consider increasing for prod) |
| Test deliverability | Apex tests use `Messaging.sendEmail` — sandboxes may have Email Deliverability set to "System email only" which breaks tests. Flip to "All Email" before running RunLocalTests. See [`project_cosmosqa_mail_deliverability`]. | Set per business policy |

---

## 13. Troubleshooting

### 13.1 "I POSTed a submission but the outbound callback never fired"

1. Was `submission.callbackUrl` in the POST body? Check the raw payload on the Submission row.
2. Was the Submission's `Callback_Name__c` populated? If not, `RI_CallbackService.schedule` didn't run — check ingest logs.
3. Is the registered `RI_Callback__c` row's `Status__c = 'pending'`? Or did it already deliver / fail?
4. Was the policy queueable's `finalizeEnvelope` reached? If the policy upsert failed all the way down, the finalize step (which calls `enqueueForParent`) won't run.

### 13.2 "Token mint succeeds locally in tests but fails in production callouts"

- Verify the External Credential's Permission Set grant is in place. The running user must have External Credential Principal Access for the EC, or `{!$Credential.…}` resolves to empty.
- Verify the EC's Authentication Parameters are named **exactly** `client_id` and `client_secret` (matching the merge field references in `RI_Auth0MintHelper.buildBody`).
- Confirm the Named Credential is "Enabled for Callouts" ✅.

### 13.3 "Callbacks deliver to one partner but fail with `Unauthorized endpoint` for another"

Each partner's webhook host needs its own Remote Site Setting. The Named Credential only whitelists the auth0 mint host, not the actual webhook receiver host.

### 13.4 "Rapid status transitions only deliver the last event"

This is documented behavior — the single-callback-per-submission model means rapid bursts within one transaction overwrite the in-flight event. In practice UW actions are minutes apart and the dispatcher runs in < 1s, so this rarely surfaces. See [`cap-sf-schema-mapping.md` → Behavior under rapid sequential transitions](cap-sf-schema-mapping.md).

---

## 14. Reference

### 14.1 File inventory

**Source-controlled:**
- `force-app/main/submissionApi/classes/` — 50+ Apex classes
- `force-app/main/submissionApi/objects/` — custom objects + CMTs
- `force-app/main/submissionApi/customMetadata/` — CMT seed rows for callback handlers, status map, service API settings
- `force-app/main/submissionApi/triggers/` — `RI_Submission_Policy_Status_Trigger`
- `force-app/main/submissionApi/permissionsets/RI_CAP_API_User.permissionset-meta.xml`
- `force-app/main/submissionApi/tests/` — Apex test classes
- `force-app/main/submissionApi/postman/` — Postman collections
- `force-app/main/shared/classes/RI_Auth0*` — token service + mint helper + DTO
- `force-app/main/default/objects/Service_API_Setting__mdt/` — CMT schema
- `docs/openapi/submission-api.yaml` — OpenAPI 3 spec
- `docs/openapi/cap-sf-schema-mapping.md` — schema mapping doc
- `docs/openapi/cap-implementation-guide.md` — this file

**Org-level (NOT in source control, must be configured per org):**
- Named Credentials per partner
- External Credentials per partner (with secrets)
- Remote Site Settings per partner webhook host
- Platform Cache partition `local.auth0Tokens`
- External Credential Principal Access on `RI_CAP_API_User`
- Scheduled Apex job for `RI_CallbackRetryScheduler`

### 14.2 Apex test classes

| Test | Coverage |
|---|---|
| `RI_SubmissionStatusMapSelector_TEST` | CMT cache, active filter, blank event-type returns null |
| `RI_SubmissionPolicyStatusSelector_TEST` | Bulk fetch by ids / submission / policy |
| `RI_SubmissionStatusSyncService_TEST` | Happy path, no-mapping skip, status-unchanged skip, skip-flag honored, `recordTransition` |
| `RI_StatusEventPayload_TEST` | Per-policy snapshot payload, event-name derivation, externals echoed |
| `RI_CapRestApi_PatchPolicies_TEST` | Inbound PATCH applies status, suppresses outbound, reports unknown-policy failures |
| `RI_CallbackDispatcher_TEST` | Dispatch state machine, retry backoff |
| `RI_CallbackHandlers_TEST` | Per-event-type payload assertions |
| `RI_CallbackEventHandlerResolver_TEST` | Event type → handler class lookup |
| `RI_CallbackParentRegistry_TEST` | Parent adapter resolution |
| `RI_CallbackRetryScheduler_TEST` | Cron schedule + re-enqueue logic |
| `RI_CallbackService_TEST` | Schedule + dispatchEvent + loadForParent |
| `RI_CapIngestService_TEST`, `RI_CapPolicyQueueable_TEST`, `RI_CapRestApi_TEST` | Ingest pipeline |
| `RI_Auth0TokenService_TEST`, `RI_Auth0MintHelper_TEST` | Auth0 mint flow (shared with ratingMaster) |

### 14.3 Glossary

| Term | Meaning |
|---|---|
| **Envelope** | One `Submission__c` row — the parent of a CAP-ingested submission |
| **Link row** | One `RI_Submission_Policy_Status__c` — the per-policy join with AH-facing status |
| **Callback** | One `RI_Callback__c` — the dispatch state record for outbound HTTP delivery |
| **Source** | The partner identifier on `Submission.Source__c`; matches `Service_API_Setting.DeveloperName` |
| **xSubmissionId / xPolicyId** | Caller-supplied correlation IDs persisted on the link rows and echoed in outbound payloads |
| **Audience** | The OAuth `audience` parameter — identifies which API the access token grants access to |
| **Mint** | Salesforce's request to the partner's OAuth provider to obtain an access token |
| **Dispatch** | Salesforce's outbound HTTP POST to the partner's webhook receiver with the access token attached |

---

## Document history

- 2026-06-04 — Initial version. Reflects the consolidated callback architecture as of commit `7ba9b1867` (Service_API_Setting-driven routing, Auth0 mint pattern, single-callback-per-submission model).
