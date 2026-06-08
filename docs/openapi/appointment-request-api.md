# Appointment Request API — Draft v0.1

External REST API for partners (Agency Height first, Renegade internal portals
next) to **create carrier appointment requests** in Salesforce.

Status: **DRAFT — pending review.** Open questions in §8.

---

## 1. Endpoint

```
POST /services/apexrest/api/v1/markets/appointment-requests
```

Shares routing + auth with the AHP-55 Markets API
(`force-app/main/restApis/marketsApi/`) — reuses
`RI_ApiRequestValidator`, `RI_ApiResponseEnvelope`, `RI_ApiErrorCode`.

### Headers
| Header | Required | Notes |
| --- | --- | --- |
| `Authorization: Bearer <token>` | Yes | Salesforce OAuth via a per-partner Connected App. |
| `Content-Type: application/json` | Yes | |

Idempotency is carried in the request body (`externalRequestId`), not a header — see §6.

A bearer token is scoped to exactly one `source` — cross-source mixing is
rejected with `403 FORBIDDEN_SOURCE`. `with sharing` on every Apex class.

---

## 2. Request body

```jsonc
{
  "source": "Agency Height",              // "Agency Height" | "Renegade"
  "agentId": "demo-agent-001",            // matches Account.AH_User_Id__c
  "carrierId": "001xx000003NG7zAAG",      // Salesforce 15/18-char Id of Carrier Account
  "statesAppliedFor": ["GA", "FL"],       // 2-char ISO; ≥1
  "targetLOBs": ["Business Automobile"],  // ≥1; from VRNA__Policy_Type picklist
  "whyDoYouNeedThisCarrier": "Existing book needs a BAP market in the SE.",
  "typeOfTargetClient": "Small commercial fleets",
  "targetingSpecificAreas": "Atlanta metro",
  "expectedPoliciesBoundPerMonth": 8,
  "statusCallbackUrl": "https://api.agencyheight.com/webhooks/appointment-status",
  "externalRequestId": "ah-req-2026-05-26-001"   // optional; see §6
}
```

### Field rules

| Field | Type | Required | Validation | Maps to |
| --- | --- | --- | --- | --- |
| `source` | enum | Yes | `Agency Height` \| `Renegade` | scoping + auth (`Source__c` — see Q1) |
| `agentId` | string | Yes | Resolves to exactly one `Account.AH_User_Id__c` | `Request__c.Agent__c` |
| `carrierId` | string | Yes | Carrier Account; `Agent_Visibility__c = true` | `Request__c.Carrier_Name__c` |
| `statesAppliedFor` | string[] | Yes | ≥1, 2-char USPS, deduped, ≤50 | `Request__c.State_Applied_For__c` |
| `targetLOBs` | string[] | Yes | ≥1, each value in `VRNA__Policy_Type` | `Request__c.Target_LOB__c` |
| `whyDoYouNeedThisCarrier` | string | Yes | non-empty after trim | `Request__c.Why_do_you_need_this_carrier__c` |
| `typeOfTargetClient` | string | Yes | non-empty after trim; ≤140 | `Request__c.Type_of_target_client__c` |
| `targetingSpecificAreas` | string | Yes | non-empty after trim; ≤140 | `Request__c.Targeting_any_specific_area__c` |
| `expectedPoliciesBoundPerMonth` | integer | Yes | ≥0 | `Request__c.Expected_Policies_Bound_per_Month__c` |
| `statusCallbackUrl` | string (URL) | Yes | HTTPS only; ≤255; must match the partner's pre-registered host allowlist (see §7) | new `Callback__c` record linked to the companion `Appointment__c` (see §7) |
| `externalRequestId` | string | No | ≤64; idempotency key | `Request__c.External_Request_Id__c` (new — see Q5) |

### Server-set fields (do NOT include in the body)

Mirrors `RI_RNQ_Service.appointmentRequestRecordBuilder`
(force-app/main/ratingAndQuoting/classes/RI_RNQ_Service.cls:111-128):

