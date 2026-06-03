# Markets API (AHP-55)

Read-only REST API exposing carrier appetite data to Agency Height and Renegade.
All endpoints live under `/api/v1/markets/`. Spec v5.0.0 — see
`.temp/ahp55-carrier-appetite-api.json` for the OpenAPI definition and
`.temp/ahp55-carrier-appetite-examples.json` for request/response examples.

## Endpoints

| Method | Path | Class | Returns |
| ------ | ---- | ----- | ------- |
| GET | `/api/v1/markets/carriers` | `RI_MarketsCarriersListAPI` | Paginated `CarrierSummary` list (offset/size). |
| GET | `/api/v1/markets/carriers/{carrierId}` | `RI_MarketsCarrierDetailAPI` | Single `Carrier` with full source-scoped appetite footprint. |
| POST | `/api/v1/markets/carriers/search` | `RI_MarketsCarriersSearchAPI` | `CarrierSummary` list, **no pagination** — all matches in one response. |

Every response uses the `{ code, message, data }` envelope produced by
`RI_ApiResponseEnvelope`. Null fields are suppressed recursively at
serialization time, so optional payload fields (e.g. `appointments`) disappear
when unpopulated.

## Required vs optional parameters

| Param | Required? | Notes |
| ----- | --------- | ----- |
| `source` | **Yes** | `Renegade` \| `Agency Height`. Maps to `Carrier_Attribute__c.Source__c`. |
| `scope` | No | List **and** search endpoints. `available` (default) \| `mine`. Case-insensitive. With `mine`, the result is restricted to carriers where the resolved agent has ≥1 `Appointment__c` row (still intersected with the active appetite set under `source`). **Empty-agent contract differs by endpoint**: on the list endpoint an unresolved/blank `agentId` under `mine` → empty page, 200; on the search endpoint it → **400** (agentId is otherwise pure enrichment there). |
| `agentId` | No | **External Id** matching `Account.AH_User_Id__c` (Text 50, External Id, Unique). Drives the carrier-level `appointments[]` annotation in every scope; additionally drives the result-set filter when `scope=mine`. When absent OR unresolved under `scope=available` → `appointments` is silently omitted. |
| `searchText` | No | List **and** search endpoints (GET query param / POST body field). Free-text filter — returns only carriers whose **Name** OR carrier-level **Tags** contain the term (case-insensitive, SOQL `LIKE '%term%'`). Trimmed; blank → no filter; capped at 255 chars (→ 400). Applied on top of every other filter, so list `pageInfo.total`/`hasMore` reflect the filtered set. Not available on the detail endpoint. |
| `offset` / `size` | No | Pagination, list endpoint only. Default 0 / 25, max 100. Search has no pagination. Both `available` and `mine` paginate the *filtered* set, so `pageInfo.total` and `hasMore` reflect the requested scope. |

## Source / auth model

- `Source__c` on `Carrier_Attribute__c` scopes every appetite to one catalog.
  Every query in `RI_MarketsCarrierService` adds `WHERE Source__c = :source`
  so a Renegade-authorized call cannot leak Agency Height rows (or vice versa).
- `Appointment_Status__c = 'Active'` is enforced server-side. Rows in
  Prospecting / Approval Pending / Suspended / Terminated are never returned.
- `RI_ApiRequestValidator.assertAuthorizedForSource(source)` is the per-source
  authorization hook. **Stubbed today (always allows)**; will be wired to a
  custom permission like `RNG_MarketsAPI_AgencyHeight` in a follow-up. The
  endpoints already invoke the hook, so wiring is a small surgical change.
- The detail endpoint returns 404 when a carrier has no active appetites under
  the requested source — source segregation is enforced at the detail layer
  the same way it is at list/search.

## Filter cheat sheet (search endpoint)

| Filter | Type | Where evaluated | Target |
| ------ | ---- | --------------- | ------ |
| `state` | single 2-char | SOQL | `Carrier_Attribute__c.State__c` |
| `lob[]` | array | SOQL `IN` | `Carrier_Attribute__c.Appointed_LOBs__c` |
| `regulation` | enum | SOQL `INCLUDES` | `Carrier_Attribute__c.Regulation__c` (appetite-level) |
| `appointmentType` | enum | SOQL `=` | `Account.AH_Appointment_Type__c` |
| `amBest[]` | array | SOQL `IN` | `Account.AMBest_Rating__c` (exact membership, not ordinal) |
| `naics` | single 3–6 digit | **Apex (exact)** | `Carrier_Attribute__c.Eligible_NAICS__c` |
| `searchText` | single free-text | SOQL `LIKE` (carrier-level) | `Account.Name` OR `Account.Tags__c` (contains) |

