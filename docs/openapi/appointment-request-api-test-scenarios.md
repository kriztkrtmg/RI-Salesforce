# Appointment Request API — Test Scenarios

Manual / integration test scenarios for
`POST /services/apexrest/api/v1/markets/appointment-requests`
(`RI_AppointmentRequestAPI`).

Each scenario lists **preconditions**, the **request** (headers + body), the
**expected HTTP status + response body**, and **post-conditions to verify** in
Salesforce. Use these for Postman/curl runs against a sandbox, and as the
checklist for the Apex test suite.

> ⚠️ **Live envelope shape vs. draft spec.** The implementation returns a
> numeric `code` and a descriptive `message`:
> ```json
> { "code": 400, "message": "Missing required parameter: agentId" }
> ```
> The draft `appointment-request-api.md` §5 shows *symbolic* codes
> (`BAD_REQUEST`, `AGENT_NOT_FOUND`, …). Those are **not** what the API emits
> today — assert on the numeric `code` and the exact `message` strings below.
> Success responses carry `data`; error responses omit `data` (null fields are
> stripped at serialization).

---

## 0. Test fixtures (shared preconditions)

| Fixture | How to create | Notes |
| --- | --- | --- |
| **Agent** Account | `Type='Employee'`, `AH_User_Id__c='demo-agent-001'` | Resolved by `agentId`. Any agent resolved by the API has `AH_User_Id__c` set, which **bypasses the `Request_Appointment_Pre_Validation` flow** (no carrier-appetite / NIPR-license setup needed — see §8). |
| **Carrier** Account (visible) | RecordType `Carrier_Broker_Billing_Company`, `Agent_Visibility__c=true` | Resolved by `carrierId`. Capture its 18-char Id. |
| **Carrier** Account (hidden) | same RecordType, `Agent_Visibility__c=false` | For the 404-not-visible case. |
| **Non-carrier** Account | any other RecordType | For the 404 wrong-record-type case. |
| Bearer token | OAuth via the partner Connected App | Scoped to one `source`. |
| (optional) `RNG_Partner_Secret__mdt` | `Source__c='Agency Height'`, `Host_Allowlist__c='api.agencyheight.com'` | Only needed for the SSRF/allowlist scenario (§6). Without it the host check **fails open** (any host allowed). |

**curl template** (substitute `$TOKEN`, `$BASE`, carrier Id):

```bash
curl -sS -X POST "$BASE/services/apexrest/api/v1/markets/appointment-requests" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d @body.json -i
```

---

## 1. Validation precedence (read first)

`doPost` fails on the **first** problem it hits, in this fixed order. To test a
later check, everything earlier must be valid.

1. Body present → else **400** `Request body is required`
2. Body parses as JSON → else **400** `Malformed JSON request body`
3. `assertAuthorizedForSource(source)` — **stub today, never throws** (no 403 yet)
4. Body validation, in order:
   `source` → `agentId` → `carrierId` (shape) → `statesAppliedFor` →
   `targetLOBs` → `whyDoYouNeedThisCarrier` → `typeOfTargetClient` →
   `targetingSpecificAreas` → `expectedPoliciesBoundPerMonth` →
   `statusCallbackUrl` → `externalRequestId`
5. Service: resolve **agent** (404) → resolve **carrier** (404) → callback
   **host allowlist** (400) → **idempotency** (200 replay / 409 conflict) →
   insert `Request__c` (trigger spawns `Appointment__c`) → insert `Callback__c`

---

## 2. Happy path — `201 Created`

### 2.1 Fresh create (all fields)

**Pre:** agent `demo-agent-001`, visible carrier (Id `001…ACMEAAG`).

