# CAP — Department ↔ Line of Business matrix

> Companion reference for [`submission-api.yaml`](./submission-api.yaml).
> Linked from the `Policy` schema description so it renders alongside the
> Redoc bundle (`Submission_API_Docs.zip`).
>
> For plain-English definitions of each LOB code (plus industry shortcuts
> like BOP, GL, WC, PAP), see [`line-of-business-glossary.md`](./line-of-business-glossary.md).
> For the **full** Salesforce picklist matrix (every `VRNA__Policy_Type__c`
> value, not just the curated wire-API subset), see
> [`policy-type-department-matrix.md`](./policy-type-department-matrix.md).
>
> **ARIA-as-Brain context:** the CAP API is the long-tail / drift-repair
> surface per ADR-013. ARIA's canonical projector reads `policy.department`
> + `policy.lineOfBusiness` directly off `/cap/list` and `/cap/{accountId}`
> for the canonical store backfill.

The CAP REST API treats `department` and `lineOfBusiness` as a two-field key.
`department` is the broad business segment; `lineOfBusiness` (LOB) is the
specific product. **The validator (`RI_CapApiValidator`) enforces the matrix
below on every `POST` / `PATCH` that carries both fields** and returns
`400 INCONSISTENT_FIELDS` on mismatch.

## Matrix

## Storage / POST validation matrix

This is what `RI_CapApiValidator` enforces on every `POST` / `PATCH` that
carries both fields:

| `department` (inbound) | Allowed `lineOfBusiness` |
|---|---|
| `personal`   | `personal_auto`, `homeowners` |
| `commercial` | `commercial_auto`, `bop`, `general_liability`, `commercial_property`, `workers_compensation`, `umbrella` |
| `trucking`   | `trucker` |
| `benefits`   | `life` |

Any combination outside this matrix is rejected with the error
`policies[N].lineOfBusiness=<lob> is not allowed under department=<dept> (allowed: …)`.

> ⚠️ **POST `{trucker, commercial}` is rejected** even though GETs emit
> that pair (see override below). Trucker writes must use
> `department=trucking`; subsequent reads will project the same record
> back as `commercial`. The asymmetry is intentional — POST writes the
> SF picklist value, GET emits the wire shape.

## Read-side override

GET responses always emit `department: "commercial"` for any policy whose
`VRNA__Department__c` is `Trucking`, regardless of LOB. The `trucking`
department exists only as internal Salesforce storage — it never appears
on the wire. So on the read side, the **effective** wire matrix is:

| `department` (on the wire) | `lineOfBusiness` values you'll see |
|---|---|
| `personal`   | `personal_auto`, `homeowners` |
| `commercial` | `commercial_auto`, `bop`, `general_liability`, `commercial_property`, `workers_compensation`, `umbrella`, **`trucker`** |
| `benefits`   | `life` |

## Symmetric on read

`GET /api/v2/cap/policies` and `GET /api/v2/cap/policies/{policyId}` emit the
same wire codes that the `POST` body accepts — not the underlying Salesforce
picklist labels.

| Concept | Wire value (POST + GET) | Underlying SF column / label |
|---|---|---|
| Line of business — personal auto | `personal_auto` | `VRNA__Policy_Type__c = "Personal Auto"` |
| Line of business — homeowners | `homeowners` | `VRNA__Policy_Type__c = "Homeowners"` |
| Line of business — life | `life` | `VRNA__Policy_Type__c = "Life"` |
| Line of business — commercial auto | `commercial_auto` | `VRNA__Policy_Type__c = "Business Automobile"` |
| Line of business — BOP | `bop` | `VRNA__Policy_Type__c = "BOP Liability"` |
| Line of business — general liability | `general_liability` | `VRNA__Policy_Type__c = "General Liability"` |
| Line of business — commercial property | `commercial_property` | `VRNA__Policy_Type__c = "Commercial Property"` |
| Line of business — workers compensation | `workers_compensation` | `VRNA__Policy_Type__c = "Worker's Compensation"` |
| Line of business — umbrella | `umbrella` | `VRNA__Policy_Type__c = "Commercial Umbrella"` |
| Line of business — trucker | `trucker` | `VRNA__Policy_Type__c = "Truckers"` |
| Department — personal | `personal` | `VRNA__Department__c = "Personal"` |
| Department — commercial | `commercial` | `VRNA__Department__c = "Commercial"` _or_ `"Trucking"` (any Trucking-stored record reads as `commercial`) |
| Department — benefits | `benefits` | `VRNA__Department__c = "Benefits"` |

A `lineOfBusiness` value that has no entry in the inverse map (e.g. a new
`VRNA__Policy_Type__c` picklist value not yet wired up) is emitted **as-is**
on the wire rather than being silently dropped. Treat that as a signal to
extend the map in `RI_PolicyApiService.LOB_TO_VRNA_TYPE`.

## Validation source of truth

- Forward map: `RI_PolicyApiService.LOB_TO_VRNA_TYPE` (LOB code → picklist label).
- Inverse map: `RI_PolicyApiService.VRNA_TYPE_TO_LOB` (built from the forward map on class load).
- Department matrix: `RI_PolicyApiService.DEPARTMENT_TO_LOBS`.
- Cross-field check: `RI_PolicyApiService.isLobAllowedForDepartment(department, lineOfBusiness)`, called from `RI_CapApiValidator.validatePolicy(...)`.

## Error examples

```jsonc
// homeowners under commercial
{
  "code": "VALIDATION_FAILED",
  "errors": [{
    "code": "INCONSISTENT_FIELDS",
    "message": "policies[0].lineOfBusiness=homeowners is not allowed under department=commercial (allowed: bop, commercial_auto, commercial_property, general_liability, umbrella, workers_compensation)",
    "fields": ["policies[0].lineOfBusiness", "policies[0].department"]
  }]
}

// unknown department
{
  "code": "VALIDATION_FAILED",
  "errors": [{
    "code": "INCONSISTENT_FIELDS",
    "message": "policies[0].department=enterprise is not a recognised department (expected one of: personal, commercial, trucking, benefits)",
    "fields": ["policies[0].department"]
  }]
}
```

## Adding a new LOB or department

1. Add the picklist value to `VRNA__Policy_Type__c` (or `VRNA__Department__c`) in Salesforce setup.
2. Add the LOB-code → picklist-label entry to `LOB_TO_VRNA_TYPE` in `RI_PolicyApiService.cls`. The inverse map rebuilds automatically.
3. Add the LOB code to the appropriate department's set in `DEPARTMENT_TO_LOBS` in the same file.
4. Extend the `enum` lists in `submission-api.yaml` (`Policy.lineOfBusiness`, `Policy.department`).
5. Update the matrix in this file and in the `Policy` schema description.
6. Add LOB-specific required-block rules to `RI_CapApiValidator.validateLobSpecific(...)` if applicable.

## Out of scope

- **Personal umbrella**: today `umbrella` is treated as commercial-only because the underlying picklist label is `Commercial Umbrella`. If a personal-umbrella product is introduced, add a distinct LOB (`personal_umbrella`) rather than allowing `umbrella` under both departments — the LOB code maps 1:1 to a picklist label.
- **Workers' compensation in personal**: by design, WC is commercial-only.
