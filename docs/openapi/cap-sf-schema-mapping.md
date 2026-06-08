# CAP API Schema ↔ Salesforce Mapping

How every JSON field in the `POST /api/v2/cap` payload lands in Salesforce. Drawn from
`RI_CapIngestService.applyAccountFields`, `RI_CapPolicyQueueable.upsertPolicy`/`upsertChildren`,
and the object-meta XMLs.

**Conventions**

- Per memory `feedback_cap_api_no_legacy_ids`: the server owns identity. Caller-supplied
  `accountId` / `contactId` / `policyId` / nested `*Id` fields in the request body are
  **silently discarded**. The server uses plain `Database.insert` (no upsert-by-external-id);
  Salesforce assigns the Id, which is what GET responses surface.
- `VRNA__` prefix = managed-package field. No prefix = either a standard SObject field or
  a Renegade custom field added on top of the managed package.
- "Lookup target" = the SObject that field references. The DTO uses a *key* (Username, code,
  Legacy id) which the server resolves to a Salesforce Id before write.
- "Derived" = field is computed from other inputs, not directly mapped.

---

## Top-level envelope

```json
{
  "submission":  { ... },
  "account":     { ... },
  "business":    { ... },     // required when account.type = "commercial"
  "contacts":    [ ... ],     // ≥1; exactly one isPrimary=true
  "policies":    [ ... ]      // ≥1
}
```

| JSON | SObject / target | Type | Notes |
|---|---|---|---|
| `submission` | `Submission__c` (envelope record) | object | One per ingest. Stores raw payload, ingest status, per-policy outcomes. |
| `account` | `Account` | object | Resolved via natural-key dedupe (email + phone + name) → update or insert. |
| `business` | `Account` (additional fields) | object | Required if `account.type = "commercial"`. |
| `contacts` | `Contact` (N records) | array | At least one; exactly one with `isPrimary = true`. |
| `policies` | `VRNA__Policy__c` (N records) | array | Each policy enqueued as a separate Queueable for async processing. |

---

## `submission` → `Submission__c`

| JSON field | `Submission__c` field | Type | Notes |
|---|---|---|---|
| `submissionId` | `Submission_Id__c` (External Id, Unique) | string | **Caller-supplied, preserved.** Replay key — re-POSTing the same id returns the cached result. Server generates a UUID-like value when omitted. |
| `xSubmissionId` | `External_Submission_Id__c` | string(80) | Caller-supplied correlation id. Internal-only — NOT a Salesforce primary key. Persisted on the envelope AND denormalized onto every child `RI_Submission_Policy_Status__c` row. Echoed in outbound status callbacks. |
| `source` | `Source__c` | string | Free-form (`agency_height`, `salesforce`, `api`, …). |
| `agentCode` | `Agent_Code__c` | string | Free-form agent identifier from the calling system. |
| `channel` | `Channel__c` | string | Free-form (`web`, `mobile`, `default`). |
| `submittedAt` | `Submitted_At__c` | date-time | If omitted, server uses ingest time. |
| `remarks` | `Remarks__c` | long text | Free-form notes. |

**Server-managed fields on `Submission__c`:**

| `Submission__c` field | Source |
|---|---|
| `Ingest_Status__c` | Picklist: `processing`, `completed`, `partial`, `failed`. Server-managed. |
| `Raw_Payload_JSON__c` | Full original POST body, serialized. Used for cached replay. |
| `Policy_Outcomes_JSON__c` | Per-policy success/failure log appended as policies finish. |
| `Account__c` | Lookup → resolved Account Id. |
| `API_Version__c` | `v2.0.0` (constant from `RI_CapIngestService.API_VERSION`). |

---

## `account` → `Account`

```json
"account": {
  "type": "individual" | "commercial",
  "firstName": "...", "middleName": "...", "lastName": "...",
  "email": "...", "phone": "...",
  "dateOfBirth": "YYYY-MM-DD",
  "agency": "...", "branch": "...",
  "referralSource": "...",
  "mailingAddress": {...},
  "physicalAddress": {...},
  "billingAddress": {... | { "sameAsMailing": true }}
}
```

| JSON field | `Account` field | Type | Notes |
|---|---|---|---|
| `type` | `RecordTypeId` (derived) | enum | `individual` → `Individual_Account_Customer` RT; `commercial` → `Business_Account_Customer` RT. Server resolves via `UTILS_RecordTypeCache`. |
| `firstName` | `VRNA__First_Name__c` | string | **Required for `type=individual`; optional for `type=commercial`** (where `business.legalName` is the canonical Account name). |
| `middleName` | `VRNA__Middle_Name__c` | string | Optional. |
| `lastName` | `VRNA__Last_Name__c` | string | **Required for `type=individual`; optional for `type=commercial`.** |
| `email` | `VRNA__Email__c` | string | Used in natural-key dedupe. |
| `phone` | `Phone` (standard) | string | Used in natural-key dedupe. |
| `dateOfBirth` | `VRNA__Birthdate__c` | date | Individual accounts only. |
| `agency` | `Agency__c` | string | Free-form. |
| `branch` | `Branch__c` | string | Free-form. |
| `referralSource` | `VRNA__Referral_Source__c` | string | |
| `physicalAddress.*` | `ShippingStreet`, `ShippingCity`, `ShippingStateCode`, `ShippingPostalCode`, `ShippingCountryCode` | object | **Required.** Canonical insured-location source. Persisted to the Salesforce `Shipping*` block (Salesforce uses Shipping as the physical/mailing address per the standard quirk). |
| `mailingAddress.*` | `ShippingStreet`, `ShippingCity`, `ShippingStateCode`, `ShippingPostalCode`, `ShippingCountryCode` | object | **Optional — back-compat fallback.** Only used when `physicalAddress` is absent. Writes to the same `Shipping*` block. New integrations should send `physicalAddress`. |
| `billingAddress.*` | `BillingStreet`, `BillingCity`, `BillingStateCode`, `BillingPostalCode`, `BillingCountryCode` | object | If `billingAddress.sameAsMailing = true` (or `billingAddress` omitted), server copies the resolved physical/mailing values. |