**Body**
```json
{
  "source": "Agency Height",
  "agentId": "demo-agent-001",
  "carrierId": "001xx0000ACMEAAG",
  "statesAppliedFor": ["GA", "FL"],
  "targetLOBs": ["Business Automobile"],
  "whyDoYouNeedThisCarrier": "Existing book needs a BAP market in the SE.",
  "typeOfTargetClient": "Small commercial fleets",
  "targetingSpecificAreas": "Atlanta metro",
  "expectedPoliciesBoundPerMonth": 8,
  "statusCallbackUrl": "https://api.agencyheight.com/webhooks/appointment-status",
  "externalRequestId": "ah-req-2026-06-02-001"
}
```

**Expect: 201**
```json
{
  "code": 201,
  "message": "Created",
  "data": {
    "id": "a0Bxx0000004CxYEAU",
    "name": "REQ-001234",
    "status": "Open",
    "createdAt": "2026-06-02T18:42:11Z",
    "agent":   { "id": "001xx0000AGNTAAW", "ahUserId": "demo-agent-001" },
    "carrier": { "id": "001xx0000ACMEAAG", "name": "ACME Mutual" },
    "appointment": {
      "id": "a0Cxx0000003DxYEAU",
      "name": "APT-005678",
      "carrierAppointmentStatus": "Not Started",
      "states": ["GA", "FL"]
    },
    "links": {
      "self": "/api/v1/markets/appointment-requests/a0Bxx0000004CxYEAU",
      "appointment": "/api/v1/markets/appointments/a0Cxx0000003DxYEAU"
    }
  }
}
```
> `appointment.dueDate` is omitted when null (null-suppression). `createdAt` is
> ISO-8601 **UTC** (`…Z`).

**Verify in SF:**
- `Request__c`: `Request_Type__c='Carrier Appointment'`, `Request_Subtype__c='Appointment'`, `Priority__c='Medium'`, `Carrier_Appointment_Status__c='Not Started'`, `Creation_Source__c='External API'`, `Source__c='Agency Height'`, `Agent__c`=agent, `Carrier_Name__c`=carrier, `State_Applied_For__c='GA;FL'`, `Target_LOB__c='Business Automobile'`, `External_Request_Id__c='Agency Height::ah-req-2026-06-02-001'`, `Idempotency_Body_Hash__c` populated.
- Exactly **one** companion `Appointment__c` (`Request__c`=new request, `State__c='GA;FL'`).
- Exactly **one** `Callback__c`: `Target_Object__c='Appointment__c'`, `Target_Record_Id__c`=appt Id, `Source__c='Agency Height'`, `Event_Type__c='appointment.status_changed'`, `Trigger_Field__c='Carrier_Appointment_Status__c'`, `Callback_URL__c`=body url, `Signature_Scheme__c='HMAC-SHA256'`, `External_Reference_Id__c='ah-req-2026-06-02-001'`, `Active__c=true`, `Status__c='Pending'`.

### 2.2 Fresh create, **no** `externalRequestId`
Same as 2.1 minus `externalRequestId`. **Expect 201.** `External_Request_Id__c`
and `Idempotency_Body_Hash__c` are **not** set; idempotency is skipped, so every
such call creates a new request (no dedup).

### 2.3 `source: "Renegade"`
Same as 2.1 with `"source": "Renegade"` (token must be scoped to Renegade).
**Expect 201**; `Source__c='Renegade'`, composite key prefixed `Renegade::…`.

### 2.4 Boundary values that should still pass
- `expectedPoliciesBoundPerMonth: 0` → **201** (floor is `>= 0`).
- `typeOfTargetClient` / `targetingSpecificAreas` exactly **140** chars → **201**.
- `statusCallbackUrl` exactly **255** chars → **201**.
- `externalRequestId` exactly **64** chars → **201**.
- `statesAppliedFor: ["GA"]` single state → **201**, `states: ["GA"]`.

---

## 3. Idempotency (§6)

Composite key = `source + "::" + externalRequestId`. Body hash = SHA-256 of the
**key-sorted, normalized** JSON (so key reordering/whitespace does not matter).

