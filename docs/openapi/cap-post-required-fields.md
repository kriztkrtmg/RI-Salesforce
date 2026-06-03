# CAP POST — Required Fields Reference

The authoritative required-field map for `POST /api/v2/cap`, drawn from
`docs/openapi/submission-api.yaml` and the `RI_CapApiValidator` enforcement.
Anything not listed here is **optional on POST**.

**Design principle.** The contract requires only what is genuinely known at
broker intake. Downstream artifacts — bound carrier, quoted premium, billing
terms, rated coverages — are **optional on POST** and populated by quoting /
binding workflows. The same fields are **always surfaced on GET** once the
downstream workflows fill them in. Forward-facing callers should treat POST
as the "create-the-prospect" gate, not the "I have everything" gate.

---

## Top-level envelope

`SubmissionEnvelope.required = [submission, account, contacts, policies]`

```text
{
  submission   ✱    SubmissionMeta
  account      ✱    SubmissionAccountDTO
  business           SubmissionBusinessDTO        ← required IFF account.type=commercial
  contacts     ✱    SubmissionContactDTO[]        (minItems: 1)
  policies     ✱    Policy[]                      (minItems: 1)
  underwriting       free-form k/v map
}
```

---

## `submission` — `SubmissionMeta`

`required = [source, agentCode]`

| Field | Required | Notes |
|---|---|---|
| `source` | ✱ | Upstream system identifier (free-form, schema v2) |
| `agentCode` | ✱ | ≤ 255 chars |
| `channel` |  | Defaults to `"API"` |
| `submittedAt` |  | ISO 8601 datetime |
| `remarks` |  | Free-form |
| `callbackUrl` |  | Outbound webhook destination — creates `RI_Callback__c` with status `pending`; dispatched on terminal state with NC-based auth and exponential-backoff retries (see `webhook-receiver-guide.md`) |

---

## `account` — `SubmissionAccountDTO`

`required = [type, firstName, lastName, email, phone, mailingAddress]`