| Field | Value |
| --- | --- |
| `Request_Type__c` | `'Carrier Appointment'` |
| `Request_Subtype__c` | `'Appointment'` (termination flow is out of scope — see Q6) |
| `Priority__c` | `'Medium'` |
| `Carrier_Appointment_Status__c` | `'Not Started'` |
| `Creation_Source__c` | `'External API'` (new value — see Q4) |
| `Agent_Name__c` | Integration user Id from the Connected App |
| `Status__c` | `'Open'` (Salesforce default) |

---

## 3. Side effect: companion `Appointment__c`

`RI_Request.AfterInsert.handleAppointmentInsert`
(force-app/main/default/classes/RI_Request.cls:157-183) inserts one
`Appointment__c` per `Request__c` when all four conditions hold:

1. `Request_Type__c = 'Carrier Appointment'`
2. `Request_Subtype__c = 'Appointment'`
3. `State_Applied_For__c` not null
4. `Carrier_Name__c` not null

The API guarantees all four (1–2 are server-set; 3–4 are required inputs), so
**the companion `Appointment__c` is always created**. If the insert throws,
the whole transaction rolls back and the API returns 500.

Multiple `Request__c` (and `Appointment__c`) rows for the same
`(Agent, Carrier)` pair are valid — one per LOB × state combination. Dedup
is only via the idempotency key (§6).

---

## 4. Success response — `201 Created`

```jsonc
{
  "code": 201,
  "message": "Created",
  "data": {
    "id": "a0Bxx0000004CxYEAU",
    "name": "REQ-001234",
    "status": "Open",
    "createdAt": "2026-05-26T18:42:11Z",
    "agent":       { "id": "001xx000003ABCDAAW", "ahUserId": "demo-agent-001" },
    "carrier":     { "id": "001xx000003NG7zAAG", "name": "ACME Mutual P&C" },
    "appointment": {
      "id": "a0Cxx0000003DxYEAU",
      "name": "APT-005678",
      "carrierAppointmentStatus": "Initiated",
      "states": ["GA", "FL"]
    },
    "links": {
      "self": "/api/v1/markets/appointment-requests/a0Bxx0000004CxYEAU",
      "appointment": "/api/v1/markets/appointments/a0Cxx0000003DxYEAU"
    }
  }
}
```

> **Null fields are omitted, not sent as `null`.** The envelope serializes with
> `JSON.serialize(this, true)`, so any null field disappears from the wire
> payload — e.g. `appointment.dueDate` is absent when `Due_Date__c` is empty
> (shown above). Consumers must treat a missing key as null.
>
> **The create is atomic.** A successful `201`/`200` always includes the
> `appointment` object and `links.appointment`: the `Request__c`, its
> trigger-spawned companion `Appointment__c`, and the status-callback
> subscription are inserted under a single savepoint and rolled back together if
> any step fails. A missing companion `Appointment__c` is therefore never a
> partial success — it is a `500 SERVER_ERROR` with the whole request rolled
> back, not a `201` with the `appointment` block omitted.

An idempotent replay returns the same `data` shape with `code: 200` /
`message: "Success"` instead of `201` / `"Created"` (§6).

The API does not itself create the appointment — it lets the trigger do it,
then re-queries by `Request__c = :requestId` in the same transaction.

---

## 5. Errors

All responses go through `RI_ApiResponseEnvelope`. On error the body is just
`{ code, message }` — `data` is omitted, and null fields are suppressed at
serialization.

**`code` is the numeric HTTP status, and `message` is free text.** There is no
symbolic error-code field in the payload today (the names in the first column
below are for reference only — they do **not** appear on the wire). Example
error body:

```json
{ "code": 404, "message": "Agent not found for agentId: demo-agent-001" }
```

For an unexpected `500`, the body additionally carries a `data` object with the
underlying cause and a transaction id for log correlation (the `message` stays
the generic status text):