| # | Scenario | Setup | Expect |
| --- | --- | --- | --- |
| 3.1 | **Replay** — same key + same body | Run 2.1, then resend the identical body | **200** `{"code":200,"message":"Success","data":{…original…}}`. **No** new `Request__c`/`Appointment__c`/`Callback__c`. `data.id` equals the original. |
| 3.2 | **Replay, reordered keys** | Resend 2.1 body with keys shuffled / whitespace changed | **200** replay (hash is normalization-insensitive). |
| 3.3 | **Conflict** — same key + different body | Resend with same `externalRequestId` but e.g. `expectedPoliciesBoundPerMonth: 12` | **409** `{"code":409,"message":"externalRequestId reused with a different request body. Original request: REQ-001234 (a0Bxx0000004CxYEAU)"}`. No new records. |
| 3.4 | **Different key, same body** | Same body, new `externalRequestId` | **201** new request (keys differ → not a replay). |
| 3.5 | **Cross-source isolation** | Same `externalRequestId` under `Agency Height` then `Renegade` | Both **201** — keys are `Agency Height::…` vs `Renegade::…`, never collide. |
| 3.6 | **No key ⇒ no dedup** | Send 2.2 body twice | Two **201**s, two separate requests. |

---

## 4. Transport / body errors — `400`

| # | Scenario | Request | Expect (`code` / `message`) |
| --- | --- | --- | --- |
| 4.1 | Empty body | `POST` with no body | 400 / `Request body is required` |
| 4.2 | Malformed JSON | body = `{ "source": "Agency Height", ` (truncated) | 400 / `Malformed JSON request body` |
| 4.3 | Wrong-typed field | `"expectedPoliciesBoundPerMonth": "eight"` (string, not int) | 400 / `Malformed JSON request body` (deserialization into the typed DTO fails) |
| 4.4 | JSON array root | body = `[]` | 400 / `Malformed JSON request body` |

---

## 5. Field validation

All **400** unless noted. Message is exact. (Keep every *earlier* field valid to
reach the field under test — see §1.)

| # | Field / case | Mutation | `code` / `message` |
| --- | --- | --- | --- |
| 5.1 | `source` missing | omit `source` | 400 / `Missing required parameter: source` |
| 5.2 | `source` invalid | `"source":"AgencyHeight"` | 400 / `Invalid source: AgencyHeight. Allowed values: Renegade, Agency Height` |
| 5.3 | `source` wrong case | `"source":"agency height"` | 400 / `Invalid source: agency height. …` (match is **case-sensitive**) |
| 5.4 | `agentId` missing/blank | omit / `""` | 400 / `Missing required parameter: agentId` |
| 5.5 | `carrierId` missing | omit | 400 / `Missing required parameter: carrierId` |
| 5.6 | `carrierId` bad length | `"001abc"` | 400 / `Invalid carrier Id: 001abc` |
| 5.7 | `carrierId` non-Account type | a valid 18-char **Contact** Id (`003…`) | 400 / `Invalid carrier Id: 003…` |
| 5.8 | `statesAppliedFor` missing/empty | omit / `[]` | 400 / `Missing required parameter: statesAppliedFor` |
| 5.9 | `statesAppliedFor` invalid code | `["GA","ZZ"]` | 400 / `Invalid state code: ZZ` |
| 5.10 | `statesAppliedFor` blank entry | `["GA",""]` | 400 / `Invalid state code: ` |
| 5.11 | `targetLOBs` missing/empty | omit / `[]` | 400 / `Missing required parameter: targetLOBs` |
| 5.12 | `targetLOBs` blank entry | `["Business Automobile",""]` | 400 / `targetLOBs must not contain blank values` |
| 5.13 | `whyDoYouNeedThisCarrier` missing | omit / `""` | 400 / `Missing required parameter: whyDoYouNeedThisCarrier` |
| 5.14 | `typeOfTargetClient` missing | omit | 400 / `Missing required parameter: typeOfTargetClient` |
| 5.15 | `typeOfTargetClient` > 140 | 141-char string | 400 / `typeOfTargetClient exceeds 140 characters` |
| 5.16 | `targetingSpecificAreas` missing | omit | 400 / `Missing required parameter: targetingSpecificAreas` |
| 5.17 | `targetingSpecificAreas` > 140 | 141-char string | 400 / `targetingSpecificAreas exceeds 140 characters` |
| 5.18 | `expectedPoliciesBoundPerMonth` missing | omit | 400 / `Missing required parameter: expectedPoliciesBoundPerMonth` |
| 5.19 | `expectedPoliciesBoundPerMonth` negative | `-1` | **422** / `expectedPoliciesBoundPerMonth must be greater than or equal to 0` |
| 5.20 | `statusCallbackUrl` missing | omit | 400 / `Missing required parameter: statusCallbackUrl` |
| 5.21 | `statusCallbackUrl` non-HTTPS | `http://…` | 400 / `statusCallbackUrl must be an HTTPS URL` |
| 5.22 | `statusCallbackUrl` > 255 | 256-char URL | 400 / `statusCallbackUrl exceeds 255 characters` |
| 5.23 | `externalRequestId` > 64 | 65-char string | 400 / `externalRequestId exceeds 64 characters` |

