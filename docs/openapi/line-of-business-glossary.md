# CAP — Line of Business glossary

> Companion reference for [`submission-api.yaml`](./submission-api.yaml) and [`department-lob-matrix.md`](./department-lob-matrix.md).
> Plain-English definitions of every `policy.lineOfBusiness` wire code the CAP REST API accepts, plus the common industry shortcuts callers may see in tickets, emails, or carrier docs.
>
> **ARIA-as-Brain context:** these LOB codes are the canonical product axis
> for the W-02 renewal agent's per-LOB scoring rules and the state × LOB
> threshold matrix (BRD-W02 §7.3, §8.2). They surface directly on `/cap/*`
> reads.

Each row lists:

- **Wire code** — the exact value to send in `policy.lineOfBusiness` (snake_case, lowercase).
- **Industry shortcut(s)** — abbreviations commonly used by carriers and brokers.
- **Full name** — what the code stands for.
- **SF picklist label** — the underlying `VRNA__Policy_Type__c` value (what's stored in Salesforce).
- **Department** — segment the LOB belongs to (see [the matrix](./department-lob-matrix.md)).
- **What it covers** — one-line plain-English description.

---

## Personal lines

### `personal_auto`

| | |
|---|---|
| **Wire code** | `personal_auto` |
| **Industry shortcut(s)** | PA, PAP (Personal Auto Policy), PPA (Private Passenger Auto) |
| **Full name** | Personal Auto |
| **SF picklist label** | `Personal Auto` |
| **Department** | `personal` |
| **Covers** | Privately-owned vehicles driven for personal use (commute, errands, pleasure). Liability, collision, comprehensive, UM/UIM, medical payments, PIP. |

### `homeowners`

| | |
|---|---|
| **Wire code** | `homeowners` |
| **Industry shortcut(s)** | HO, HO-3, HO-5, HO-6 (forms) |
| **Full name** | Homeowners Insurance |
| **SF picklist label** | `Homeowners` |
| **Department** | `personal` |
| **Covers** | Owner-occupied dwellings — structure, personal property, liability, additional living expenses. Form variants distinguish single-family (HO-3/HO-5) vs. condo (HO-6). |

---

## Benefits

### `life`

| | |
|---|---|
| **Wire code** | `life` |
| **Industry shortcut(s)** | LI, term, perm |
| **Full name** | Life Insurance |
| **SF picklist label** | `Life` |
| **Department** | `benefits` |
| **Covers** | Death-benefit payout to beneficiaries. Terms vary: `10_years`–`30_years` for term policies; `whole`, `universal`, `variable` for permanent policies. Requires `beneficiaries` (sum to 100%). The insured is carried under `contacts[]` with `role: "primary_insured"`. |

---

## Commercial lines

### `commercial_auto`

| | |
|---|---|
| **Wire code** | `commercial_auto` |
| **Industry shortcut(s)** | CA, BAP (Business Auto Policy) |
| **Full name** | Commercial Auto |
| **SF picklist label** | `Business Automobile` |
| **Department** | `commercial` |
| **Covers** | Vehicles owned, leased, or used in a business — service vans, delivery trucks, fleet cars. Same coverage families as personal auto, but with business-use rating and higher liability limits. |

### `bop`

| | |
|---|---|
| **Wire code** | `bop` |
| **Industry shortcut(s)** | BOP |
| **Full name** | Business Owners Policy |
| **SF picklist label** | `BOP Liability` |
| **Department** | `commercial` |
| **Covers** | Bundled property + general liability + business interruption for small/mid-sized businesses. Built for low-risk operations (offices, retail, light service). Higher-hazard accounts need a separate GL / commercial-property pair. |

### `general_liability`

| | |
|---|---|
| **Wire code** | `general_liability` |
| **Industry shortcut(s)** | GL, CGL (Commercial General Liability) |
| **Full name** | General Liability |
| **SF picklist label** | `General Liability` |
| **Department** | `commercial` |
| **Covers** | Third-party bodily-injury and property-damage claims arising from business operations, products, or premises. Standalone when BOP doesn't fit (higher hazard, larger account). |

### `commercial_property`

| | |
|---|---|
| **Wire code** | `commercial_property` |
| **Industry shortcut(s)** | CP, Property |
| **Full name** | Commercial Property |
| **SF picklist label** | `Commercial Property` |
| **Department** | `commercial` |
| **Covers** | Business-owned buildings and contents — fire, theft, vandalism, wind, etc. Companion to GL when not packaged as BOP. Requires `locations[]` (≥1 primary). |

### `workers_compensation`

| | |
|---|---|
| **Wire code** | `workers_compensation` |
| **Industry shortcut(s)** | WC, WorkComp, Comp |
| **Full name** | Workers' Compensation |
| **SF picklist label** | `Worker's Compensation` |
| **Department** | `commercial` |
| **Covers** | Statutorily-required coverage for employee work-related injury or illness — medical costs, lost wages, disability, death benefits. Rated by NCCI class code + payroll. |

### `umbrella`

| | |
|---|---|
| **Wire code** | `umbrella` |
| **Industry shortcut(s)** | UMB, Excess |
| **Full name** | Commercial Umbrella |
| **SF picklist label** | `Commercial Umbrella` |
| **Department** | `commercial` |
| **Covers** | Excess liability layered over one or more underlying policies (GL, commercial auto, employer's liability). Drops down when underlying limits exhaust. No CAP intake block — underlying-policy schedule data is provided to the rater downstream, not at intake. |

> ⚠️ **Personal umbrella** is not yet wired. The current `umbrella` code maps to the `Commercial Umbrella` picklist label and is commercial-department only. If a personal umbrella product is added, mint a distinct code (`personal_umbrella`) rather than overloading.

---

## Trucking lines

### `trucker`

| | |
|---|---|
| **Wire code** | `trucker` |
| **Industry shortcut(s)** | Truckers, Motor Carrier, MC |
| **Full name** | Truckers |
| **SF picklist label** | `Truckers` |
| **Department** | `trucking` (storage); GET responses emit `commercial` for wire compatibility — see [the matrix](./department-lob-matrix.md#read-side-override). |
| **Covers** | Long-haul / for-hire motor carrier exposure — auto liability, physical damage, motor truck cargo, non-trucking liability. Requires `drivers` (with CDL `licenseClass`) and `vehicles` (with `gvwr` + `vehicleClass`). Operational data (DOT #, MC #, operation type, radius, mileage, power units, hazmat certification, etc.) lives on `business`. |

---

## Quick-lookup table

| Wire code | Industry shortcut | Department | Required LOB block |
|---|---|---|---|
| `personal_auto` | PA / PAP / PPA | `personal` | `drivers[]`, `vehicles[]` |
| `homeowners` | HO | `personal` | `property` (mortgagee nests as `property.mortgagee`) |
| `life` | LI | `benefits` | `beneficiaries[]` (primary insured carried via `contacts[]`) |
| `commercial_auto` | CA / BAP | `commercial` | `drivers[]`, `vehicles[]` |
| `bop` | BOP | `commercial` | `locations[]` |
| `general_liability` | GL / CGL | `commercial` | (no LOB block; co-insureds via `additionalInsureds[]`) |
| `commercial_property` | CP | `commercial` | `locations[]` |
| `workers_compensation` | WC | `commercial` | (no LOB block; class codes via `classificationCodes[]`) |
| `umbrella` | UMB / Excess | `commercial` | (no LOB block) |
| `trucker` | Truckers / MC | `trucking` (stored), `commercial` (on read) | `drivers[]`, `vehicles[]` (trucking ops fields on `business`) |

## See also

- [`department-lob-matrix.md`](./department-lob-matrix.md) — which LOBs are allowed under which `department`, plus the trucker→commercial read-side override.
- [`policy-type-department-matrix.md`](./policy-type-department-matrix.md) — full Salesforce picklist↔department reference (every `VRNA__Policy_Type__c` value, not just the subset the wire API exposes today).
- `submission-api.yaml` — full schema, enums, and conditional-required rules per LOB block.
- `RI_PolicyApiService.LOB_TO_VRNA_TYPE` — code → picklist label (source of truth for the wire/SF mapping).