```jsonc
{
  "code": 500,
  "message": "Internal Server Error",
  "data": {
    "type": "System.DmlException",
    "detail": "Insert failed. First exception on row 0; first error: INVALID_OR_NULL_FOR_RESTRICTED_PICKLIST, bad value for restricted picklist field: …",
    "line": 181,
    "transactionId": "a1b2c3d4-…"
  }
}
```

> **Security note.** The `500` `data.detail` intentionally exposes internal
> error text (it can name objects/fields/classes). This is enabled for
> trusted-partner debugging; gate it behind a config flag before GA if internal
> detail must not leak to external consumers.

| HTTP `code` | Reference name | Trigger | Example `message` |
| --- | --- | --- | --- |
| 400 | `BAD_REQUEST` | Malformed JSON; required field missing/blank; invalid enum/format. | `"Missing required parameter: agentId"` |
| 403 | `FORBIDDEN_SOURCE` | Caller not authorized for the requested `source`. **Not enforced yet** — `assertAuthorizedForSource` is a stub that allows all sources (see code TODO). | `"Forbidden"` |
| 404 | `AGENT_NOT_FOUND` | `agentId` does not resolve. | `"Agent not found for agentId: …"` |
| 404 | `CARRIER_NOT_FOUND` | `carrierId` does not resolve to a visible Carrier Account. | `"Carrier not found or not visible for carrierId: …"` |
| 409 | `DUPLICATE_REQUEST` | `externalRequestId` reused with a different body (§6). | `"externalRequestId reused with a different request body. Original request: …"` |
| 422 | `UNPROCESSABLE_ENTITY` | Well-formed but business-rule violation (e.g. `expectedPoliciesBoundPerMonth` < 0). | `"expectedPoliciesBoundPerMonth must be greater than or equal to 0"` |
| 500 | `SERVER_ERROR` | Unhandled exception; details land in `RI_Log__c`. | `"Internal Server Error"` |

> **Auth note:** the `401 UNAUTHENTICATED` case is enforced by the Salesforce
> REST/OAuth layer before this Apex runs, so it is not produced by
> `RI_ApiResponseEnvelope` and is omitted from the table above.

---

## 6. Idempotency

Partners SHOULD send the `externalRequestId` body field on every create. The
idempotency channel is the request body only — there is no `Idempotency-Key`
header (resolved Q2). When `externalRequestId` is omitted, idempotency is
skipped and every call creates a new request.

| Scenario | Response |
| --- | --- |
| First call | `201 Created` |
| Same key + same body (within 24h) | `200 OK`, original `data` payload (see Q3) |
| Same key + different body | `409 DUPLICATE_REQUEST`, includes original `id`/`name` |

Keys are scoped per `source` to avoid AH/Renegade collisions.

---

## 7. Status callback to partner

Callbacks are managed by a generic, reusable `Callback__c` object — not
fields parked on `Request__c`. Any object type / record can register
callback subscriptions, so the same dispatch infrastructure handles future
events (policy changes, claim updates, document status, …) without schema
churn.

### 7.1 `Callback__c` object

Polymorphic via the `Target_Object__c` + `Target_Record_Id__c` pair —
Salesforce doesn't permit true polymorphic lookups on custom objects, so
the link is stored as `(SObjectType API name, Salesforce Id)` text.

| Field | Type | Purpose |
| --- | --- | --- |
| `Name` | AutoNumber `CB-{00000}` | |
| `Target_Object__c` | Text (50) | SObject API name being watched (e.g. `Appointment__c`, `Policy__c`). |
| `Target_Record_Id__c` | Text (18), indexed | Id of the specific record. Composite `(Target_Object__c, Target_Record_Id__c)` is the dispatch lookup key. |
| `Source__c` | Picklist (`Agency Height`, `Renegade`, …) | Same model as AHP-55; scopes auth + secret lookup. |
| `Event_Type__c` | Picklist (`appointment.status_changed`, `request.closed`, …) | Drives payload shape and dispatcher filtering. |
| `Trigger_Field__c` | Text (255) | API name of the field whose change fires the callback (e.g. `Carrier_Appointment_Status__c`). Multiple fields allowed via semicolon. |
| `Callback_URL__c` | URL (255) | Partner endpoint. HTTPS only; host-allowlist validated on insert. |
| `Signature_Scheme__c` | Picklist (`HMAC-SHA256`, `Bearer`, `None`) | See Q12. |
| `External_Reference_Id__c` | Text (64) | Partner correlation id; echoed in payload. |
| `Active__c` | Checkbox | Disable without delete. |
| `Status__c` | Picklist (`Pending`, `Delivered`, `Failed`) | Last-delivery state. |
| `Last_Attempt_At__c` | DateTime | |
| `Last_Delivered_At__c` | DateTime | Last 2xx response. |
| `Failure_Count__c` | Number | Resets on success. |
| `Last_Failure_Reason__c` | Text (255) | HTTP status / exception summary. |