> **422 is the only non-400 validation error.** It is reserved for the negative
> `expectedPoliciesBoundPerMonth` business-rule violation.

---

## 6. Resolution & security (service layer)

| # | Scenario | Setup | Expect |
| --- | --- | --- | --- |
| 6.1 | **Agent not found** | well-formed body, `agentId` matches no `Account.AH_User_Id__c` | **404** / `Agent not found for agentId: <id>` |
| 6.2 | **Carrier not found** | valid-shape `carrierId` (`001…`) that does not exist | **404** / `Carrier not found or not visible for carrierId: <id>` |
| 6.3 | **Carrier not visible** | carrier exists but `Agent_Visibility__c=false` | **404** / `Carrier not found or not visible for carrierId: <id>` |
| 6.4 | **Carrier wrong record type** | Account Id of correct shape but not the `Carrier_Broker_Billing_Company` record type | **404** / `Carrier not found or not visible …` |
| 6.5 | **Callback host blocked (SSRF)** | seed `RNG_Partner_Secret__mdt` allowlist = `api.agencyheight.com`; send `statusCallbackUrl` on a different host (`https://evil.example.com/hook`) | **400** / `statusCallbackUrl host is not in the registered allowlist for source: Agency Height` |
| 6.6 | **Callback host allowed** | same allowlist; host = `api.agencyheight.com` | **201** |
| 6.7 | **Allowlist fail-open** | **no** `RNG_Partner_Secret__mdt` for the source (or blank allowlist) | **201** — host check is skipped (documented fail-open; tighten when partner configs are seeded). |

---

## 7. Authorization / transport (platform layer)

| # | Scenario | Expect |
| --- | --- | --- |
| 7.1 | Missing/expired bearer token | **401** from the Salesforce REST layer (before Apex runs; not an envelope). |
| 7.2 | Wrong HTTP method (`GET`/`PUT`/`DELETE`) | **405 Method Not Allowed** (only `@HttpPost` is defined). |
| 7.3 | Cross-source token misuse (token scoped to Renegade, body `source:"Agency Height"`) | **Currently 201** — `assertAuthorizedForSource` is a stub. Once wired, expect **403**. Track as a known gap. |
| 7.4 | Unhandled server error (e.g. forced trigger/DML failure) | **500** / `Internal Server Error`; whole transaction rolls back (no partial records). |

---

## 8. Side-effects & flow interaction (verify, not just status)

