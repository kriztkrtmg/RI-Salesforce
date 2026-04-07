# MCP REST API — Manual Test Plan

**Version:** 4.0.0
**Target Org:** Pandora Sandbox
**Base URL:** `https://renegadeinsurancellc--pandora.sandbox.my.salesforce.com/services/apexrest`
**Auth:** Bearer token (Connected App OAuth 2.0 `client_credentials` flow)
**Swagger UI:** `https://renegadeinsurancellc--pandora.sandbox.my.salesforce-sites.com/apidocs`

---

## Setup

### 1. Get an Access Token

```bash
curl -X POST https://test.salesforce.com/services/oauth2/token \
  -d "grant_type=client_credentials" \
  -d "client_id=YOUR_CONNECTED_APP_CLIENT_ID" \
  -d "client_secret=YOUR_CONNECTED_APP_CLIENT_SECRET"
```

Copy the `access_token` from the response. Use it in all requests as:
```
Authorization: Bearer <access_token>
Content-Type: application/json
```

### 2. Gather Test Data

Before testing, find real record IDs from the pandora sandbox:

| Data Needed | How to Find | Example |
|-------------|-------------|---------|
| Account ID | Search any customer in SF | `001Ov00000XXXXXXX` |
| Policy ID | Open any policy record | `a0BOv00000XXXXXXX` |
| Policy Number | From policy record | `POL-XXXX-XX-XXXXX` |
| Contact ID | Related list on Account | `003Ov00000XXXXXXX` |
| Customer Phone | From Account record | `8325551234` |
| Customer Email | From Account record | `john@example.com` |

Fill in the IDs below before testing (replace `{ACCOUNT_ID}`, `{POLICY_ID}`, etc.).

---

## Test Cases