### 7.2 Lifecycle for an appointment request

1. `POST /appointment-requests` succeeds → companion `Appointment__c`
   created (§3).
2. The API also inserts ONE `Callback__c`:
   ```
   Target_Object__c          = 'Appointment__c'
   Target_Record_Id__c       = <new Appointment__c Id>
   Source__c                 = <body.source>
   Event_Type__c             = 'appointment.status_changed'
   Trigger_Field__c          = 'Carrier_Appointment_Status__c'
   Callback_URL__c           = <body.statusCallbackUrl>
   Signature_Scheme__c       = 'HMAC-SHA256'   // see Q12
   External_Reference_Id__c  = <body.externalRequestId>
   Active__c                 = true
   ```
3. On every subsequent `Carrier_Appointment_Status__c` change on that
   `Appointment__c`, the generic dispatcher (§7.3) fires the callback.

### 7.3 Generic dispatcher

`RI_CallbackDispatcher` is invoked from `after update` triggers on any
watched object (here: `Appointment__c`). Routing is metadata-driven via
`RI_CallbackTriggerConfig__mdt` (one row per watched SObject), so adding
a new event type to a new object is config + 1 trigger line, not schema
work:

```
RI_CallbackTriggerConfig__mdt
  SObject: Appointment__c
  Watched_Fields: Carrier_Appointment_Status__c
  Event_Type: appointment.status_changed
  Payload_Builder: RI_ApptCallbackPayloadBuilder
```

Dispatch per record:

1. For each changed record, check if any `Trigger_Field__c` changed
   (`Trigger.oldMap` vs `Trigger.newMap`).
2. Query `Callback__c WHERE Target_Object__c = 'Appointment__c' AND
   Target_Record_Id__c IN :changedIds AND Active__c = true AND
   Event_Type__c = '<from mdt>'`.
3. For each match, enqueue a Queueable callout via
   `RI_HttpCalloutUtility`. Async so the originating transaction is never
   blocked by partner availability.

### 7.4 Sample outgoing callout

```http
POST <Callback_URL__c> HTTP/1.1
Content-Type: application/json
X-Renegade-Event: appointment.status_changed
X-Renegade-Callback-Id: a0Dxx0000005EeYEAU
X-Renegade-Signature: sha256=<HMAC of body using shared secret>   // Q12

{
  "event": "appointment.status_changed",
  "callbackId": "a0Dxx0000005EeYEAU",
  "target": {
    "object": "Appointment__c",
    "id": "a0Cxx0000003DxYEAU",
    "name": "APT-005678"
  },
  "data": {
    "carrierAppointmentStatus": "Approved",
    "previousStatus": "In Progress",
    "states": ["GA", "FL"],
    "changedAt": "2026-06-02T14:11:09Z"
  },
  "externalReferenceId": "ah-req-2026-05-26-001"
}
```

### 7.5 Behaviour

- **Async** Queueable callout, so back-office transactions are never
  blocked by partner availability.
- **Retry**: on non-2xx or timeout, exponential backoff 3 times, then
  `Status__c = 'Failed'`, increment `Failure_Count__c`, log to `RI_Log__c`.
  See Q13 for the failure-handling policy.