| # | Scenario | Expect |
| --- | --- | --- |
| 8.1 | **Pre-validation flow bypassed** | Because the resolved agent always has `AH_User_Id__c`, `Request_Appointment_Pre_Validation` is skipped — a create succeeds **even with no carrier appetite / no agent NIPR license**. (Without the bypass this would 500 on a flow custom error.) |
| 8.2 | **Companion appointment always created** | One `Appointment__c` per request (trigger conditions all guaranteed). |
| 8.3 | **Single callback registered** | Exactly one `Callback__c`; field mapping per §2.1. |
| 8.4 | **Multi-state join** | `statesAppliedFor:["GA","FL","TX"]` → `State_Applied_For__c='GA;FL;TX'`, response `states:["GA","FL","TX"]`. |
| 8.5 | **Replay does not duplicate side-effects** | 3.1 replay creates **no** extra `Appointment__c`/`Callback__c`. |

---

## 9. Outbound status callback (async, §7)

After a successful create, exercise the callback dispatcher.

| # | Scenario | Action | Expect |
| --- | --- | --- | --- |
| 9.1 | **Status change fires callback** | Update the companion `Appointment__c.Carrier_Appointment_Status__c` `Not Started → Approved` | Dispatcher enqueues a callout to `Callback_URL__c`; on 2xx → `Callback__c.Status__c='Delivered'`, `Last_Delivered_At__c` set. Outbound body matches §7.4 (`event`, `callbackId`, `target`, `data.carrierAppointmentStatus`/`previousStatus`/`states`/`changedAt`, `externalReferenceId`), headers `X-Renegade-Event`, `X-Renegade-Callback-Id`, `X-Renegade-Signature: sha256=…`. |
| 9.2 | **Non-watched field change** | Update some other Appointment field | No callout; `Callback__c.Status__c` stays `Pending`. |
| 9.3 | **No config for object** | Change a watched field on an object with no `RI_CallbackTriggerConfig__mdt` row | Silent no-op. |
| 9.4 | **Delivery failure / retry** | Partner endpoint returns 5xx / times out | Exponential backoff ×3, then `Status__c='Failed'`, `Failure_Count__c` incremented, `Last_Failure_Reason__c` set, logged to `RI_Log__c`. |
| 9.5 | **Inactive subscription** | `Callback__c.Active__c=false`, then change watched field | No callout. |

---

## 10. Edge cases & known behaviors to confirm

These are worth a deliberate run — the validator does **not** cover them, so the
failure surfaces later (often as **500**) rather than a clean 400.

| # | Input | Current behavior | Note |
| --- | --- | --- | --- |
| 10.1 | Lowercase state codes `["ga","fl"]` | **Passes** validation (case-insensitive check) but is stored verbatim into the `State_Applied_For__c` multipicklist → may **500** at insert if `ga`/`fl` aren't valid picklist values. | Recommend normalizing to upper-case before insert. |
| 10.2 | `targetLOBs:["Not A Real LOB"]` | Passes validation (no picklist-membership check) → **500** at `Request__c` insert (restricted multipicklist). | Consider validating against `VRNA__Policy_Type`. |
| 10.3 | Duplicate states `["GA","GA"]` | No dedup → `State_Applied_For__c='GA;GA'`. | Spec says deduped/≤50; not enforced in code. |
| 10.4 | Unknown JSON fields (e.g. `"foo":1`) | `JSON.deserialize` into the typed DTO **ignores** unknown fields → no error. | Verify this is acceptable (lenient parsing). |
| 10.5 | `expectedPoliciesBoundPerMonth: 8.5` | Non-integer → **400** `Malformed JSON request body` (DTO field is `Integer`). | |
| 10.6 | Very large `statesAppliedFor` (e.g. 60 entries) | No max enforced in code (spec says ≤50). | Multipicklist length limits may 500. |

---

## 11. Suggested run order

1. §0 fixtures → §2.1 happy path (capture `id`, `name`, appt Id).
2. §3 idempotency (replay/conflict) using the §2.1 key.
3. §4 + §5 validation sweep (fast, no DB writes succeed).
4. §6 resolution/security (needs the hidden/non-carrier fixtures + optional mdt).
5. §8 side-effect assertions on the §2.1 record.
6. §9 callback dispatch (update the appointment; mock or stub the partner endpoint).
7. §10 edge cases last (some intentionally produce 500).