| Field | Required | Notes |
|---|---|---|
| `type` | ✱ | enum `individual` \| `commercial` |
| `firstName` | ✱ | |
| `lastName` | ✱ | |
| `email` | ✱ | |
| `phone` | ✱ | |
| `mailingAddress` | ✱ | `Address` — see [Address rules](#address) |
| `middleName` |  | |
| `mobilePhone` |  | Mapped to `Account.VRNA__Cell_Phone__c` |
| `dateOfBirth` |  | |
| `agency`, `branch`, `referralSource` |  | |
| `physicalAddress`, `billingAddress` |  | `Address` |
| `accountId` |  | **Read-only** — server-assigned by natural-key dedupe (email + phone + name) |

---

## `business` — `SubmissionBusinessDTO`

**Required only when `account.type = commercial`**, and unconditionally validated
when supplied.

`required = [legalName, entityType, primaryAddress]`

| Field | Required | Notes |
|---|---|---|
| `legalName` | ✱ | |
| `entityType` | ✱ | enum `llc` \| `corporation` \| `sole_proprietor` \| `partnership` \| `non_profit` |
| `primaryAddress` | ✱ | `Address` |
| `dba` |  | |
| `fein` |  | |
| `yearsInBusiness` |  | |
| `annualRevenue` |  | |
| `fullTimeEmployees`, `partTimeEmployees` |  | |
| `industryCode`, `industryDescription`, `website` |  | |
| **GL operational** — `squareFootage`, `operationsDescription`, `priorLosses5yr` |  | Absorbed onto `business` in the 2026-05-28 simplification |
| **Trucking operational** — `dotNumber`, `mcNumber`, `operationType`, `radiusOfOperation`, `annualMileage`, `hazmtCertified`, `numPowerUnits`, `numTrailers` |  | Same simplification |

---

## `contacts[]` — `SubmissionContactDTO`

**`minItems: 1`. Exactly one entry must have `isPrimary: true`** (the validator
rejects zero-primary and multi-primary arrays with **400**).

Per-contact: `required = [firstName, lastName, email, isPrimary, role]`

| Field | Required | Notes |
|---|---|---|
| `firstName` | ✱ | |
| `lastName` | ✱ | |
| `email` | ✱ | Required on every contact, primary and non-primary |
| `isPrimary` | ✱ | Boolean; exactly one contact in the array must be `true` |
| `role` | ✱ | enum `primary_insured` \| `spouse` \| `dependent` \| `other` \| `business_owner` \| `officer` \| `employee` \| `authorized_representative` |
| `dateOfBirth` | conditional | Required when the contact also appears as a `Driver` or life insured on any policy in the same envelope |
| `phone`, `mobilePhone` |  | |
| `gender`, `maritalStatus`, `occupation` |  | |
| `consent` |  | `{ allowTexting, allowEmail, allowVoice }` |
| `mailingAddress` |  | `Address` |
| `contactId` |  | **Read-only** — server-assigned |

---

## `policies[]` — `Policy`

**`minItems: 1`.**

`required = [lineOfBusiness, department, effectiveDate, expirationDate, riskAddress]`

### Always required

| Field | Required | Notes |
|---|---|---|
| `lineOfBusiness` | ✱ | enum (10 codes) — constrained by `department` (see matrix below) |
| `department` | ✱ | enum `personal` \| `commercial` \| `benefits` \| `trucking` |
| `effectiveDate` | ✱ | ISO date |
| `expirationDate` | ✱ | ISO date |
| `riskAddress` | ✱ | `Address` |

### Optional on POST — populated downstream, surfaced on GET

These blocks are **optional at intake**. Quoting and binding workflows populate
them later; the GET response always surfaces the live values once available.
When a block IS supplied on POST, its own required sub-fields are still
validated (sub-field-only validation — partial blocks are not allowed).

| Block | When supplied, required sub-fields |
|---|---|
| `carrier` | `name`, `code` |
| `premium` | `annual`, `currency` |
| `billing` | `frequency`, `type` |
| `coverages` | per-entry `type`; per-`type` enforced limit/deductible combinations |

### Other optional intake-time fields

`term`, `remarks`, `policyNumber`, `status`, `boundDate`, `flags`,
`isActive`, `recordType`, all column-backed metadata (`agency`, `branch`,
`paymentType`, `policyIssuingState`, `limitCategory`, `oldProducer`,
`agencyCode`, `house`), all lookup-backed fields (`primaryProducer`,
`customerServiceRep`, `accountManager`, `subProducer`, `billingCompany`,
`issuingCarrier`, `priorExpiredPolicy`, `supersededBy`).

### Read-only (any caller-supplied value is silently discarded)

`policyId`, `accountId`, `quotedCarriers[]`, all `riskFlags.*`, all
server-derived scoring fields (`renewalPriceIncreasePct`, `carrierNonRenewal`,
`previousTermCarrierNonRenewed`, `policyTag`, `crossSellOpportunities`,
`agentOfRecord`, `customerTier`), `owner`, `createdBy`, `agencyMeta`, and the
nested projections `priorPolicy` / `supersededPolicy`.

### LOB-conditional sub-trees

These become **required by virtue of LOB selection**.

| If `lineOfBusiness` is… | …then these become required on the policy |
|---|---|
| `personal_auto`, `commercial_auto`, `trucker` | `drivers[]` (≥1) **and** `vehicles[]` (≥1) |
| `homeowners` | `property` (with optional nested `property.mortgagee`) |
| `life` | `beneficiaries[]` (≥1; per-entry `percentage` required; sum must total 100) |
| `bop`, `commercial_property` | `locations[]` (≥1, exactly one with `isPrimary: true`) |
| `general_liability` | none (GL co-insureds via `additionalInsureds[]` — accepted but **not persisted today**; GL operational fields live on `business`) |
| `workers_compensation` | none (class codes via `classificationCodes[]` — accepted but **not persisted today**) |
| `umbrella` | none (underlying-policy schedule data flows to the rater downstream, not at intake) |

A missing or partial LOB sub-tree returns **400** with a field-level
validation message identifying the LOB-required field.

### Department ↔ Line of Business matrix (POST-side enforced)

| `department` | Allowed `lineOfBusiness` |
|---|---|
| `personal`   | `personal_auto`, `homeowners` |
| `commercial` | `commercial_auto`, `bop`, `general_liability`, `commercial_property`, `workers_compensation`, `umbrella` |
| `trucking`   | `trucker` |
| `benefits`   | `life` |

Combinations outside this matrix → **400 `INCONSISTENT_FIELDS`**.

**Read-side override.** GET responses never emit `department: trucking`. Any
policy whose underlying `VRNA__Department__c` is `Trucking` is projected as
`commercial` on read. POST still accepts `trucking` inbound, and `trucker`
LOB must be written under it.

---

## Nested sub-objects — required fields *when supplied*

### `Address`

The validator requires `street`, `city`, `state`, `postalCode` when the
address is in a required slot (`mailingAddress` on account, `primaryAddress`
on business, `riskAddress` on policy, `address` on certain LOB entries).
`country` and `county` are optional everywhere. The `sameAs*` boolean
shortcuts (`sameAsMailing`, `sameAsAccount`, `sameAsRiskAddress`) allow an
address block to be supplied with no street/city/state/postalCode — the
server resolves the reference.

### `Carrier` *(optional on POST; required IF supplied)*

`required = [name, code]`

### `Premium` *(optional on POST; required IF supplied)*

`required = [annual, currency]`
- `currency` is the wire-side JSON key; the Apex DTO field is `currencyIso`.

### `Billing` *(optional on POST; required IF supplied)*

`required = [frequency, type]`
- `frequency` enum: `monthly` \| `quarterly` \| `semi_annual` \| `annual`
- `type` enum: `direct_bill` \| `agency_bill`
- `paymentMethod = mortgagee_pay` is conditionally required when a homeowners
  policy includes a `property.mortgagee` block — server returns **400** when
  the two are inconsistent.

### `Coverage` *(per entry of `coverages[]`)*

`required = [type]`. Per-`type` enforced limit/deductible field combinations;
mismatches return **400** with a field-level validation message. The wire
field is `limit` (renamed in Apex to `limit_x` internally, since `limit` is
reserved).

### `Driver` *(when supplied via LOB conditional)*

| LOB | Minimum-required driver fields |
|---|---|
| `personal_auto`, `commercial_auto` | license number + license state |
| `trucker` | `licenseClass` (CDL) |

### `Vehicle` *(when supplied via LOB conditional)*

| LOB | Minimum-required vehicle fields |
|---|---|
| `trucker` | `gvwr`, `vehicleClass` |

### `Beneficiary` *(life only)*

Per entry: `percentage` is required. The sum of `percentage` across
`beneficiaries[]` must equal **100** — otherwise **400 `INCONSISTENT_FIELDS`**.

### `Location` *(bop / commercial_property only)*

`locations[]` must have ≥1 entry, with exactly one `isPrimary: true`.

### `Property` *(homeowners only)*

Required when `lineOfBusiness = homeowners`. Optional nested `property.mortgagee`.

### `AdditionalInsured` *(GL — optional, accepted on wire but not persisted today)*

`required = [name]`; optional `address`.

### `ClassificationCode` *(WC — optional, accepted on wire but not persisted today)*

`required = [code, payroll]`.

---

## Phone number formats

Phone slots (`account.phone`, `account.mobilePhone`, `contacts[].phone`,
`contacts[].mobilePhone`) accept any of:

- **E.164**: `+13035550199`
- **Formatted**: `(303) 555-0199`, `303-555-0199`, `303.555.0199`, `303 555 0199`
- **Bare 10-digit**: `3035550199`

The server canonicalizes to bare 10 digits (`3035550199`) before insert to
satisfy the org-wide `Account.Check_for_Valid_Phone` validation rule.
Non-US numbers (any 11-digit number not starting with `1`, or non-10-digit
inputs after stripping the optional `+1` prefix) pass through unchanged and
will be rejected by Salesforce with a structured **400** carrying
`FIELD_CUSTOM_VALIDATION_EXCEPTION` and the offending field.

## Minimum-viable POST payloads

The minimum legal bodies — everything not-yet-known omitted. The validator
passes these end-to-end.

### Personal Auto (individual prospect, pre-quote)

```json
{
  "submission": {
    "source": "AcmeBrokerPortal",
    "agentCode": "RNG-1042"
  },
  "account": {
    "type": "individual",
    "firstName": "Jane",
    "lastName": "Doe",
    "email": "jane@example.com",
    "phone": "+13035550199",
    "mailingAddress": {
      "street": "100 Main St",
      "city": "Denver",
      "state": "CO",
      "postalCode": "80202"
    }
  },
  "contacts": [
    {
      "firstName": "Jane",
      "lastName": "Doe",
      "email": "jane@example.com",
      "isPrimary": true,
      "role": "primary_insured",
      "dateOfBirth": "1990-04-19"
    }
  ],
  "policies": [
    {
      "lineOfBusiness": "personal_auto",
      "department": "personal",
      "effectiveDate": "2026-07-01",
      "expirationDate": "2027-07-01",
      "riskAddress": {
        "street": "100 Main St",
        "city": "Denver",
        "state": "CO",
        "postalCode": "80202"
      },
      "drivers":  [ { "firstName": "Jane", "lastName": "Doe", "dateOfBirth": "1990-04-19", "licenseNumber": "D1234567", "licenseState": "CO" } ],
      "vehicles": [ { "year": 2022, "make": "Toyota", "model": "Camry", "vin": "1HGCM82633A123456" } ]
    }
  ]
}
```

### General Liability (commercial prospect, pre-quote)

```json
{
  "submission": {
    "source": "AcmeBrokerPortal",
    "agentCode": "RNG-1042"
  },
  "account": {
    "type": "commercial",
    "firstName": "Maria",
    "lastName": "Alvarez",
    "email": "maria@bluestonebistro.com",
    "phone": "+13035550199",
    "mailingAddress": {
      "street": "1820 Blake St",
      "city": "Denver",
      "state": "CO",
      "postalCode": "80202"
    }
  },
  "business": {
    "legalName": "Bluestone Bistro LLC",
    "entityType": "llc",
    "primaryAddress": {
      "street": "1820 Blake St",
      "city": "Denver",
      "state": "CO",
      "postalCode": "80202"
    }
  },
  "contacts": [
    {
      "firstName": "Maria",
      "lastName": "Alvarez",
      "email": "maria@bluestonebistro.com",
      "isPrimary": true,
      "role": "business_owner"
    }
  ],
  "policies": [
    {
      "lineOfBusiness": "general_liability",
      "department": "commercial",
      "effectiveDate": "2026-07-01",
      "expirationDate": "2027-07-01",
      "riskAddress": {
        "street": "1820 Blake St",
        "city": "Denver",
        "state": "CO",
        "postalCode": "80202"
      }
    }
  ]
}
```

---

## Error responses for missing required fields

The validator collects every violation in one pass and returns **400** with
a structured error envelope. Each violation carries:

| Error code | Trigger |
|---|---|
| `MISSING_REQUIRED_FIELD` | Any required scalar is null/blank (e.g. `account.firstName is required`) |
| `MISSING_LOB_BLOCK` | LOB-conditional sub-tree missing (e.g. `policies[0].vehicles[] must have at least one entry for personal_auto`) |
| `INCONSISTENT_FIELDS` | Department↔LOB matrix violation, beneficiary percentages not totaling 100, etc. |
| `INVALID_FORMAT` | Catch-all for shape/format violations |
| `FIELD_CUSTOM_VALIDATION_EXCEPTION` | Salesforce-side validation rule rejected the row (e.g. phone not 10 digits, picklist value not allowed for the RecordType). Surfaced as 400 with the offending SObject field name(s) — not a 500 |
| `REQUIRED_FIELD_MISSING` | Salesforce-side required field unset (rare — most cases caught by the validator first). Also surfaced as 400 |

Example response body:

```json
{
  "code": "VALIDATION_FAILED",
  "errors": [
    { "code": "MISSING_REQUIRED_FIELD", "message": "account.email is required", "fields": ["account.email"] },
    { "code": "INCONSISTENT_FIELDS",   "message": "lineOfBusiness 'homeowners' is not allowed under department 'commercial'", "fields": ["policies[0].department", "policies[0].lineOfBusiness"] }
  ]
}
```

---

## References

- Spec: [`submission-api.yaml`](./submission-api.yaml) (`#/components/schemas/SubmissionEnvelope` and descendants)
- Validator: `force-app/main/submissionApi/classes/RI_CapApiValidator.cls`
- LOB glossary: [`line-of-business-glossary.md`](./line-of-business-glossary.md)
- Department↔LOB matrix: [`department-lob-matrix.md`](./department-lob-matrix.md)
- Field-level SF mapping: [`cap-sf-schema-mapping.md`](./cap-sf-schema-mapping.md)