**Identity & ownership (server-managed):**

| `Account` field | How set |
|---|---|
| `Id` | Salesforce-assigned on insert. Exposed as `accountId` in the response. |
| `Name` | Derived: `business.legalName` if commercial+present, else `firstName middleName lastName`. |
| `RecordTypeId` | Derived from `account.type`. |
| `OwnerId` | Defaults to the integration user (the CAP run-as). Can be reassigned by org Flow. |
| `Creation_Source__c` | **Intentionally not written** by CAP (restricted picklist with RecordType-specific filtering; describe doesn't expose RT filters, so the assignment was removed). Org-side automation can set this if needed. |

**Read-only enrichment** returned in GET responses (not part of POST input):

`customerTier`, `customerStatus`, `vipAccount`, `houseAccount`, `totalPolicies`,
`totalInForcePLPolicies`, `totalInForceCLPolicies`, `totalCancelledNonRenewedPolicies`,
`nextRenewalDate`, `popUpAlert`, `notes`, `cellPhone`, `gender`, `prefix`,
`languagePreference`, `dotNumber`, `mcNumber`, `businessNaics`, `automatedInsuredCommunication`,
`agencyMeta` (joined from agency record).

---

## `business` → `Account` (commercial extras)

```json
"business": {
  "legalName": "Acme Corp LLC",
  "dba": "Acme",
  "entityType": "llc",
  "fein": "12-3456789",
  "yearsInBusiness": 8,
  "annualRevenue": 2500000.0,
  "fullTimeEmployees": 18,
  "partTimeEmployees": 4,
  "industryCode": "541512",
  "industryDescription": "Computer Systems Design",
  "website": "https://acmecorp.example",
  "primaryAddress": {...}
}
```

| JSON field | `Account` field | Type | Notes |
|---|---|---|---|
| `legalName` | `Name` (derived) | string | Used as the Account `Name` when commercial. Stored verbatim. |
| `dba` | `VRNA__D_B_A__c` | string | |
| `entityType` | `VRNA__Organization_Type__c` | picklist | Enum: `llc`, `corporation`, `sole_proprietor`, `partnership`, `non_profit`. Persisted as-is. |
| `fein` | `VRNA__Federal_TaxID__c` | string | |
| `yearsInBusiness` | `VRNA__Date_Business_Started__c` (derived) | int | Back-computed at write (`today - years`); re-derived at read. Year-precision only. |
| `annualRevenue` | `AnnualRevenue` (standard) | number | Written when supplied. |
| `fullTimeEmployees` / `partTimeEmployees` | `VRNA__Number_of_Employees__c` (summed) | int | FT + PT summed on write into the single managed-package field. GET projects the sum to `fullTimeEmployees`; `partTimeEmployees` returns `null` (lossy split — dedicated columns are a follow-up). |
| `industryCode` | `Business_NAICS_Code__c` lookup (code-only match) + `Business_NAICS_Text__c` (formatted text) | string | Code-only SOQL against the NAICS code table; on match, sets the lookup and mirrors the helper's `code - description - title` text format. On miss, the lookup stays null and the caller's `industryCode` (+ optional `industryDescription`) is preserved in `Business_NAICS_Text__c` for downstream resolution. |
| `industryDescription` | `Industry` (standard picklist) | string | Written when the supplied value is an active picklist member; otherwise skipped. |
| `website` | `Website` (standard) | url | Written when supplied. |
| `dotNumber` | `DOT_Number__c` | string | Written when supplied. |
| `mcNumber` | `MC_Number__c` | string | Written when supplied. |
| `primaryAddress.*` | (used as risk address fallback for commercial policies; not stored as a separate account address) | object | |

> **Note** — the `business` block is **required** when `account.type = "commercial"`. Specifically `legalName`, `entityType`, and `primaryAddress` are validated; missing any → 400.

---

## `contacts[*]` → `Contact`

```json
{
  "firstName": "...", "middleName": "...", "lastName": "...",
  "email": "...", "phone": "...", "mobilePhone": "...",
  "dateOfBirth": "YYYY-MM-DD",
  "isPrimary": true,
  "role": "primary_insured" | "spouse" | "dependent" | "business_owner"
        | "officer" | "authorized_representative" | "employee" | "other",
  "occupation": "...",
  "consent": { "allowTexting": bool, "allowEmail": bool, "allowVoice": bool }
}
```

| JSON field | `Contact` field | Type | Notes |
|---|---|---|---|
| (parent) | `AccountId` | lookup → Account | Server-set from the upserted Account. |
| `firstName` | `FirstName` (standard) | string | |
| `lastName` | `LastName` (standard) | string | Required. |
| `email` | `Email` (standard) | string | Required. |
| `phone` | `Phone` (standard) | string | |
| `mobilePhone` | `MobilePhone` (standard) | string | |
| `dateOfBirth` | `Birthdate` (standard) | date | Conditionally required if contact appears as a driver or life-insured. |
| `isPrimary` | `Is_Primary__c` | checkbox | Exactly one per envelope must be `true`. |
| `role` | `Contact_Role__c` | picklist | |
| `occupation` | `Occupation__c` | string | |
| `consent.allowTexting` | `AllowTexting__c` | checkbox | |
| `consent.allowEmail` | `Allow_Email__c` | checkbox | |
| `consent.allowVoice` | `Allow_Voice__c` | checkbox | |

**Identity:** Server-assigned `Id` via plain `insert`; surfaced as `contactId` in response.

---

## `policies[*]` → `VRNA__Policy__c`

### Identity & relationships

| JSON field | `VRNA__Policy__c` field | Type | Notes |
|---|---|---|---|
| (parent) | `VRNA__Account__c` | lookup → Account | Server-set from the upserted Account. |
| `xPolicyId` | (stored on the link) | string(80) | Caller-supplied correlation id. NOT written to the Policy itself; stored on the per-policy link row `RI_Submission_Policy_Status__c.External_Policy_Id__c`. Echoed in outbound status callbacks. |
| `lineOfBusiness` | `VRNA__Policy_Type__c` (mapped) + drives `RecordTypeId` | enum | Wire codes map to picklist labels: `personal_auto` → `Personal Auto`, `homeowners` → `Homeowners`, `life` → `Life`, `commercial_auto` → `Business Automobile`, `bop` → `BOP Liability`, `general_liability` → `General Liability`, `commercial_property` → `Commercial Property`, `workers_compensation` → `Worker's Compensation`, `umbrella` → `Commercial Umbrella`, `trucking` → `Truckers`. |

> **Policy ↔ Submission linkage** (2026-06-03 update): Direct `VRNA__Policy__c.Submission_Id__c` remains absent — the managed-package object is not modified. The relationship is materialised as `RI_Submission_Policy_Status__c`, a per-policy join row with a Master-Detail to `Submission__c` and a Lookup to `VRNA__Policy__c`. It also carries the AH-facing business status (`Status__c`) and the caller-supplied externals (`External_Submission_Id__c` / `External_Policy_Id__c`).
| `department` | `VRNA__Department__c` | picklist | `personal` → `Personal`, `commercial` → `Commercial`, `benefits` → `Benefits`. Cross-validated with `lineOfBusiness` per the matrix; 400 `INCONSISTENT_FIELDS` if mismatched. |

**RecordType resolution** (server-pinned via `LOB_TO_POLICY_RECORD_TYPE`):

| LOB family | Stage (new submission) | Policy RecordType DeveloperName |
|---|---|---|
| `personal_auto`, `homeowners` | Prospective | `Prospective_PL_LOB` |
| `commercial_auto`, `bop`, `general_liability`, `commercial_property`, `workers_compensation`, `umbrella`, `trucking` | Prospective | `Prospective_P_C_LOB` |
| `life` | Prospective | `Prospective_Basic_Benefits` |

### Core policy fields

| JSON field | `VRNA__Policy__c` field | Type | Notes |
|---|---|---|---|
| `policyNumber` | `VRNA__Policy_Number__c` | string | Carrier-provided number. |
| `effectiveDate` | `VRNA__Effective_Date__c` | date | Required. |
| `expirationDate` | `VRNA__Expiration_Date__c` | date | Required (null allowed for whole-life). |
| `boundDate` | `VRNA__Date_First_Written__c` | date | When the policy was first bound by the carrier. |
| `status` | `VRNA__Status__c` | picklist | Default `Submission to Underwriters`. Restricted picklist — guarded by `isActivePicklistValue`. |
| `cancellationDate` | `VRNA__Cancellation_Date__c` | date | |
| `cancellationReason` | `VRNA__Cancellation_Reason__c` | string | |
| `policyIssuingState` | `VRNA__Policy_Issuing_State_picklist__c` | picklist | |
| `agency` | `VRNA__Agency__c` | string | Restricted picklist — guarded. |
| `branch` | `VRNA__Branch__c` | string | Restricted picklist — guarded. |
| `agencyCode` | `VRNA__Agency_Code__c` | string | |
| `oldProducer` | `Old_Producer__c` | string | |
| `limitCategory` | `Limit_Category__c` | string | Restricted picklist — guarded. |
| `paymentType` | `Payment_Type__c` | picklist | Restricted picklist — guarded. |
| `payMode` | `Pay_Mode__c` | picklist | Restricted picklist — guarded. |
| `house` | `VRNA__House__c` | checkbox | Accepts boolean, `"true"`/`"false"` string, or null. |
| `isActive` | `Active_Policy__c` | checkbox | Surfaced on every policy projection. Also filterable on `GET /api/v2/cap/policies?isActive=...`, `GET /api/v2/cap/list?isActive=...`, and `POST /api/v2/cap/search` body. CAP list/search uses envelope-narrowing semantics: account qualifies if ≥1 policy matches, envelope's `policies[]` stays unfiltered. |
| `renewalPaymentConfirmed` | `Renewal_Payment_Confirmed__c` | checkbox | Manual flag indicating renewal payment received from the insured. Available across all statuses including `Written (Sold)`. |

### Premium

| JSON field | `VRNA__Policy__c` field | Type | Notes |
|---|---|---|---|
| `premium.annual` | `VRNA__Initial_Premium_Amount__c` | currency | Write target on POST. Surfaces on GET as `initialPremium` (originally-bound amount, fixed for life of policy). |
| `premium.currency` | (not stored separately; org default USD) | string | |
| `premium.target` | `VRNA__Target_Premium__c` | currency | |

**Read-only outbound premium fields** (not part of POST input):

| GET field | `VRNA__Policy__c` field | Notes |
|---|---|---|
| `annualPremium` | `VRNA__Current_Annual_Premium__c` | Current in-force annual premium (formula = `Initial + Total_Endorsement_Premium_2`). Tracks endorsements / mid-term adjustments. Drives the `Anchor` policy tag. |
| `initialPremium` | `VRNA__Initial_Premium_Amount__c` | Originally-bound amount (same field POST writes via `premium.annual`). Drives `renewalPriceIncreasePct` and `supersededPriceIncreasePct`. |
| `annualizedPremium` | `VRNA__Annualized_Premium__c` | Pro-rated to a 12-month equivalent. |
| `targetPremium` | `VRNA__Target_Premium__c` | Carrier's target premium. |
| `renewalPriceIncreasePct` | derived | `((current.initialPremium − prior.initialPremium) / prior.initialPremium) × 100` via `VRNA__Prior_Expired_Policy__r`. Backward-looking. |
| `supersededPriceIncreasePct` | derived | `((supersededBy.initialPremium − current.initialPremium) / current.initialPremium) × 100` via `VRNA__Superseded_By__r`. Forward-looking. |

### Billing

| JSON field | `VRNA__Policy__c` field | Type | Notes |
|---|---|---|---|
| `billing.frequency` | `VRNA__Billing_Frequency__c` | picklist | Wire `monthly` / `annual` → capitalized labels. Restricted picklist — guarded. |
| `billing.type` | `VRNA__Billing_Type__c` | picklist | Wire `direct_bill` → `Direct Bill`. Restricted picklist — guarded. |
| `billing.paymentMethod` | (folded into `Payment_Type__c` or `Pay_Mode__c` depending on org config) | picklist | |

### Lookup-backed relationships (resolved server-side from caller-supplied keys)

| JSON field (input shape) | `VRNA__Policy__c` lookup field | Lookup target | Resolution key |
|---|---|---|---|
| `primaryProducer` (`{username}` or bare string) | `VRNA__Primary_Producer__c` | User | `Username` |
| `accountManager` (`{username}` or bare string) | `VRNA__Account_Manager__c` | User | `Username` |
| `customerServiceRep` (`{username}` or bare string) | `Customer_Service_Representative__c` | User | `Username` |
| `subProducer` (`{accountId}` or bare string) | `VRNA__Sub_Producer__c` | Account | Salesforce Account Id |
| `billingCompany` (`{accountId}` or bare string) | `VRNA__Billing_Company__c` | Account | Salesforce Account Id |
| `priorExpiredPolicy` (`{policyId}` or bare string) | `VRNA__Prior_Expired_Policy__c` | VRNA__Policy__c | Salesforce Policy Id. Also surfaced on read as the full nested `priorPolicy` object (column-level only). |
| `supersededBy` (`{policyId}` or bare string) | `VRNA__Superseded_By__c` | VRNA__Policy__c | Salesforce Policy Id. Also surfaced on read as the full nested `supersededPolicy` object (column-level only). |
| `issuingCarrier` (`{code}` or bare string) | `VRNA__Issuing_Carrier__c` | Account (RecordType: Carrier) | `VRNA__Carrier_Code__c` |
| `carrier.code` (within `carrier` block) | `VRNA__Issuing_Carrier__c` (same lookup) | Account | Same as above |

GET responses always return the structured form: `{"username": "..."}`, `{"accountId": "0017z..."}`, `{"policyId": "a0W7z..."}`, `{"code": "..."}`.

### Flags

| JSON field | `VRNA__Policy__c` field | Type | Notes |
|---|---|---|---|
| `flags.billedViaBroker` | `Billed_Via_Broker__c` | checkbox | |
| `flags.isCCV` | `CCV_Policy__c` | checkbox | |

### Schema simplification (2026-05-28)

The dedicated LOB-block sub-trees (`generalLiability`, `workersComp`, `umbrella`, `truckingOperations`, `lifeInsured`, top-level `mortgagee`) and `policies[].quotedCarriers[]` were retired. Their fields were merged into the existing entities:

| Old location | New location |
|---|---|
| `generalLiability.annualRevenue` | `business.annualRevenue` (already existed) |
| `generalLiability.yearsInBusiness` | `business.yearsInBusiness` (already existed) |
| `generalLiability.numEmployees` | `business.fullTimeEmployees + business.partTimeEmployees` (already existed) |
| `generalLiability.squareFootage` | `business.squareFootage` (NEW) |
| `generalLiability.operationsDescription` | `business.operationsDescription` (NEW) |
| `generalLiability.priorLosses` | `business.priorLosses5yr` (NEW) |
| `generalLiability.additionalInsureds[]` | `policies[].additionalInsureds[]` (NEW at policy level) |
| `workersComp.classificationCodes[]` | `policies[].classificationCodes[]` (NEW at policy level) |
| `workersComp.totalAnnualPayroll`, `.experienceModifier` | dropped (rating-time concerns) |
| `umbrella.underlyingPolicies[]` | dropped (umbrella schedule is for the rater) |
| `truckingOperations.dotNumber`, `.mcNumber` | `business.dotNumber`, `business.mcNumber` (NEW) |
| `truckingOperations.operationType`, `.radiusOfOperation`, `.annualMileage`, `.hazmtCertified`, `.numPowerUnits`, `.numTrailers` | `business.*` (NEW) |
| `truckingOperations.commoditiesHauled[]` | dropped (per-commodity data is rating-time) |
| `lifeInsured.{firstName, lastName, dateOfBirth, …}` | `contacts[]` with `role: "primary_insured"` |
| top-level `mortgagee` on policy | `policies[].property.mortgagee` (nested where it belongs) |
| `policies[].quotedCarriers[]` | dropped (CAP intake does not carry carrier-quote data) |

Two new policy-level arrays remain accepted on the wire but **are not persisted** (no SObject target today):

- `policies[].additionalInsureds[]` — GL certificate holders / co-insureds
- `policies[].classificationCodes[]` — WC class codes

These pass validation and are silently dropped on insert. Future child SObjects (e.g. `RI_Additional_Insured__c`, `RI_Classification_Code__c`) would enable round-trip if business demand emerges.

**History.** Until 2026-05-27 the original LOB sub-trees were JSON-stashed onto a `VRNA__Policy__c.Policy_Details_JSON__c` long-text column. The column and the stash logic were deleted in that round. The current round (2026-05-28) replaced the wire shape itself, merging fields into the existing entities so the API surface is simpler and free of duplication with `business`.

`beneficiaries[]` is the survivor — it has its own SObject (`RI_Beneficiary__c`, see below) and round-trips fully.

---

## `policies[*].drivers[*]` → `Driver__c`

```json
{
  "firstName": "...", "middleName": "...", "lastName": "...",
  "dateOfBirth": "YYYY-MM-DD",
  "licenseNumber": "CO-12345", "licenseState": "CO",
  "licenseClass": "A" | "B" | "C",   // CDL — required for trucking
  "isPrimary": true,
  "relationship": "insured" | "spouse" | "dependent" | "other" | "owner" | "employee" | "subcontractor",
  "gender": "...", "maritalStatus": "...",
  "licenseStatus": "...", "firstLicensedDate": "YYYY-MM-DD",
  "yearsExperience": 10,
  "occupation": "...", "industry": "...",
  "mvrStatus": "clean" | "minor_violations" | "major_violations"
}
```

| JSON field | `Driver__c` field | Type | Notes |
|---|---|---|---|
| (parent policy) | `Policy__c` | master-detail → VRNA__Policy__c | Set from upserted Policy. |
| (parent account) | `Account__c` | lookup → Account | Set from upserted Account. |
| `firstName` | `First_Name__c` | string | |
| `middleName` | `Middle_Name__c` | string | |
| `lastName` | `Last_Name__c` | string | |
| `dateOfBirth` | `Date_of_Birth__c` | date | |
| `licenseNumber` | `Driver_License__c` | string | Used as the resolution key for `vehicles[].primaryDriverRef`. |
| `licenseState` | `State__c` | string | |
| `isPrimary` | `Primary_Driver__c` | checkbox | Exactly one per policy must be `true`. |
| `relationship` | `Relationship_To__c` | picklist | |
| `gender` | `Gender__c` | picklist | |
| `maritalStatus` | `Marital_Status__c` | picklist | |
| `licenseStatus` | `License_Status__c` | picklist | |
| `firstLicensedDate` | `Date_First_Licensed__c` | date | |
| `yearsExperience` | `Years_Experience__c` | number | |
| `occupation` | `Occupation__c` | string | |
| `industry` | (not stored — gap) | string | |
| `licenseClass` | `License_Class__c` | picklist | CDL class (A/B/C). Required for trucker LOB; gated through the active-picklist guard. |
| `mvrStatus` | (not stored — gap) | enum | |

---

## `policies[*].vehicles[*]` → `Vehicle__c`

```json
{
  "vin": "17-char VIN",
  "year": 2024, "make": "Honda", "model": "Accord",
  "usage": "pleasure" | "commute" | "business" | "commercial" | "service" | "delivery",
  "ownershipType": "owned" | "financed" | "leased",
  "primaryDriverRef": "CO-12345",          // a driver's licenseNumber
  "vehicleType": "...", "bodyType": "...", "color": "...",
  "registeredState": "CO",
  "annualMileage": 12000,
  "costNew": 35000.0,
  "insuredValue": 25000.0,
  "gvwr": 26000, "vehicleClass": "Class 8",   // trucking
  "features": { "antiLockBrakes": true, "antiTheft": true }
}
```

| JSON field | `Vehicle__c` field | Type | Notes |
|---|---|---|---|
| (parent policy) | `Policy__c` | master-detail → VRNA__Policy__c | |
| (parent account) | `Account__c` | lookup → Account | |
| `vin` | `VIN__c` | string | 17 chars, excludes I/O/Q. |
| `year` | `Year__c` | string | Stored as string. |
| `make` | `Make__c` | string | |
| `model` | `Model__c` | string | |
| `usage` | (folded — see notes) | picklist | |
| `ownershipType` | `Ownership_Type__c` | picklist | Wire enum mapped: `owned` → `OWNNOPAYMENT`, `financed` → `OWNMAKINGPAYMENT`, `leased` → `LEASED`. |
| `primaryDriverRef` | `Primary_Driver__c` | lookup → Driver__c | Resolved from `Driver__c.Driver_License__c` of the same policy. |
| `registeredState` | `Registered_State__c` | string | |
| `annualMileage` | `Annual_Mileage__c` | number | |
| `costNew` | `New_Cost_Amount__c` | currency | |
| `insuredValue` | `Market_Value__c` | currency | Conditionally required when `ownershipType` is `financed` or `leased`. |
| `features.antiLockBrakes` | `Anti_Lock_Brakes__c` | checkbox | |
| `features.antiTheft` | `Anti_Theft_Device__c` (set to `'ALARM'` when true) | picklist | Crude mapping; org may want richer values. |
| `gvwr` | `GVWR__c` | number | Pounds. Required for trucker LOB. |
| `vehicleClass` | `Vehicle_Class__c` | picklist | `class_1`…`class_8`. Required for trucker LOB; gated through the active-picklist guard. |
| `bodyType`, `color`, `vehicleType` | (not stored — gap) | | |

---

## `policies[*].coverages[*]` → `RI_Coverage__c`

```json
{
  "type": "bodily_injury_liability" | "property_damage_liability" | "dwelling"
        | "personal_property" | "personal_liability" | "comprehensive" | "collision"
        | "uninsured_motorist" | ...,
  "coverageCode": "A" | "B" | "C" | ...,
  "perPersonLimit": 100000, "perOccurrenceLimit": 300000, "aggregateLimit": 2000000,
  "limit": 500000.0,
  "deductible": 1000, "deductibleType": "...",
  "faceAmount": 500000.0,   // life
  "dailyLimit": 200, "perDisablementLimit": 1000, "maxDays": 30,
  "appliesTo": "...", "waitingPeriodDays": 7,
  "percentOfA": 50.0
}
```

| JSON field | `RI_Coverage__c` field | Type |
|---|---|---|
| (parent) | `Policy__c` (master-detail → VRNA__Policy__c) | |
| `type` | `Coverage_Type__c` | picklist |
| `coverageCode` | `Coverage_Code__c` | string |
| `perPersonLimit` | `Per_Person_Limit__c` | currency |
| `perOccurrenceLimit` | `Per_Occurrence_Limit__c` | currency |
| `aggregateLimit` | `Aggregate_Limit__c` | currency |
| `limit` (wire alias for the JS reserved word) | `Limit__c` | currency |
| `deductible` | `Deductible__c` | currency |
| `deductibleType` | `Deductible_Type__c` | picklist |
| `faceAmount` | `Face_Amount__c` | currency |
| `dailyLimit` | `Daily_Limit__c` | currency |
| `perDisablementLimit` | `Per_Disablement_Limit__c` | currency |
| `maxDays` | `Max_Days__c` | number |
| `appliesTo` | `Applies_To__c` | string |
| `waitingPeriodDays` | `Waiting_Period_Days__c` | number |
| `percentOfA` | `Percent_Of_A__c` | percent |

---

## `policies[*].locations[*]` → `RI_Location__c`

```json
{
  "isPrimary": true,
  "address": { "street": "...", "city": "...", "state": "...", "postalCode": "...", "country": "..." },
  "buildingOwnership": "owned" | "leased",
  "yearBuilt": 2005, "squareFeet": 5000,
  "constructionType": "frame" | "masonry" | "mixed" | "fire_resistive",
  "occupancyType": "office" | "retail" | "warehouse" | "manufacturing" | "restaurant",
  "buildingLimit": 1500000.0, "businessPersonalPropertyLimit": 250000.0,
  "roofYear": 2018, "sprinklerSystem": true, "alarmSystem": true
}
```

| JSON field | `RI_Location__c` field | Type |
|---|---|---|
| (parent) | `Policy__c` (master-detail → VRNA__Policy__c) | |
| `isPrimary` | `Is_Primary__c` | checkbox |
| `address.street` | `Street__c` | string |
| `address.city` | `City__c` | string |
| `address.state` | `State__c` | string |
| `address.postalCode` | `Postal_Code__c` | string |
| `address.country` | `Country__c` | string |
| `buildingOwnership` | `Building_Ownership__c` | picklist |
| `yearBuilt` | `Year_Built__c` | number |
| `squareFeet` | `Square_Feet__c` | number |
| `constructionType` | `Construction_Type__c` | picklist |
| `occupancyType` | `Occupancy_Type__c` | picklist |
| `buildingLimit` | `Building_Limit__c` | currency |
| `businessPersonalPropertyLimit` | `BPP_Limit__c` | currency |
| `roofYear` | `Roof_Year__c` | number |
| `sprinklerSystem` | `Sprinkler_System__c` | checkbox |
| `alarmSystem` | `Alarm_System__c` | checkbox |

**Required when LOB = bop**: `address`, `isPrimary`.
**Required when LOB = commercial_property**: above plus `buildingOwnership`, `yearBuilt`, `squareFeet`, `constructionType`, `occupancyType`. `buildingLimit` is conditionally required when `buildingOwnership = owned`.

---

## `policies[*].property` → `Property__c` (homeowners only)

Singleton per policy; the queueable upserts by matching `Property__c.Policy__c = policyId`.

```json
{
  "address": {...},
  "dwellingType": "single_family" | "condo" | "townhouse" | "mobile" | "multi_family",
  "occupancy": "owner_occupied" | "tenant_occupied" | "vacant",
  "use": "primary" | "secondary" | "rental",
  "yearBuilt": 1998, "squareFeet": 2200,
  "valuation": { "replacementCost": 385000.0, "purchasePrice": 365000.0, "purchaseDate": "2020-07-15" },
  "constructionType": "frame" | "masonry" | "mixed" | "fire_resistive",
  "basement": { "present": true, "type": "finished" | "unfinished" },
  "hvac": { "airConditioning": "central" | "window" | "none" },
  "security": { "burglarAlarm": true, "doorLocks": "deadbolt" | "standard" },
  "fireProtection": { "distanceToHydrantFt": 500, "distanceToStationMiles": 2.5 },
  "exposures": { "businessOnPremises": false, "animals": "dog_non_aggressive" | "none" | ... }
}
```

Mapping is mostly 1:1 onto `Property__c` standard columns; `valuation` flattens to `Replacement_Cost__c`, `Purchase_Price__c`, `Purchase_Date__c`. Nested objects flatten using the same path-with-dot → field convention.

---

## `policies[*].beneficiaries[*]` → `RI_Beneficiary__c` (life only)

```json
{
  "firstName": "...", "middleName": "...", "lastName": "...",
  "dateOfBirth": "YYYY-MM-DD",
  "relationship": "spouse" | "child" | "other",
  "percentage": 100,
  "type": "primary" | "contingent"
}
```

| JSON field | `RI_Beneficiary__c` field | Type |
|---|---|---|
| (parent) | `Policy__c` (master-detail → VRNA__Policy__c) | |
| `firstName` | `First_Name__c` | string |
| `middleName` | `Middle_Name__c` | string |
| `lastName` | `Last_Name__c` | string |
| `dateOfBirth` | `Date_of_Birth__c` | date |
| `relationship` | `Relationship__c` | picklist |
| `percentage` | `Percentage__c` | percent |
| `type` | `Type__c` | picklist |

Beneficiary `ssn` is **never persisted** (validator rejects non-null per ADR-006 D3).

---

## `policies[*].quotedCarriers[*]` — read-only on GET

The **inbound** write path was retired (2026-05-28); CAP intake does not accept `quotedCarriers[]` on POST. The **outbound** projection on GET (`/cap/{accountId}`, `/cap/list`) still surfaces any `Proposed_Carrier__c` rows attached to the policy — they're populated by downstream quoting workflows, not by CAP itself.

| Source field | DTO field on GET |
|---|---|
| `Proposed_Carrier__c.Carrier_Name__c` | `name` |
| `Proposed_Carrier__c.Quoting_Carrier_Code__c` | `code` |
| `Proposed_Carrier__c.Premium__c` | `premium` |
| `Proposed_Carrier__c.Status__c` | `status` |
| `Proposed_Carrier__c.Policy_Term__c` | `term` |
| `Proposed_Carrier__c.Comments__c` | `failureReason` |

---

## Lookup resolution flow (summary)

When a request includes a lookup-backed field (e.g. `policies[].primaryProducer`), the server runs a per-key resolver before policy insert:

```
caller key (username / carrier code / SF Id)
   ↓
batch SOQL on lookup target
   ↓
{ key → SF Id } map
   ↓
populate policy[] writes
   ↓
unknown keys → logged warning; field left null
```

Specifically:
- `Username` (User) — bulk SELECT by `Username IN :keys`, including the `.qastageb` sandbox suffix.
- `code` (Issuing Carrier) — bulk SELECT on Account where `VRNA__Carrier_Code__c IN :keys` (no RT filter, all Carrier accounts).
- `accountId` (sub-producer, billing company) — bulk SELECT on Account where `Id IN :keys`.
- `policyId` (prior expired, superseded by) — bulk SELECT on `VRNA__Policy__c` where `Id IN :keys`.

Unknown keys silently leave the lookup null; the policy is still inserted.

---

## What's currently a **gap** (request schema field with no SF write)

These fields are accepted in the request but not yet persisted:

- `business.partTimeEmployees` round-trip — written value is summed into `VRNA__Number_of_Employees__c`; GET returns the total in `fullTimeEmployees` and `partTimeEmployees` as `null`. Dedicated FT/PT columns are a follow-up.
- `policies[].additionalInsureds[]` → `RI_Additional_Insured__c` (master-detail to `VRNA__Policy__c`). Wired: `name` → `Insured_Name__c`; `address.street/city/state/postalCode` → `Street__c/City__c/State__c/Postal_Code__c`.
- `policies[].classificationCodes[]` → `RI_Classification_Code__c` (master-detail to `VRNA__Policy__c`). Wired: `code` → `Code__c`; `description` → `Description__c`; `payroll` → `Payroll__c` (currency); `rate` → `Rate__c` (number).

### Tier-C catch-all → `RI_Submission_Attribute__c`

Wire-accepted scalars with no dedicated SObject column are persisted as
`(Field__c, Value__c, Submission__c)` rows on `RI_Submission_Attribute__c`,
keyed by JSON-pointer-style paths (e.g. `policies[0].vehicles[1].color`).
Lossless capture; promotion to a dedicated column is per-field follow-up.
Walked by `RI_CapTierCExtractor.extract` and inserted alongside the
`Submission__c` envelope. Currently covered:

- `business.squareFootage`, `business.operationsDescription`, `business.priorLosses5yr`, `business.operationType`, `business.radiusOfOperation`, `business.annualMileage`, `business.hazmtCertified`, `business.numPowerUnits`, `business.numTrailers`
- `account.physicalAddress.{street,city,state,postalCode}`
- `drivers[].industry`, `drivers[].mvrStatus` (note: `drivers[].licenseClass` is wired to `Driver__c.License_Class__c`)
- `vehicles[].bodyType`, `vehicles[].color`, `vehicles[].vehicleType` (note: `gvwr` and `vehicleClass` are wired)
- `coverages[].perAccidentLimit`, `coverages[].perEmployeeLimit`, `coverages[].policyLimit`, `coverages[].valuationMethod`
- `policies[].property.mortgagee.loanNumber` + `address.{street,city,state,postalCode}`

These should either:
1. Be added as new fields on the corresponding SObject, OR
2. Be dropped from the request schema if the business doesn't need them.

> The earlier option of "stash on `Policy_Details_JSON__c`" no longer applies — that column was deleted from `VRNA__Policy__c` on 2026-05-27.

See `docs/openapi/api-gaps-renewal-scoring.md` for the related gap tracking on read-side derived fields.

---

## `RI_Submission_Policy_Status__c` — per-policy status link

Materialises the `Submission__c` ↔ `VRNA__Policy__c` relationship and
carries the AH-facing business status the outbound callback layer emits.
One row per policy in a submission. Created by `RI_CapPolicyQueueable`
during envelope finalize; never created by the trigger.

| Field | Type | Source / purpose |
|---|---|---|
| `Submission__c` | Master-Detail → `Submission__c` | Parent envelope. |
| `Policy__c` | Lookup → `VRNA__Policy__c` (required) | The policy this row tracks. |
| `External_Submission_Id__c` | Text(80), Indexed | Caller-supplied `submission.xSubmissionId`. Denormalized from the envelope so the callback handler reads externals in one query. |
| `External_Policy_Id__c` | Text(80), External ID | Caller-supplied `policies[i].xPolicyId`. |
| `Status__c` | Picklist (Restricted, tracked) | `Unclaimed` (default), `Claimed`, `Info Needed`, `Back to review`, `Quotes Sent`, `Bind Requested`, `Bound`, `Policy issued`, `Declined`, `Lost`, `Expired`. Trigger driver. |

Status transitions on this row trigger
`RI_SubmissionStatusSyncService.handleAfterUpdate`, which maps the new
`Status__c` to a past-tense event constant via
`RI_Submission_Status_Map__mdt` and schedules a callback via the existing
`RI_CallbackService.schedule` path.

### `RI_Submission_Status_Map__mdt` — status → event mapping

Eleven seed rows (one per `Status__c` picklist value). `Event_Type__c` is the
**internal** canonical event constant; the wire-facing name a downstream
consumer receives is resolved per source via `RI_Callback_Event_Type_Map__mdt`
(see next section).

| RI_Submission_Status | Event_Type (internal)     | Policy_Status (ref)      | X_Stage (ref)     |
|----------------------|---------------------------|--------------------------|-------------------|
| Unclaimed       | *(blank — no event)*        | Pre-Qualification        | Submitted         |
| Claimed         | SUBMISSION.CLAIMED          | Quoting                  | Submitted         |
| Info Needed     | SUBMISSION.INFO_REQUESTED   | Quoting                  | Submitted         |
| Back to review  | SUBMISSION.REVIEW_RESUMED   | Quoting                  | Submitted         |
| Quotes Sent     | SUBMISSION.QUOTE_SENT       | Proposal                 | Quoted / Proposed |
| Bind Requested  | SUBMISSION.BIND_REQUESTED   | Pending                  | Proposed          |
| Bound           | SUBMISSION.BOUND            | Written (Sold)           | Won               |
| Policy issued   | SUBMISSION.POLICY_ISSUED    | Written (Sold)           | Won               |
| Declined        | SUBMISSION.DECLINED         | Not Written (Not Sold)   | Lost              |
| Lost            | SUBMISSION.LOST             | Not Written (Not Sold)   | Lost              |
| Expired         | SUBMISSION.EXPIRED          | Expired                  | Lost              |

`Policy_Status` and `X_Stage` are reference-only — runtime only reads
`RI_Submission_Status__c` (the key) and `Event_Type__c`.

### Dispatch model — one callback row per submission

The callback row is created **once**, at initial registration (typically the POST that carries `submission.callbackUrl`). Every subsequent event — SF-driven status transitions, inbound PATCH/DELETE echoes — **mutates the same row** via `RI_CallbackService.dispatchEvent(parentId, eventType)`:

- `Event_Type__c` ← the new past-tense constant (e.g. `SUBMISSION.CLAIMED`)
- `Status__c` ← `pending`
- `Attempt_Number__c` ← `1`
- `HTTP_Status_Code__c`, `Error_Message__c`, `Last_Attempted_At__c`, `Delivered_At__c`, `Next_Retry_At__c`, `Request_Payload__c`, `Response_Body__c` ← cleared
- `URL__c` ← unchanged (registered at POST time, immutable thereafter)

The dispatcher Queueable is then enqueued for the same row Id. The handler's reverse-lookup (`SELECT Submission__c WHERE Callback_Name__c = :callback.Name`) is stable because `Submission__c.Callback_Name__c` is written once at registration and never overwritten.

**Side effect:** the `RI_Callback__c` table holds only the **current** dispatch state per submission; it is not a per-event audit log. Use `RI_Log__c` entries (action = `cap_status_transition`) for the audit trail of "what events fired and when."

### Behavior under rapid sequential transitions

If two transitions fire faster than the async dispatcher drains the queue, both mutate the same row. The Queueable reads the row at execution time, so it sees whichever `Event_Type__c` is latest when it actually runs — i.e. the **last-write-wins**. Earlier events in that burst may not be delivered as distinct POSTs to the caller.

In practice UW actions are minutes apart and the dispatcher delivers in <1s, so the burst pattern is uncommon. Retries during transition bursts have the same "latest wins" behavior. If you need every event in a burst delivered separately, queue them through a serializing mechanism — out of scope for v1.

### Inbound (PATCH) status updates

`PATCH /api/v2/cap/submissions/{id}` accepts a `policies[]` block where
each entry carries `{ xPolicyId | policyId, subStatus }`. The handler:

1. Looks up the link row by `External_Policy_Id__c` (preferred) or `Policy__c`.
2. Sets `RI_SubmissionStatusSyncService.skipOutboundCallback = true` for
   the duration of the DML so the trigger does **not** echo an outbound
   callback back to the caller.
3. Updates the link row's `Status__c`.
4. Returns per-entry outcomes (`updated`, `unchanged`, `failed`).

---

## Reference

- **Code**: `force-app/main/submissionApi/classes/RI_CapIngestService.cls` (Account / Contact / envelope writes); `RI_CapPolicyQueueable.cls` (Policy + children writes, link-row creation); `RI_SubmissionStatusSyncService.cls` (trigger orchestrator for outbound status callbacks); `RI_SubmissionUpdateCallbackHandler.cls` (per-policy snapshot payload builder); `RI_PolicyApiService.cls` (lookup resolution helpers).
- **Object metadata**: `force-app/main/default/objects/Account/`, `Contact/`, `VRNA__Policy__c/`, `Driver__c/`, `Vehicle__c/`, `Property__c/`, `Proposed_Carrier__c/`; `force-app/main/submissionApi/objects/` (CAP-introduced `RI_Coverage__c`, `RI_Location__c`, `RI_Beneficiary__c`, `Submission__c`, `RI_Submission_Policy_Status__c`).
- **Mapping CMT**: `force-app/main/submissionApi/objects/RI_Submission_Status_Map__mdt/`; seed rows under `force-app/main/submissionApi/customMetadata/RI_Submission_Status_Map.*.md-meta.xml`.
- **Companion docs**: `docs/openapi/submission-api.yaml`, `docs/openapi/department-lob-matrix.md`, `docs/openapi/line-of-business-glossary.md`, `docs/openapi/api-gaps-renewal-scoring.md`.
- **Identity policy**: `~/.claude/projects/.../memory/feedback_cap_api_no_legacy_ids.md` — server owns Salesforce Id; no Legacy_*Id__c in the public contract.