- **Signature**: HMAC-SHA256 of the request body, hex-encoded, using a
  per-partner shared secret (`RNG_Partner_Secret__mdt` or Named Credential)
  resolved via `Source__c`. See Q12.
- **Host allowlist**: each partner's Connected App registers a set of
  HTTPS hosts; `Callback_URL__c` is rejected at insert if it doesn't
  match. Prevents using Renegade as an SSRF vector.
- **Remote Site Settings / Named Credentials**: partner hosts must be
  pre-registered for Salesforce to allow the callout.

---

## 8. Authorization

- One Connected App per partner (Agency Height, Renegade Portal, …).
- The Connected App's integration user holds a custom permission like
  `RNG_AppointmentRequestAPI_AgencyHeight`.
- `RI_ApiRequestValidator.assertAuthorizedForSource` enforces source scoping.

---

## 9. Open questions

1. **`Source__c` on `Request__c`.** AHP-55 added it on `Carrier_Attribute__c`.
   Mirror on `Request__c` (recommend, for reportability), or treat as
   request-time metadata only?
2. ~~**Idempotency channel.** Body field, header, or both?~~ **Resolved:**
   body field (`externalRequestId`) only — no `Idempotency-Key` header.
   Persisted into `External_Request_Id__c` (composite `source::externalRequestId`)
   for reporting.
3. **Idempotent replay status code.** 200 vs 201 vs 303. Recommend 200.
4. **`Creation_Source__c` new value.** `External API` (single value), or
   per-partner (`Agency Height`, `Renegade Portal`)?
5. **New metadata for this feature.** Confirm:
   - New `Callback__c` object as specified in §7.1
   - New `RI_CallbackTriggerConfig__mdt` custom metadata type for the
     dispatcher
   - `Request__c.External_Request_Id__c` (External Id + Unique, scoped per
     source)
   - `Request__c.Source__c` from Q1
6. **Termination subtype.** Defer to a separate endpoint
   (`POST /appointment-requests/{id}/terminate`) once UX exists? Current
   spec: yes, defer.
7. **Carrier identifier shape.** Salesforce Id only (current), or also
   accept NAIC / NPN / AH-internal id?
8. **Status polling endpoint.** With the callback covering push semantics,
   do we still need `GET /appointment-requests/{id}` in v1 for reconciliation
   when partner drops a callback? Recommend: yes, ship a lightweight GET.
9. **Attachments** (E&O certs etc.). Defer to v1.1?
10. **In-app modal alignment.** `expectedPoliciesBoundPerMonth` is required
    here but the in-app modal (`carrierAppointmentRequest`) doesn't collect
    it. Update the modal to match?
11. **Callback URL — required or optional?** Currently required (so every
    request has a delivery channel). Should we allow partners to opt out
    (no `Callback__c` inserted) and rely on polling instead?
12. **Callback signature scheme.** HMAC-SHA256 with a per-partner shared
    secret (recommend) — or mTLS, or partner-issued bearer token in an
    `Authorization` header? Confirm where the secret lives
    (`RNG_Partner_Secret__mdt` vs Named Credential).
13. **Callback retry policy.** Exponential backoff, 3 attempts then mark
    `Failed` (current spec). Or persistent retry with a daily reaper job?
14. **Callback URL allowlist enforcement.** Per-partner host allowlist
    stored where — `RNG_Partner_Config__mdt`, or as part of the Connected
    App's custom permission? Currently spec'd as the former.
15. **What events besides status change should fire the callback?** E.g.
    request closed, appointment dued/overdue, owner change. The dispatcher
    is generic; each new event is one `RI_CallbackTriggerConfig__mdt` row +
    one payload builder class. v1 ships only
    `appointment.status_changed`; defer the rest.
16. **`Callback__c` polymorphic reference vs typed lookups.** Spec uses
    `(Target_Object__c text, Target_Record_Id__c text)` for full
    flexibility. Tradeoff: no native Salesforce referential integrity, no
    related-list on the parent. Acceptable for v1, or do we also want
    optional typed lookups (`Appointment__c`, `Request__c`, …) maintained
    by a flow for the most common types?