**Match semantics**: a carrier matches when ≥1 of its appetite rows satisfies
ALL supplied filters together. NAICS is the only filter that decides
membership via in-Apex evaluation; the rest are SOQL. `searchText` is a
carrier-level (not appetite-level) post-filter on the matched carriers: a
carrier survives only if its Name or Tags contain the term.

**Empty `Eligible_NAICS__c`** is treated as "code not present" when a `naics`
filter is active — the legacy "empty = all industries" semantic does NOT
apply during search. When no `naics` is supplied, empty stays empty in the
response payload.

## Agent-appointment data flow

When `agentId` is supplied:

1. Resolve once: `SELECT Id FROM Account WHERE AH_User_Id__c = :agentId LIMIT 1`.
2. Fetch: `SELECT … FROM Appointment__c WHERE Agent__c = :id AND Carrier__c IN :pageCarrierIds`.
3. Multi-state `Appointment__c.State__c` (e.g. `'GA;CA'`) expands to one
   `CarrierAppointment` entry per state in the transformer.
4. All `Carrier_Appointment_Status__c` values pass through unfiltered (raw SF
   picklist values, Terminated included).
5. No agent↔source linkage check — the caller is trusted.

When `agentId` is absent OR resolves to no Account, `appointments` is omitted
entirely from the response (no error, no empty array).

## NAICS-in-Apex constraint

`Carrier_Attribute__c.Eligible_NAICS__c` is a `LongTextArea` storing
comma-separated NAICS codes. SOQL cannot substring-filter on long-text
reliably, so:

1. The search endpoint SOQL-filters by source, state, lob, regulation,
   appointmentType, amBest.
2. `RI_NaicsMatcher.matches(eligible, requested)` runs in Apex over candidate
   rows for the exact-match check.

If NAICS volume grows (large carrier libraries, many candidates per query),
the long-term move is a NAICS junction object so the membership match becomes
a SOQL `IN`. Today's volumes keep the in-Apex filter well inside the
heap/CPU budget.

## Module structure

```
force-app/main/restApis/marketsApi/
├── classes/
│   ├── RI_ApiErrorCode.cls               HTTP code constants
│   ├── RI_ApiResponseEnvelope.cls        { code, message, data } envelope
│   ├── RI_ApiRequestValidator.cls        Source / state / NAICS / carrierId / regulation / appointmentType validators
│   ├── RI_PageRequest.cls                offset/size parsing + bounds clamp (list endpoint only)
│   ├── RI_NaicsMatcher.cls               Exact-match against comma-split Eligible_NAICS__c
│   ├── RI_MarketsCarrierDTO.cls          Response DTOs (CarrierSummary, Carrier, Appetite, CarrierAppointment, PageInfo)
│   ├── RI_MarketsSearchRequestDTO.cls    POST /search request body
│   ├── RI_MarketsCarrierTransformer.cls  SObject → DTO (pure)
│   ├── RI_MarketsCarrierService.cls      SOQL + NAICS filter + agent resolution
│   ├── RI_MarketsCarriersListAPI.cls     GET /carriers
│   ├── RI_MarketsCarrierDetailAPI.cls    GET /carriers/{id}
│   └── RI_MarketsCarriersSearchAPI.cls   POST /carriers/search
├── tests/                                Mirror + RI_MarketsApiTestDataFactory
└── README.md                             (this file)
```

## Required schema

The API depends on:

**`Account`** (carrier records, RT `VRNA__Carrier_Broker_Billing_Company`):
`Logo_URL__c`, `Regulation__c`, `AH_Appointment_Type__c`, `AMBest_Rating__c`,
`Carrier_Portal_URL__c`, `Tags__c`, **`AH_User_Id__c`** (Text 50, External
Id, Unique — on Employee accounts).

**`Carrier_Attribute__c`**: `Source__c`, `Appointment_Status__c`, `State__c`,
`Appointed_LOBs__c`, `Sub_LOBs__c`, **`Regulation__c`** (multipicklist),
`Tags__c`, `Eligible_NAICS__c`, `Turnaround_Time__c`,
`Min_Years_In_Business__c`, `Last_Reviewed__c`, `Commission_Percent__c`.

**`Appointment__c`**: `Agent__c` (→ Account), `Carrier__c` (→ Account),
`State__c` (multipicklist), `Carrier_Appointment_Status__c`.

