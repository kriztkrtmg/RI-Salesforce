# VRNA-10627 — Cross-Sell Recommendations (Fenris / Hobnob Athena)
## End-to-End Development, Assignment & Deployment Plan

**Jira**: [VRNA-10627](https://renegadeinsurance.atlassian.net/browse/VRNA-10627)
**Design**: [Figma — Cross Sell for Review](https://www.figma.com/design/mCh8lX4EPZsKVEt8loalVV/Salesforce-New?node-id=7333-98513)
**API**: `POST https://staging.api.joinhobnob.com/athena/api/v1/cross_sell/recommendations`
**Target Env**: Pandora (UAT)
**Status**: Backlog → Ready for Dev

---

## Design Summary

The feature surfaces AI-powered cross-sell recommendation cards on four Salesforce surfaces. Each card shows a coverage type (Auto, Flood, Umbrella, etc.), a priority badge (Critical / High / Medium), likelihood to convert %, estimated monthly premium, and estimated savings. Clicking **View Details** opens a modal where the agent can review Hobnob-suggested vehicles and drivers (with confidence scores and VINs), confirm them, then hit **Start Quoting** — which hands off into the existing quoting flow.

**Four surfaces, two interaction modes:**

| Surface | Recommendations Widget | Detail Modal | Start Quoting |
|---|---|---|---|
| Policy page (CAO) right sidebar | ✅ | ✅ | ✅ |
| Pipeline drawer | ✅ | ✅ | ✅ |
| Quick Submission | ✅ | ✅ | ✅ |
| Accounts page | ✅ | ✅ | ❌ (read-only) |

---

## Architecture Overview

```
LWC (ri_crossSellWidget, ri_crossSellDetailModal)
    ↓ @AuraEnabled
RI_CrossSellController
    ↓
RI_CrossSellService
    ↓
RI_CrossSellApiClient  ← RI_HttpCalloutUtility + Named Credential "Hobnob_Athena"
    ↓ POST /api/v1/cross_sell/recommendations
Hobnob Athena API (Fenris-powered)
```

New Salesforce module: `force-app/main/crossSellRecommendations/`

---

## Hobnob Athena API Contract

**Endpoint**: `POST /api/v1/cross_sell/recommendations`
**Auth**: Bearer token via Auth0 Named Credential `Hobnob_Athena`
**Content-Type**: `application/json`

> ⚠️ Verify exact request/response schema against swagger before implementing:
> https://staging.api.joinhobnob.com/athena/swagger/index.html#/CrossSell/post_api_v1_cross_sell_recommendations

**Inferred Request Body** (from design + story):
```json
{
  "account_id": "0015Y00000XXXXX",
  "existing_policies": ["HOME", "AUTO"],
  "demographics": {
    "state": "FL",
    "zip": "33101"
  }
}
```

**Inferred Response** (from Figma design):
```json
{
  "recommendations": [
    {
      "coverage_type": "AUTO",
      "priority": "HIGH",
      "likelihood_to_convert": 90,
      "estimated_monthly_premium": 2400,
      "estimated_annual_savings": 1440,
      "best_time_to_act": "AT_RENEWAL",
      "days_until_best_time": 45,
      "reasoning": "Customer has Home but no Auto. High retention risk at renewal.",
      "vehicles": [
        { "year": "2021", "make": "Toyota", "model": "Camry", "vin": "1HGCM82633A123456", "confidence_score": 0.95 }
      ],
      "drivers": [
        { "first_name": "Andrew", "last_name": "Gilbert", "dob": "1985-04-12", "license_number": "D1234567", "confidence_score": 0.92 }
      ]
    }
  ]
}
```

---

## Module Structure

```
force-app/main/crossSellRecommendations/
├── classes/
│   ├── RI_CrossSellController.cls               # @AuraEnabled surface
│   ├── RI_CrossSellController.cls-meta.xml
│   ├── RI_CrossSellController_TEST.cls
│   ├── RI_CrossSellController_TEST.cls-meta.xml
│   ├── RI_CrossSellService.cls                  # Business logic + caching
│   ├── RI_CrossSellService.cls-meta.xml
│   ├── RI_CrossSellService_TEST.cls
│   ├── RI_CrossSellService_TEST.cls-meta.xml
│   ├── RI_CrossSellApiClient.cls                # Hobnob HTTP callout
│   ├── RI_CrossSellApiClient.cls-meta.xml
│   ├── RI_CrossSellApiClient_TEST.cls
│   ├── RI_CrossSellApiClient_TEST.cls-meta.xml
│   └── RI_CrossSellDTO.cls                      # Request/response wrapper
│   └── RI_CrossSellDTO.cls-meta.xml
├── lwc/
│   ├── ri_crossSellWidget/                      # Recommendations sidebar widget
│   │   ├── ri_crossSellWidget.html
│   │   ├── ri_crossSellWidget.js
│   │   ├── ri_crossSellWidget.css
│   │   └── ri_crossSellWidget.js-meta.xml
│   └── ri_crossSellDetailModal/                 # Detail modal (vehicles + drivers)
│       ├── ri_crossSellDetailModal.html
│       ├── ri_crossSellDetailModal.js
│       ├── ri_crossSellDetailModal.css
│       └── ri_crossSellDetailModal.js-meta.xml
└── namedCredentials/
    └── Hobnob_Athena.namedCredential-meta.xml
```

---

## Development Tasks (Breakdown)

### TASK 1 — Named Credential + Remote Site Setting
**File**: `force-app/main/crossSellRecommendations/namedCredentials/Hobnob_Athena.namedCredential-meta.xml`
**Assignee**: DevOps / Backend Dev
**Estimate**: 0.5 day

- Create Named Credential `Hobnob_Athena` pointing to `https://staging.api.joinhobnob.com`
- Auth: Bearer token (confirm token type from API swagger — JWT or API key)
- Create Remote Site Setting for the Hobnob domain
- Dev + Pandora both need this configured (env-specific credentials via Named Credential)

```xml
<?xml version="1.0" encoding="UTF-8"?>
<NamedCredential xmlns="http://soap.sforce.com/2006/04/metadata">
    <label>Hobnob Athena</label>
    <name>Hobnob_Athena</name>
    <endpoint>https://staging.api.joinhobnob.com</endpoint>
    <protocol>NoAuthentication</protocol>
    <generateAuthorizationHeader>false</generateAuthorizationHeader>
</NamedCredential>
```

---

### TASK 2 — RI_CrossSellDTO.cls
**Assignee**: Backend Dev
**Estimate**: 0.5 day

Inner classes for request/response deserialization:
- `RecommendationRequest` — `accountId`, `existingPolicies`, `demographics`
- `RecommendationResponse` — list of `Recommendation`
- `Recommendation` — `coverageType`, `priority`, `likelihoodToConvert`, `estMonthlyPremium`, `estAnnualSavings`, `bestTimeToAct`, `daysUntilBestTime`, `reasoning`, `vehicles`, `drivers`
- `RecommendedVehicle` — `year`, `make`, `model`, `vin`, `confidenceScore`
- `RecommendedDriver` — `firstName`, `lastName`, `dob`, `licenseNumber`, `confidenceScore`
- All properties `@AuraEnabled` so LWC can bind directly

---

### TASK 3 — RI_CrossSellApiClient.cls
**Assignee**: Backend Dev
**Estimate**: 1 day

HTTP callout to Hobnob Athena using `RI_HttpCalloutUtility`:
```apex
public with sharing class RI_CrossSellApiClient {
    private static final String NAMED_CREDENTIAL = 'callout:Hobnob_Athena';
    private static final String RECOMMENDATIONS_PATH = '/athena/api/v1/cross_sell/recommendations';

    public RI_CrossSellDTO.RecommendationResponse getRecommendations(
        RI_CrossSellDTO.RecommendationRequest request
    ) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
            .setUrlOrNamedCredential(NAMED_CREDENTIAL)
            .setPath(RECOMMENDATIONS_PATH)
            .setPayload(request)
            .setHeaderMap(new Map<String, Object>{ 'Content-Type' => 'application/json' })
            .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.JSON_TYPE);

        HttpResponse response = RI_HttpCalloutUtility.post(params);
        return (RI_CrossSellDTO.RecommendationResponse)
            JSON.deserialize(response.getBody(), RI_CrossSellDTO.RecommendationResponse.class);
    }
}
```
- Handle HTTP 4xx/5xx with `AuraHandledException`
- Mock with `RI_HttpCalloutGenericMockImpl` in tests

---

### TASK 4 — RI_CrossSellService.cls
**Assignee**: Backend Dev
**Estimate**: 1 day

Business logic layer:
- `getRecommendations(Id accountId)` — primary method called by controller
- Fetch existing policy types from `VRNA__Policy__c` for the account using `RI_PolicySelector`
- Fetch demographics (state, zip) from Account record
- Build `RecommendationRequest` and call `RI_CrossSellApiClient`
- **Caching**: Store response in a custom object `Cross_Sell_Cache__c` with a TTL of 24 hrs to avoid hammering the API on every page load (or use Platform Cache if available)
- Sort recommendations by priority: `CRITICAL → HIGH → MEDIUM → LOW`

---

### TASK 5 — RI_CrossSellController.cls
**Assignee**: Backend Dev
**Estimate**: 0.5 day

```apex
public with sharing class RI_CrossSellController {

    @AuraEnabled(cacheable=false)
    public static List<RI_CrossSellDTO.Recommendation> getRecommendations(Id accountId) {
        try {
            return RI_CrossSellService.getRecommendations(accountId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled(cacheable=false)
    public static void confirmVehicle(Id accountId, String vin) {
        // Log agent action / create OpportunityLineItem or custom record
    }

    @AuraEnabled(cacheable=false)
    public static void startQuoting(Id accountId, String coverageType, String recommendationJson) {
        // Hand off to existing quoting flow — fire Platform Event or navigate
    }
}
```

---

### TASK 6 — Test Classes (≥85% coverage target)
**Assignee**: Backend Dev (same as tasks 2–5)
**Estimate**: 1.5 days

`RI_CrossSellController_TEST`:
- `testGetRecommendations_Success` — mock API, assert list returned, priorities sorted
- `testGetRecommendations_ApiFailure` — mock 500, assert AuraHandledException thrown
- `testGetRecommendations_NullAccountId` — assert handled gracefully
- `testStartQuoting_Success`

`RI_CrossSellService_TEST`:
- Test policy type aggregation from SOQL
- Test priority sorting logic
- Test caching hit/miss

`RI_CrossSellApiClient_TEST`:
- Test with `RI_HttpCalloutGenericMockImpl` for 200 success
- Test 401 unauthorized response handling
- Test malformed JSON response

---

### TASK 7 — ri_crossSellWidget LWC
**Assignee**: Frontend Dev
**Estimate**: 2 days

The reusable sidebar widget. Rendered in all four surfaces.

**Properties**:
- `@api accountId` — passed from parent page/component
- `@api showStartQuoting = true` — set to `false` on Accounts page
- `@track recommendations = []`
- `@track isLoading = false`
- `@track selectedRecommendation = null`
- `@track showDetailModal = false`

**Template structure**:
```html
<template>
  <div class="cross-sell-widget">
    <div class="widget-header">
      <lightning-icon icon-name="custom:custom18" size="small"></lightning-icon>
      <span>Policy Recommendations</span>
    </div>
    <template if:true={isLoading}>
      <lightning-spinner size="small"></lightning-spinner>
    </template>
    <template for:each={recommendations} for:item="rec">
      <!-- Recommendation Card -->
      <div key={rec.coverageType} class="rec-card">
        <div class="card-header">
          <lightning-icon icon-name={rec.policyIcon} size="small"></lightning-icon>
          <div class="card-title">
            <span class="coverage-type">{rec.coverageType}</span>
            <span class="timing">{rec.bestTimeToActLabel}</span>
          </div>
          <lightning-badge label={rec.priority} class={rec.priorityClass}></lightning-badge>
        </div>
        <div class="likelihood-row">
          <span>Likelihood to convert</span>
          <span class="likelihood-pct">{rec.likelihoodToConvert}%</span>
        </div>
        <div class="likelihood-bar">
          <div class="bar-fill" style={rec.likelihoodBarStyle}></div>
        </div>
        <div class="premium-row">
          <span class="est-premium">est. {rec.estMonthlyPremiumFormatted}/mo</span>
          <span class="est-savings">Saves {rec.estSavingsFormatted}/mo</span>
        </div>
        <button class="view-details-btn" onclick={handleViewDetails} data-rec={rec.coverageType}>
          View Details
        </button>
      </div>
    </template>
  </div>
  <template if:true={showDetailModal}>
    <c-ri_cross-sell-detail-modal
      recommendation={selectedRecommendation}
      show-start-quoting={showStartQuoting}
      onclose={handleModalClose}
      onstartquoting={handleStartQuoting}
    ></c-ri_cross-sell-detail-modal>
  </template>
</template>
```

**Key JS methods**:
- `connectedCallback()` — call `getRecommendations({ accountId: this.accountId })`
- `handleViewDetails(e)` — set `selectedRecommendation`, `showDetailModal = true`
- `handleStartQuoting(e)` — call `startQuoting` Apex then `NavigationMixin` into quoting flow
- `handleModalClose()` — reset modal state

**Styling**:
- Priority badge: `Critical` → `slds-badge slds-theme--error`, `High` → `slds-badge slds-theme--warning`
- Likelihood bar: teal fill matching SLDS brand color `#0070d2`
- Savings text: green `#2e844a`

---

### TASK 8 — ri_crossSellDetailModal LWC
**Assignee**: Frontend Dev
**Estimate**: 2 days

Full-screen modal (use existing `lwcUtils` base modal component if available).

**Sections**:
1. **Header** — coverage type + priority badge + "X" close
2. **Key Metrics row** — Likelihood %, Est. Annual Premium, Est. Annual Savings (3 equal columns)
3. **Why this recommendation** — `{reasoning}` text + "Best time to act" tag
4. **Vehicles section** — for each vehicle: Year/Make/Model, VIN, confidence bar, "Vehicle Added ✓" (confirmed state) or "Add Vehicle" button
5. **Drivers section** — for each driver: Name + DOB, License #, confidence bar, "Driver Added ✓" or "Add Driver" button
6. **Footer** — `Start Quoting` (primary, hidden when `showStartQuoting=false`) + `Cancel`

**Events emitted**:
- `close` — parent hides modal
- `startquoting` — detail: `{ coverageType, confirmedVehicles, confirmedDrivers }`

---

### TASK 9 — Surface Integration (4 surfaces)
**Assignee**: Frontend Dev (can be split)
**Estimate**: 1.5 days total

#### 9a. Policy Page (CAO) — `policyLayout` module
- File: `ri_PolicyLayoutNextActions` or a new right-sidebar slot
- Place `<c-ri_cross-sell-widget>` between "Customer Invited" and "Billing and Auto-Pay" sections
- Pass `account-id={accountId}` and `show-start-quoting={true}`

#### 9b. Pipeline Drawer — `policyPipeline` module
- File: `ri_supersededPolicyDrawer` or `ri_PolicyPipelineCustomTable`
- Inject widget into drawer right panel when drawer opens
- Pass account Id from the selected pipeline row

#### 9c. Quick Submission — `submission` / `quick-submission` module
- Place widget in right sidebar of the submission form
- Pass the account being quoted against

#### 9d. Accounts Page — Account record page
- Add new Lightning App Builder component target: `lightning__RecordPage` for Account
- `show-start-quoting={false}` — read-only mode
- Place in right sidebar region

**LWC metadata target** (widget):
```xml
<targets>
  <target>lightning__RecordPage</target>
  <target>lightning__AppPage</target>
</targets>
<targetConfigs>
  <targetConfig targets="lightning__RecordPage">
    <property name="accountId" type="String" datasource="schema" label="Account Id"/>
    <property name="showStartQuoting" type="Boolean" default="true" label="Allow Start Quoting"/>
  </targetConfig>
</targetConfigs>
```

---

### TASK 10 — Test Classes for LWC (Jest)
**Assignee**: Frontend Dev
**Estimate**: 1 day

`ri_crossSellWidget/__tests__/ri_crossSellWidget.test.js`:
- Renders loading spinner while fetching
- Renders recommendation cards from mock data (Auto, Flood, Umbrella)
- Priority badge classes applied correctly (Critical = error, High = warning)
- "View Details" click opens detail modal with correct recommendation
- `showStartQuoting=false` propagates to modal

`ri_crossSellDetailModal/__tests__/ri_crossSellDetailModal.test.js`:
- Renders 3 metric cards: likelihood, premium, savings
- Vehicles section renders with confidence bars
- "Add Vehicle" button changes to "Vehicle Added ✓" on click
- "Start Quoting" hidden when `showStartQuoting=false`
- `close` event fires when Cancel clicked
- `startquoting` event fires with confirmed vehicles/drivers payload

---

## Assignment Matrix

| Task | Description | Assignee | Estimate | Priority |
|------|-------------|----------|----------|----------|
| 1 | Named Credential + Remote Site | DevOps/Backend | 0.5d | 🔴 P0 — blocks everything |
| 2 | RI_CrossSellDTO.cls | Backend Dev | 0.5d | 🔴 P0 |
| 3 | RI_CrossSellApiClient.cls | Backend Dev | 1d | 🔴 P0 |
| 4 | RI_CrossSellService.cls | Backend Dev | 1d | 🔴 P0 |
| 5 | RI_CrossSellController.cls | Backend Dev | 0.5d | 🔴 P0 |
| 6 | Apex Test Classes | Backend Dev | 1.5d | 🟡 P1 |
| 7 | ri_crossSellWidget LWC | Frontend Dev | 2d | 🔴 P0 |
| 8 | ri_crossSellDetailModal LWC | Frontend Dev | 2d | 🔴 P0 |
| 9a | Policy Page integration | Frontend Dev | 0.5d | 🔴 P0 |
| 9b | Pipeline Drawer integration | Frontend Dev | 0.5d | 🟡 P1 |
| 9c | Quick Submission integration | Frontend Dev | 0.5d | 🟡 P1 |
| 9d | Accounts Page integration | Frontend Dev | 0.5d | 🟡 P1 |
| 10 | LWC Jest Tests | Frontend Dev | 1d | 🟡 P1 |

**Total Estimate: ~13 days (≈ 2.5 sprints for 1 dev, ~1 sprint for 2 devs working in parallel)**

---

## Dependency Order (Critical Path)

```
Task 1 (Named Credential)
    └── Task 2 (DTO)
            └── Task 3 (ApiClient)
                    └── Task 4 (Service)
                            └── Task 5 (Controller)
                                    └── Task 6 (Apex Tests)
                                    └── Task 7 (Widget LWC) ─────┐
                                            └── Task 8 (Modal)   │
                                                    └── Task 9a─9d (Surface Integration)
                                                            └── Task 10 (Jest Tests)
```

Tasks 2–5 (backend) and Tasks 7–8 (frontend) can run **in parallel** once Task 1 is done. Frontend can develop against mocked Apex data while backend builds the real callout.

---

## Git Workflow

```bash
# Branch naming
git checkout -b feat/VRNA-10627-cross-sell-recommendations

# Commit convention
feat(crossSell): add RI_CrossSellApiClient with Hobnob Athena callout
feat(crossSell): add ri_crossSellWidget LWC recommendation cards
feat(crossSell): integrate cross-sell widget into policyLayout sidebar
test(crossSell): add 85%+ coverage for RI_CrossSellController

# PR target
develop  ← feat/VRNA-10627-cross-sell-recommendations
```

---

## Deployment to Pandora (UAT)

### Pre-conditions
- [ ] Named Credential `Hobnob_Athena` configured in Pandora org with UAT API key
- [ ] Remote Site Setting for `staging.api.joinhobnob.com` approved in Pandora
- [ ] PR merged to `develop`, all checks green (code scan, unit tests)
- [ ] QA sign-off on dev sandbox

### Step 1 — Promote to `release/qa-pandora` branch
```bash
git checkout -b release/qa-pandora
git merge feat/VRNA-10627-cross-sell-recommendations
git push origin release/qa-pandora
```
This triggers the Bitbucket pipeline auto-deploy to the QA org (if Pandora is the `release/qa-*` target).

### Step 2 — Manual UAT Deploy (if Pandora is the `deploy-uat` custom pipeline)
1. Navigate to Bitbucket Pipelines → **Run Pipeline**
2. Select branch: `release/qa-pandora` (or `develop`)
3. Select pipeline: `deploy-uat`
4. Confirm and run — the pipeline will:
   - Run `diffGenerator.sh` to identify changed components
   - Run code scanner (PMD + ESLint)
   - Run `RunSpecifiedTests` with auto-generated test list
   - Deploy changed metadata only via manifest

### Step 3 — Post-Deploy Validation in Pandora
- [ ] Open a policy record — verify "Policy Recommendations" widget appears in right sidebar
- [ ] Confirm recommendation cards render with correct priority badges (Critical/High)
- [ ] Click "View Details" — verify modal opens with vehicle + driver sections
- [ ] Click "Add Vehicle" — confirm state toggles to "Vehicle Added ✓"
- [ ] Click "Start Quoting" — confirm navigation to existing quoting flow
- [ ] Open Account page — verify widget shows but "Start Quoting" is hidden
- [ ] Open Pipeline drawer — verify widget appears
- [ ] Check Apex debug logs for governor limit usage (< 10 SOQL, < 5 DML per transaction)

### Step 4 — Production Deploy (post UAT sign-off)
```bash
# Via Bitbucket custom pipeline
Pipeline: deploy-prod
# Uses Validate + Quick Deploy pattern
# RunSpecifiedTests against auto-mapped test classes
```

---

## Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Hobnob API schema differs from inferred spec | High | High | Review swagger before Task 3; build DTO from actual schema |
| API latency > 2s causing poor UX | Medium | Medium | Cache responses in `Cross_Sell_Cache__c` (24hr TTL); show skeleton loader |
| Fenris returns 0 recommendations | Medium | Low | Show empty state: "No cross-sell opportunities identified at this time" |
| Named Credential auth method mismatch (API key vs OAuth) | Medium | High | Confirm auth type from Hobnob team before Task 1 |
| Governor limits on high-policy-count accounts | Low | High | Aggregate policy types in SOQL `GROUP BY` — don't iterate rows |
| Pipeline drawer DOM structure conflicts with widget injection | Low | Medium | Add `e2e` test for drawer integration before merging 9b |

---

## Definition of Done

- [ ] All Apex classes deployed with ≥ 85% test coverage
- [ ] All LWC Jest tests passing (≥ 80% branch coverage)
- [ ] Code scanner shows 0 critical violations (PMD + ESLint)
- [ ] Widget renders correctly on all 4 surfaces in Pandora
- [ ] Detail modal: vehicles + drivers + Start Quoting flow working end-to-end
- [ ] Accounts page: Start Quoting hidden
- [ ] Performance: widget loads < 2s (Hobnob API p95)
- [ ] No PII logged in Apex debug logs
- [ ] QA sign-off documented in VRNA-10627 Jira comments
- [ ] PR reviewed and approved (2 reviewers)
- [ ] Deployed to Pandora via `deploy-uat` pipeline with green status

---

*Generated: 2026-03-06 | Plan owner: Renegade Engineering*