### Legend
- **P** = Pass (got expected status code + response shape)
- **F** = Fail (unexpected status code or response)
- **S** = Skip (can't test due to missing data)

---

## 1. Account API

### TC-1.1: GET Account by ID
```
GET /api/v2/mcp/accounts/{ACCOUNT_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid Account ID | 200, `data` has Account fields (Name, Phone, Email, Agency, Branch) | | |
| 2 | Invalid ID (`001000000000000AAA`) | 404, "No account found" | | |
| 3 | Malformed ID (`NOT_AN_ID`) | 404 or 500 | | |
| 4 | No ID (just `/api/v2/mcp/accounts/`) | 400, "Account ID is required" | | |

### TC-1.2: GET Policies for Account
```
GET /api/v2/mcp/accounts/{ACCOUNT_ID}/policies
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Account with policies | 200, `data` is array of Policy objects | | |
| 2 | Account with no policies | 404, "No policies found" | | |
| 3 | Invalid Account ID | 404 | | |

### TC-1.3: POST Search Accounts
```
POST /api/v2/mcp/accounts/search
```

**Test by Phone:**
```json
{
  "searchType": "phone",
  "phone": "{CUSTOMER_PHONE}"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid phone | 200, `data.accounts` has matches | | |
| 2 | Non-existent phone (`0000000000`) | 200, empty results | | |

**Test by Email:**
```json
{
  "searchType": "email",
  "email": "{CUSTOMER_EMAIL}"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 3 | Valid email | 200, `data.accounts` has matches | | |

**Test by Name + Zip:**
```json
{
  "searchType": "name_zip",
  "firstName": "John",
  "lastName": "Smith",
  "zipCode": "77001"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 4 | Valid name+zip | 200 | | |
| 5 | Missing lastName | 400, "lastName and zipCode are required" | | |

**Test by Policy Number:**
```json
{
  "searchType": "policy_number",
  "policyNumber": "{POLICY_NUMBER}"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 6 | Valid policy number | 200, `data.policyResults.policies` has match | | |

**Test by VIN:**
```json
{
  "searchType": "vin",
  "vin": "1HGBH41JXMN109186"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 7 | Valid VIN (if available) | 200 | | |

**Error cases:**
| # | Scenario | Body | Expected | Status | Notes |
|---|----------|------|----------|--------|-------|
| 8 | Missing searchType | `{}` | 400 | | |
| 9 | Invalid searchType | `{"searchType":"invalid"}` | 400 | | |
| 10 | No body | (empty) | 400 | | |
| 11 | Wrong path | POST to `/api/v2/mcp/accounts/invalid` | 400 | | |

---

## 2. Policy API

### TC-2.1: GET Policy Details
```
GET /api/v2/mcp/policies/{POLICY_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid Policy ID | 200, `data.policy` has full details, `data.vehicles`/`schedules`/`coverages` present | | |
| 2 | Invalid Policy ID | 404 | | |
| 3 | No ID | 400 | | |

**Verify response has:** policy, vehicles (for auto), schedules (for home), coverages, policyChanges

### TC-2.2: POST Search Policies
```
POST /api/v2/mcp/policies/search
```
| # | Scenario | Body | Expected | Status | Notes |
|---|----------|------|----------|--------|-------|
| 1 | By policy number | `{"searchType":"policy_number","policyNumber":"{POLICY_NUMBER}"}` | 200, `data.policies` has match | | |
| 2 | By phone | `{"searchType":"phone","phone":"{CUSTOMER_PHONE}"}` | 200 | | |
| 3 | No body | (empty) | 400 | | |

---

## 3. Context API

### TC-3.1: GET Full Context
```
GET /api/v2/mcp/context/{RECORD_ID}
```
| # | Scenario | Record ID | Expected | Status | Notes |
|---|----------|-----------|----------|--------|-------|
| 1 | Account ID | `{ACCOUNT_ID}` | 200, `data` has `account`, `policies`, and optionally `callLogs`, `openTasks`, `emails`, `smsEvents` | | |
| 2 | Policy ID | `{POLICY_ID}` | 200, similar structure | | |
| 3 | Invalid ID | `001000000000000AAA` | 404 | | |
| 4 | No ID | (empty path) | 400 | | |

**Verify:** Response keys only appear when data exists (no null values, keys are omitted).

---

## 4. Renewal Pipeline API

### TC-4.1: POST Pipeline Data
```
POST /api/v2/mcp/pipelines/renewals
```

**Minimal request:**
```json
{
  "limitSize": 10,
  "offsetSize": 0
}
```

**Full request (all optional fields):**
```json
{
  "limitSize": 25,
  "offsetSize": 0,
  "searchTerm": "Smith",
  "quickFilters": {
    "Stage": ["Renewal Prep", "Quoting"]
  },
  "billingCompanyFilter": [],
  "primaryProducerFilter": [],
  "accountManagerFilter": [],
  "houseFilter": false,
  "expirationDateFromFilter": "2026-03-01",
  "expirationDateToFilter": "2026-12-31",
  "followUpDateFromFilter": null,
  "followUpDateToFilter": null,
  "lobFilter": ["Personal"],
  "sortBy": "VRNA__Expiration_Date__c",
  "sortDirection": "ASC",
  "branchFilter": [],
  "departmentFilter": [],
  "csrFilter": []
}
```

| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Minimal body | 200, `data` is array of Policy objects | | |
| 2 | Full filters | 200, filtered results | | |
| 3 | Empty body | 400 | | |
| 4 | Malformed JSON (`{bad`) | 400 | | |

### TC-4.2: POST Pipeline Count
```
POST /api/v2/mcp/pipelines/renewals/count
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Minimal body | 200, `data` is integer | | |

### TC-4.3: POST Pipeline Counters
```
POST /api/v2/mcp/pipelines/renewals/counters
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Minimal body | 200, `data` has counter fields (totalCount, renewedCount, etc.) | | |

---

## 5. Policy Pipeline API

### TC-5.1: POST Pipeline Data
```
POST /api/v2/mcp/pipelines/policies
```
```json
{"limitSize": 10, "offsetSize": 0}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Minimal body | 200 | | |
| 2 | Empty body | 400 | | |

### TC-5.2: POST Count + Counters
```
POST /api/v2/mcp/pipelines/policies/count
POST /api/v2/mcp/pipelines/policies/counters
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Count | 200, integer | | |
| 2 | Counters | 200, summary object | | |

---

## 6. Cancellation Pipeline API

### TC-6.1: POST Pipeline Data
```
POST /api/v2/mcp/pipelines/cancellations
```

**With date filter:**
```json
{
  "limitSize": 25,
  "offsetSize": 0,
  "cancellationDateFromFilter": "2026-01-01",
  "cancellationDateToFilter": "2026-12-31"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | With date filter | 200, filtered results | | |
| 2 | Empty body | 400 | | |

### TC-6.2: POST Count + Counters
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Count | 200, integer | | |
| 2 | Counters | 200, counter object | | |

---

## 7. Policy Action API

### TC-7.1: POST Create Follow-Up
```
POST /api/v2/mcp/policies/actions/follow-up
```
```json
{
  "policyIds": ["{POLICY_ID}"],
  "followUpDate": "2026-05-01",
  "priority": "Normal",
  "subject": "Call",
  "description": "Test follow-up from API testing"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200, "Follow-up tasks created successfully" | | Verify Task created in SF |
| 2 | Empty policyIds | 400, "policyIds is required" | | |
| 3 | No body | 400 | | |

### TC-7.2: POST Mark as Lost
```
POST /api/v2/mcp/policies/actions/mark-lost
```
```json
[
  {
    "policyId": "{POLICY_ID}",
    "lostReason": "Price",
    "detailedLostReason": "API test - found cheaper elsewhere",
    "pipelineType": "policy"
  }
]
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200 | | **CAUTION: This modifies the policy** |
| 2 | Empty array `[]` | 400 | | |

### TC-7.3: POST Update Follow-Up
```
POST /api/v2/mcp/policies/actions/update-follow-up
```
```json
[
  {
    "policyId": "{POLICY_ID}",
    "newFollowUpDate": "2026-05-15",
    "newFollowUpReason": "API test update",
    "newFollowUpNote": "Testing follow-up update"
  }
]
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200 | | |
| 2 | Empty array | 400 | | |

### TC-7.4: POST Send Portal Links
```
POST /api/v2/mcp/policies/actions/send-portal-links
```
```json
["{POLICY_ID}"]
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid policy IDs | 200, `data` has BulkActionResult | | **CAUTION: Sends emails** |
| 2 | Empty array | 400 | | |

---

## 8. Communication API

### TC-8.1: GET Recent Messages
```
GET /api/v2/mcp/communication/messages/{POLICY_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Policy with SMS history | 200, `data` is array of Event records | | |
| 2 | Policy with no SMS | 200, `data` is empty array | | |

### TC-8.2: GET Contacts
```
GET /api/v2/mcp/communication/contacts/{POLICY_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Policy with contacts | 200, `data` has Contact records with phone/email | | |
| 2 | Also works with Account ID | 200 | | |

### TC-8.3: GET SMS Templates
```
GET /api/v2/mcp/communication/templates
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | No params needed | 200, `data` is array of SMS_Template__c | | |

### TC-8.4: POST Send SMS
```
POST /api/v2/mcp/communication/sms
```
```json
{
  "toNumber": "{CUSTOMER_PHONE}",
  "messageBody": "API test message - please ignore",
  "recordId": "{POLICY_ID}"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200, "SMS sent successfully" | | **CAUTION: Sends real SMS via Twilio** |
| 2 | Missing toNumber | 400 | | |
| 3 | Missing messageBody | 400 | | |
| 4 | Missing recordId | 400 | | |
| 5 | No body | 400 | | |

---

## 9. Activity API

### TC-9.1: GET Activity Timeline
```
GET /api/v2/mcp/activities/timeline/{ACCOUNT_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Account with activities | 200, array of ActivityWrapper (tasks, emails, notes, calls) | | |
| 2 | Policy ID | 200, policy-scoped activities | | |

### TC-9.2: GET Prior Policy Activities
```
GET /api/v2/mcp/activities/timeline/{POLICY_ID}/prior
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Policy with prior term | 200, activities from prior policy | | |

### TC-9.3: GET Notes
```
GET /api/v2/mcp/activities/notes/{POLICY_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Policy with notes | 200, array of RI_Notes__c | | |
| 2 | No notes | 404, "No notes found" | | |

### TC-9.4: POST Create Task
```
POST /api/v2/mcp/activities/tasks
```
```json
{
  "whatId": "{POLICY_ID}",
  "subject": "API Test Task",
  "description": "Created during API testing - safe to delete",
  "activityDate": "2026-05-01",
  "priority": "Normal",
  "type": "Call",
  "status": "Not Started"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200, `data` has created Task with Id | | Verify Task in SF |
| 2 | Missing subject | 400, "subject is required" | | |
| 3 | Missing activityDate | 400, "activityDate is required" | | |
| 4 | No body | 400 | | |

### TC-9.5: POST Create Note
```
POST /api/v2/mcp/activities/notes
```
```json
{
  "parentId": "{POLICY_ID}",
  "title": "API Test Note",
  "content": "Created during API testing - safe to delete",
  "priority": "Normal",
  "isHighlight": false
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200, `data` has created RI_Notes__c | | |
| 2 | Missing parentId | 400 | | |
| 3 | Missing title | 400 | | |
| 4 | Missing content | 400 | | |

---

## 10. Document API

### TC-10.1: GET Document Items
```
GET /api/v2/mcp/documents/items/{POLICY_ID}?parentType=Policy
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Policy with documents | 200, array of Document_Item__c | | |
| 2 | No parentType param | 200 (defaults to Policy) | | |
| 3 | Missing parentId | 400 | | |

### TC-10.2: POST Create Document Request
```
POST /api/v2/mcp/documents/request
```
```json
{
  "parentId": "{POLICY_ID}",
  "parentType": "Policy",
  "documentTypes": {
    "DL": "Driver License",
    "VR": "Vehicle Registration"
  },
  "otherDocuments": "Proof of address"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 201, array of created Document_Item__c | | |
| 2 | Missing parentId | 400 | | |

### TC-10.3: POST Update Document Status
```
POST /api/v2/mcp/documents/update-status
```
```json
{
  "itemId": "{DOCUMENT_ITEM_ID}",
  "action": "mark_cancelled",
  "reason": "API test cancellation"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | mark_cancelled | 200 | | Need a Document_Item__c ID first |
| 2 | Missing itemId | 400 | | |
| 3 | Missing action | 400 | | |
| 4 | Invalid action | 400, "Unknown action" | | |

**Valid actions:** `mark_uploaded`, `mark_requested`, `mark_cancelled`, `mark_cancelled_with_reason`, `mark_esign_requested`, `mark_waiver_requested`

---

## 11. Carrier API

### TC-11.1: GET Carrier Library
```
GET /api/v2/mcp/carriers/library
GET /api/v2/mcp/carriers/library?states=TX
GET /api/v2/mcp/carriers/library?states=TX,FL&lobs=HOME&carrierName=Safeco
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | No filters | 200, full carrier list | | |
| 2 | State filter only | 200, filtered by state | | |
| 3 | Multiple filters | 200, narrowed results | | |

### TC-11.2: GET Carrier Appointments
```
GET /api/v2/mcp/carriers/appointments
GET /api/v2/mcp/carriers/appointments?state=TX
GET /api/v2/mcp/carriers/appointments?state=TX&carrier=Safeco
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | No filters | 200, all appointments | | |
| 2 | State filter | 200, filtered | | |

### TC-11.3: GET Appointment States
```
GET /api/v2/mcp/carriers/appointments/states
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | No params | 200, array of state codes | | |

---

## 12. Lead API

### TC-12.1: POST Lead Pipeline
```
POST /api/v2/mcp/leads/pipeline
```
```json
{
  "params": {
    "limitSize": 10,
    "offsetSize": 0
  },
  "category": "",
  "leadAdmin": false
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Minimal request | 200, array of lead policies | | |
| 2 | No body | 400 | | |

### TC-12.2: POST Lead Count
```
POST /api/v2/mcp/leads/pipeline/count
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Minimal request | 200, integer count | | |

### TC-12.3: POST Assign Lead
```
POST /api/v2/mcp/leads/assign
```
```json
{
  "policyId": "{POLICY_ID}",
  "assignedToUserId": "{USER_ID}",
  "assignWindowDate": "2026-05-01",
  "assignType": "assign"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200 | | |
| 2 | Missing policyId | 400 | | |
| 3 | Missing assignType | 400 | | |

### TC-12.4: POST Claim Lead
```
POST /api/v2/mcp/leads/claim
```
```json
{
  "leadId": "{LEAD_BANK_ID}"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid Lead_Bank__c ID | 200 | | |
| 2 | Missing leadId | 400 | | |

---

## 13. AI Receptionist API

### TC-13.1: POST Receptionist Lookup
```
POST /api/v2/mcp/receptionist/lookup
```

**Phone only (minimum):**
```json
{
  "phone": "{CUSTOMER_PHONE}"
}
```

**Phone + name:**
```json
{
  "phone": "{CUSTOMER_PHONE}",
  "firstName": "John",
  "lastName": "Smith",
  "callPurpose": "service"
}
```

**Policy number direct hit:**
```json
{
  "phone": "{CUSTOMER_PHONE}",
  "policyNumber": "{POLICY_NUMBER}",
  "callPurpose": "billing"
}
```

**Full progressive (all fields):**
```json
{
  "phone": "{CUSTOMER_PHONE}",
  "firstName": "John",
  "lastName": "Smith",
  "email": "{CUSTOMER_EMAIL}",
  "policyNumber": "{POLICY_NUMBER}",
  "lob": "auto",
  "dateOfBirth": "1985-07-15",
  "zipCode": "77001",
  "carrierName": "Safeco",
  "callPurpose": "service"
}
```

| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Phone only (known customer) | 200, `matchCount >= 1`, `matches` has account + policies + transferTargets | | |
| 2 | Phone only (unknown) | 200, `matchCount: 0`, `disambiguationHint` present | | |
| 3 | Phone + name | 200, narrowed results | | |
| 4 | Policy number direct hit | 200, exact policy match | | |
| 5 | Full progressive | 200, most precise match | | |
| 6 | Missing phone | 400, '"phone" is a required field' | | |
| 7 | No body | 400 | | |
| 8 | Wrong path (`/search`) | 400 | | |

**Verify response structure:**
- `data.matches[].account` has: id, name, phone, email, agency, branch, branchPhone
- `data.matches[].policies[]` has: policyNumber, status, carrier, accountManager, csr, producer
- `data.matches[].policies[].accountManager` has: name, phone, email, eightByEightAgentId
- `data.matches[].transferTargets` has: service, sales, accountManager, branchFallback

---

## 14. Policy Change API (Prixa)

### TC-14.1: POST Create Policy Change
```
POST /api/v2/mcp/policies/changes
```
```json
{
  "policyId": "{POLICY_ID}",
  "type": "Non-Renewal",
  "effectiveDate": "2026-07-01",
  "reason": "Underwriting Reasons",
  "detailedReason": "Failed Inspection",
  "notes": "API test - non-renewal creation"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid Non-Renewal | 201, `data` has id, type, status | | Verify record in SF |
| 2 | Valid Cancellation | 201 (use `"type": "Cancellation"`) | | |
| 3 | Missing policyId | 400 | | |
| 4 | Missing type | 400 | | |
| 5 | No body | 400 | | |

### TC-14.2: POST Update Status
```
POST /api/v2/mcp/policies/changes/update-status
```
```json
{
  "policyChangeId": "{POLICY_CHANGE_ID}",
  "status": "Finished",
  "notes": "API test - marking as finished"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid status update | 200 | | Use ID from TC-14.1 |
| 2 | Missing policyChangeId | 400 | | |
| 3 | Missing status | 400 | | |

**Valid statuses:** `Started`, `Finished`, `Completed by System`

### TC-14.3: POST Create Reinstatement
```
POST /api/v2/mcp/policies/changes/reinstatement
```
```json
{
  "policyId": "{POLICY_ID}",
  "type": "Reinstatement",
  "effectiveDate": "2026-07-01",
  "notes": "API test - reinstatement"
}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 201, type forced to "Reinstatement" | | |
| 2 | Missing policyId | 400 | | |

### TC-14.4: GET Check Duplicate Non-Renewal
```
GET /api/v2/mcp/policies/changes/check-duplicate/{POLICY_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Policy with no non-renewal | 200, `data.exists: false` | | |
| 2 | Policy with non-renewal (after TC-14.1) | 200, `data.exists: true` | | |
| 3 | Missing policy ID | 400 | | |

---

## 15. Quote API (Prixa)

### TC-15.1: POST Add Quotes
```
POST /api/v2/mcp/policies/quotes
```
```json
[
  {
    "policyId": "{POLICY_ID}",
    "carrierCode": "TRV001",
    "carrierName": "Travelers",
    "expectedPremium": 2650.00,
    "policyTerm": "12 Months",
    "status": "Draft",
    "coverageSummary": "API test quote - HO3 $350K dwelling",
    "transactionId": "TXN-TEST-001"
  },
  {
    "policyId": "{POLICY_ID}",
    "carrierCode": "SAF001",
    "carrierName": "Safeco Insurance",
    "expectedPremium": 2920.00,
    "status": "Draft"
  }
]
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Two valid quotes | 201, array of 2 Quote__c records | | Verify in SF |
| 2 | Missing carrierCode | 400 | | |
| 3 | Missing carrierName | 400 | | |
| 4 | Missing policyId | 400 | | |
| 5 | Empty array `[]` | 400 | | |
| 6 | No body | 400 | | |

### TC-15.2: GET Quotes for Policy
```
GET /api/v2/mcp/policies/quotes/{POLICY_ID}
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Policy with quotes | 200, array of Quote__c records | | |
| 2 | Policy with no quotes | 200, empty array | | |
| 3 | Missing policy ID | 400 | | |

---

## 16. OpenAPI Spec Endpoint

### TC-16.1: GET OpenAPI Spec
```
GET /api/v2/mcp/openapi
```
| # | Scenario | Expected | Status | Notes |
|---|----------|----------|--------|-------|
| 1 | Valid request | 200, Content-Type: text/yaml, body starts with `openapi: 3.0.3` | | |

---

## Test Execution Summary

| API | Total Tests | Passed | Failed | Skipped | Notes |
|-----|-------------|--------|--------|---------|-------|
| Account API | 11 | | | | |
| Policy API | 6 | | | | |
| Context API | 4 | | | | |
| Renewal Pipeline | 6 | | | | |
| Policy Pipeline | 4 | | | | |
| Cancellation Pipeline | 4 | | | | |
| Policy Actions | 9 | | | | |
| Communication | 9 | | | | |
| Activities | 12 | | | | |
| Documents | 7 | | | | |
| Carriers | 6 | | | | |
| Leads | 7 | | | | |
| AI Receptionist | 8 | | | | |
| Policy Changes (Prixa) | 9 | | | | |
| Quotes (Prixa) | 9 | | | | |
| OpenAPI Spec | 1 | | | | |
| **TOTAL** | **112** | | | | |

---

## Notes for Tester

1. **Replace all `{PLACEHOLDER}` values** with real IDs from the pandora sandbox before testing
2. **CAUTION endpoints** that modify data: mark-lost, send-portal-links, send-sms, create-follow-up, create-policy-change. Use test policies that can be safely modified.
3. **Response envelope**: Every response has `{message, statusCode, data}`. Verify this structure on every test.
4. **Test with Postman** or `curl`. The Swagger UI at `/apex/MCP_API_Docs` shows all schemas but can't execute calls (no Try It Out — auth is required).
5. **Order matters** for some tests: Create a policy change (TC-14.1) before checking duplicate (TC-14.4). Add quotes (TC-15.1) before getting them (TC-15.2).
6. **Clean up** test data after testing: delete Tasks, Notes, Document Items, Policy Changes, and Quotes created during testing.