## Extending with a new filter

To add a new appetite-level filter (e.g. `minimumPolicyCount`):

1. **Decide SOQL vs Apex.** Numeric/exact comparisons on indexed fields → SOQL.
   Substring or composite checks → Apex.
2. **Add the field to `RI_MarketsSearchRequestDTO`.** JSON deserialization
   picks it up by name.
3. **For SOQL filters**: add a conditional `whereClauses.add(...)` in
   `RI_MarketsCarrierService.querySearchCandidates` with a bind variable.
4. **For Apex-side filters**: add a check alongside the NAICS filter loop in
   `searchCarriers`. If it needs a carrier-level field not already loaded,
   pull it via a second targeted SOQL keyed on the matched carrier Id set.
5. **Validate the input** in `RI_ApiRequestValidator` with a new
   `validateXxx` helper and call it from `RI_MarketsCarriersSearchAPI.doPost`.
6. **Add tests** in `RI_MarketsCarrierService_TEST` (filter behavior) and
   `RI_MarketsCarriersSearchAPI_TEST` (endpoint + 400 cases).

## Tests

```bash
sf apex run test \
  --tests RI_NaicsMatcher_TEST \
  --tests RI_PageRequest_TEST \
  --tests RI_ApiRequestValidator_TEST \
  --tests RI_MarketsCarrierTransformer_TEST \
  --tests RI_MarketsCarrierService_TEST \
  --tests RI_MarketsCarriersListAPI_TEST \
  --tests RI_MarketsCarrierDetailAPI_TEST \
  --tests RI_MarketsCarriersSearchAPI_TEST \
  --wait 15
```

Tests defensively skip when the `Carrier_Broker_Billing_Company` or
`Employee` Account record types are not present in the target org via
`RI_MarketsApiTestDataFactory.isSchemaPresent()`, so the suite is safe to
deploy ahead of the AHP-55 schema migration in fresh environments.

## Routing notes

- The detail class uses `/api/v1/markets/carriers/*` (wildcard) and the
  search class uses `/api/v1/markets/carriers/search` (exact). Salesforce
  REST matches the most specific URL first, so `/search` lands on the search
  class. The detail class defensively rejects the literal segment `"search"`
  with a 404 to keep the contract robust if routing order ever changes.
- The list class uses `/api/v1/markets/carriers` (no wildcard) — matches only
  the bare path.

## Appointment Requests (write) + Callback framework

Specs: `docs/openapi/appointment-request-api.md` (contract) and
`docs/openapi/appointment-request-api-flow.md` (object model + flows).

### Endpoint

| Method | Path | Class | Returns |
| ------ | ---- | ----- | ------- |
| POST | `/api/v1/markets/appointment-requests` | `RI_AppointmentRequestAPI` | `201 Created` with the new `Request__c`, its companion `Appointment__c`, and links. `200 OK` on idempotent replay. |

Flow: `RI_AppointmentRequestAPI` → `RI_AppointmentRequestValidator` (shape/business
rules) → `RI_AppointmentRequestService` (resolve agent + carrier, idempotency,
insert `Request__c`). The existing `RI_Request.AfterInsert` trigger spawns the
companion `Appointment__c`; the service re-queries it and registers one
`Callback__c` subscription. Reuses `RI_ApiResponseEnvelope` / `RI_ApiErrorCode`
/ `RI_ApiRequestValidator` from this module.

### Request body (all required except `externalRequestId`)

`source`, `agentId` (→ `Account.AH_User_Id__c`), `carrierId` (visible Carrier
Account), `statesAppliedFor[]`, `targetLOBs[]`, `whyDoYouNeedThisCarrier`,
`typeOfTargetClient`, `targetingSpecificAreas`, `expectedPoliciesBoundPerMonth`,
`statusCallbackUrl` (HTTPS), `externalRequestId` (optional).

Server-set on `Request__c`: `Request_Type__c='Carrier Appointment'`,
`Request_Subtype__c='Appointment'`, `Priority__c='Medium'`,
`Carrier_Appointment_Status__c='Not Started'`, `Creation_Source__c='External API'`,
`Agent_Name__c=` running (integration) user.

### Idempotency

- `External_Request_Id__c` (Text 64, External Id + Unique) stores the COMPOSITE
  key `source + '::' + externalRequestId`, so uniqueness is scoped per source.
- `Idempotency_Body_Hash__c` (Text 64) holds the SHA-256 hex of the
  **key-sorted, normalized** body, so logically identical payloads match
  regardless of key order/whitespace.
- Same key + same body → `200` replay (returns the original record). Same key +
  different body → `409 CONFLICT`. Blank `externalRequestId` → mechanism skipped.

### Callback framework (generic, `RI_Callback*`)

A reusable `Callback__c` object + metadata-driven dispatcher, **not** fields on
`Request__c`. Any SObject record can register a callback via the soft pointer
`(Target_Object__c, Target_Record_Id__c)`.

| Piece | Role |
| ----- | ---- |
| `Callback__c` | Subscription: target pointer, URL, source, event type, watched field, signature scheme, delivery state. |
| `RI_CallbackTriggerConfig__mdt` | One row per watched SObject → watched fields, event type, payload-builder class. Seed row: `Appointment_Status`. |
| `RI_CallbackTriggerDispatcher` | Called from the watched object's `after update` trigger. Filters changed records, queries matching active subscriptions, enqueues delivery. |
| `RI_CallbackDeliveryJob` | `Queueable, Database.AllowsCallouts`. Builds payload, HMAC-SHA256 signs, POSTs via `RI_HttpCalloutUtility`; records Delivered/Failed + retries. |
| `RI_CallbackPayloadBuilder` (interface) / `RI_ApptCallbackPayloadBuilder` | Pluggable payload shape per event. |
| `RI_CallbackSignature` | `X-Renegade-Signature: sha256=<hmac>` helper. |
| `RNG_Partner_Secret__mdt` | Per-source HMAC secret + host allowlist. |

Adding a new event = one `RI_CallbackTriggerConfig__mdt` row + one payload
builder + one `after update` trigger line. The trigger wiring for appointments
lives in `RI_AppointmentTrigger` (`after update` → `RI_CallbackTriggerDispatcher.run`).
The framework classes live here for now but are named to be extractable to a
dedicated module.

### New schema

- `Request__c`: `Source__c` (Picklist), `External_Request_Id__c`,
  `Idempotency_Body_Hash__c`; `Creation_Source__c` gains `External API`.
- `Callback__c` object (+ 14 fields).
- `RI_CallbackTriggerConfig__mdt`, `RNG_Partner_Secret__mdt` CMDTs.

### Tests

```bash
sf apex run test \
  --tests RI_AppointmentRequestValidator_TEST \
  --tests RI_ApptRequestIdempotencyService_TEST \
  --tests RI_AppointmentRequestService_TEST \
  --tests RI_AppointmentRequestAPI_TEST \
  --tests RI_CallbackTriggerDispatcher_TEST \
  --tests RI_CallbackDeliveryJob_TEST \
  --tests RI_ApptCallbackPayloadBuilder_TEST \
  --wait 15
```

Like the read-side suite, these skip cleanly when the required schema/record
types are absent (`RI_MarketsApiTestDataFactory.isAppointmentSchemaPresent()`).

## Known follow-ups

1. Wire `RI_ApiRequestValidator.assertAuthorizedForSource` to a custom
   permission (e.g. `RNG_MarketsAPI_AgencyHeight`) when the connected-app
   identity model lands.
2. If NAICS volume outgrows in-Apex filtering, promote `Eligible_NAICS__c` to
   a junction object so the filter becomes a SOQL `IN`.
3. `Appetite.appointmentStatus` will always read `'Active'` in practice
   because of the server-side floor filter. The field is exposed for fidelity
   and to make any future relaxation of the floor observable.
4. **Protect the HMAC secret.** `RNG_Partner_Secret__mdt.HMAC_Secret__c` is a
   plain Text field today. Move to Protected Custom Metadata or a Named
   Credential before real secrets are stored.
5. **Callback host allowlist is fail-open.** `RI_AppointmentRequestService.enforceCallbackHostAllowlist`
   skips the check when no `RNG_Partner_Secret__mdt` row / blank allowlist
   exists for the source. Tighten to fail-closed once partner configs are
   seeded.
6. **Delivery retry/backoff.** `RI_CallbackDeliveryJob` re-enqueues
   immediately (no timed backoff — unavailable on API 59) and gives up after
   3 attempts. Add a scheduled reaper to re-drive `Pending`/`Failed`
   subscriptions with real backoff.
7. **Dispatcher enqueue ceiling.** `RI_CallbackTriggerDispatcher` enqueues one job per
   matching subscription; a bulk update touching >50 watched records in one
   transaction would hit the 50-`enqueueJob` limit. Batch deliveries into a
   single job (or chunk) before high-volume status updates land.
