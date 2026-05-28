# CAP — Line of Business glossary

> Companion reference for [`submission-api.yaml`](./submission-api.yaml) and [`department-lob-matrix.md`](./department-lob-matrix.md).
> Definitions and storage facts for every `VRNA__Policy_Type__c` picklist value, organised by department.
>
> **ARIA-as-Brain context:** these LOB codes are the canonical product axis
> for the W-02 renewal agent's per-LOB scoring rules and the state × LOB
> threshold matrix (BRD-W02 §7.3, §8.2). They surface directly on `/cap/*`
> reads.

This file has two kinds of entries, per department:

1. **Curated wire codes** (`### \`wire_code\``) — picklist values exposed via `policy.lineOfBusiness` on the CAP REST API. Carry a full block: wire code, industry shortcut(s), full name, SF picklist label, department, plain-English coverage.
2. **Stored-only picklist values** (`#### Label`) — valid stored states in Salesforce that don't have a wire code yet. Skeleton block carries only the picklist label, department, and (where applicable) the other departments the same label appears under. Coverage description is marked `_TBD_` until the value is promoted to a wire code.

Curated-block fields:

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

### Additional `personal` picklist values *(stored only — no wire code yet)*

These `VRNA__Policy_Type__c` values are valid stored states in this department but are not yet exposed as `policy.lineOfBusiness` wire codes. To promote one, follow the procedure in [`department-lob-matrix.md`](./department-lob-matrix.md#adding-a-new-lob-or-department).

#### Accident

| | |
|---|---|
| **SF picklist label** | `Accident` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `benefits`, `commercial` |
| **Covers** | _TBD_ |
#### Animal Liability

| | |
|---|---|
| **SF picklist label** | `Animal Liability` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Condominium

| | |
|---|---|
| **SF picklist label** | `Condominium` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Dwelling Fire

| | |
|---|---|
| **SF picklist label** | `Dwelling Fire` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Earthquake

| | |
|---|---|
| **SF picklist label** | `Earthquake` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Excess Flood

| | |
|---|---|
| **SF picklist label** | `Excess Flood` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Excess Liability

| | |
|---|---|
| **SF picklist label** | `Excess Liability` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial`, `trucking` |
| **Covers** | _TBD_ |
#### Fine Arts

| | |
|---|---|
| **SF picklist label** | `Fine Arts` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Flood

| | |
|---|---|
| **SF picklist label** | `Flood` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Glass

| | |
|---|---|
| **SF picklist label** | `Glass` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Golf Cart

| | |
|---|---|
| **SF picklist label** | `Golf Cart` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Home Protection

| | |
|---|---|
| **SF picklist label** | `Home Protection` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Hurricane

| | |
|---|---|
| **SF picklist label** | `Hurricane` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Identity Theft

| | |
|---|---|
| **SF picklist label** | `Identity Theft` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Installation / Builders Risk

| | |
|---|---|
| **SF picklist label** | `Installation / Builders Risk` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Life

| | |
|---|---|
| **SF picklist label** | `Life` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `benefits` |
| **Covers** | _TBD_ |
#### Mobile Homeowners

| | |
|---|---|
| **SF picklist label** | `Mobile Homeowners` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Motorcycle

| | |
|---|---|
| **SF picklist label** | `Motorcycle` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Personal & Premises Liability

| | |
|---|---|
| **SF picklist label** | `Personal & Premises Liability` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Personal Inland Marine

| | |
|---|---|
| **SF picklist label** | `Personal Inland Marine` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Personal Liability

| | |
|---|---|
| **SF picklist label** | `Personal Liability` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Personal Package

| | |
|---|---|
| **SF picklist label** | `Personal Package` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Personal Umbrella

| | |
|---|---|
| **SF picklist label** | `Personal Umbrella` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Pet Insurance

| | |
|---|---|
| **SF picklist label** | `Pet Insurance` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Recreational Vehicles

| | |
|---|---|
| **SF picklist label** | `Recreational Vehicles` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Renters

| | |
|---|---|
| **SF picklist label** | `Renters` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Roadside Assistance

| | |
|---|---|
| **SF picklist label** | `Roadside Assistance` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial`, `trucking` |
| **Covers** | _TBD_ |
#### Scheduled Property

| | |
|---|---|
| **SF picklist label** | `Scheduled Property` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Small Farm/Ranch

| | |
|---|---|
| **SF picklist label** | `Small Farm/Ranch` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Surety

| | |
|---|---|
| **SF picklist label** | `Surety` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial`, `trucking` |
| **Covers** | _TBD_ |
#### Travel

| | |
|---|---|
| **SF picklist label** | `Travel` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Valuable Papers

| | |
|---|---|
| **SF picklist label** | `Valuable Papers` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Watercraft

| | |
|---|---|
| **SF picklist label** | `Watercraft` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Wind Policies

| | |
|---|---|
| **SF picklist label** | `Wind Policies` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Yacht

| | |
|---|---|
| **SF picklist label** | `Yacht` |
| **Department** | `personal` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |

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

### Additional `benefits` picklist values *(stored only — no wire code yet)*

These `VRNA__Policy_Type__c` values are valid stored states in this department but are not yet exposed as `policy.lineOfBusiness` wire codes. To promote one, follow the procedure in [`department-lob-matrix.md`](./department-lob-matrix.md#adding-a-new-lob-or-department).

#### Accident

| | |
|---|---|
| **SF picklist label** | `Accident` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial`, `personal` |
| **Covers** | _TBD_ |
#### Accidental Death & Dismemberment

| | |
|---|---|
| **SF picklist label** | `Accidental Death & Dismemberment` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Annuity

| | |
|---|---|
| **SF picklist label** | `Annuity` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### COBRA

| | |
|---|---|
| **SF picklist label** | `COBRA` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Cancer Policy

| | |
|---|---|
| **SF picklist label** | `Cancer Policy` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Critical Illness

| | |
|---|---|
| **SF picklist label** | `Critical Illness` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Dental (for use with accounting download only - Std. 703)

| | |
|---|---|
| **SF picklist label** | `Dental (for use with accounting download only - Std. 703)` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### FSA

| | |
|---|---|
| **SF picklist label** | `FSA` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Group Dental

| | |
|---|---|
| **SF picklist label** | `Group Dental` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Group Life

| | |
|---|---|
| **SF picklist label** | `Group Life` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Group Medical

| | |
|---|---|
| **SF picklist label** | `Group Medical` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Group Vision

| | |
|---|---|
| **SF picklist label** | `Group Vision` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### HRA

| | |
|---|---|
| **SF picklist label** | `HRA` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### HSA

| | |
|---|---|
| **SF picklist label** | `HSA` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Health

| | |
|---|---|
| **SF picklist label** | `Health` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Individual Dental

| | |
|---|---|
| **SF picklist label** | `Individual Dental` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Individual Life

| | |
|---|---|
| **SF picklist label** | `Individual Life` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Individual Medical

| | |
|---|---|
| **SF picklist label** | `Individual Medical` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Individual Retirement Account

| | |
|---|---|
| **SF picklist label** | `Individual Retirement Account` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Individual Short-Term Medical

| | |
|---|---|
| **SF picklist label** | `Individual Short-Term Medical` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Individual Vision

| | |
|---|---|
| **SF picklist label** | `Individual Vision` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Life & AD&D

| | |
|---|---|
| **SF picklist label** | `Life & AD&D` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Life Dependent

| | |
|---|---|
| **SF picklist label** | `Life Dependent` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Long-Term Care

| | |
|---|---|
| **SF picklist label** | `Long-Term Care` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Long-Term Disability

| | |
|---|---|
| **SF picklist label** | `Long-Term Disability` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Medicare Advantage

| | |
|---|---|
| **SF picklist label** | `Medicare Advantage` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Medicare Part D

| | |
|---|---|
| **SF picklist label** | `Medicare Part D` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Medicare Supplement

| | |
|---|---|
| **SF picklist label** | `Medicare Supplement` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Medigap

| | |
|---|---|
| **SF picklist label** | `Medigap` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Mutual Fund

| | |
|---|---|
| **SF picklist label** | `Mutual Fund` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Organ Transplant

| | |
|---|---|
| **SF picklist label** | `Organ Transplant` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Retirement Plan

| | |
|---|---|
| **SF picklist label** | `Retirement Plan` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Self-Funded RX

| | |
|---|---|
| **SF picklist label** | `Self-Funded RX` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Short-Term Disability

| | |
|---|---|
| **SF picklist label** | `Short-Term Disability` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Tail Coverage

| | |
|---|---|
| **SF picklist label** | `Tail Coverage` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Term Life

| | |
|---|---|
| **SF picklist label** | `Term Life` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Whole Life

| | |
|---|---|
| **SF picklist label** | `Whole Life` |
| **Department** | `benefits` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |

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

### Additional `commercial` picklist values *(stored only — no wire code yet)*

These `VRNA__Policy_Type__c` values are valid stored states in this department but are not yet exposed as `policy.lineOfBusiness` wire codes. To promote one, follow the procedure in [`department-lob-matrix.md`](./department-lob-matrix.md#adding-a-new-lob-or-department).

#### Accident

| | |
|---|---|
| **SF picklist label** | `Accident` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `benefits`, `personal` |
| **Covers** | _TBD_ |
#### Accountants Professional

| | |
|---|---|
| **SF picklist label** | `Accountants Professional` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Agricultural Output Program

| | |
|---|---|
| **SF picklist label** | `Agricultural Output Program` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Agriculture Liability

| | |
|---|---|
| **SF picklist label** | `Agriculture Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Agriculture Package

| | |
|---|---|
| **SF picklist label** | `Agriculture Package` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Agriculture Property

| | |
|---|---|
| **SF picklist label** | `Agriculture Property` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Agriculture Scheduled & Unscheduled Personal Property

| | |
|---|---|
| **SF picklist label** | `Agriculture Scheduled & Unscheduled Personal Property` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Architects Professional

| | |
|---|---|
| **SF picklist label** | `Architects Professional` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Artisans

| | |
|---|---|
| **SF picklist label** | `Artisans` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Aviation

| | |
|---|---|
| **SF picklist label** | `Aviation` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### BOP Property

| | |
|---|---|
| **SF picklist label** | `BOP Property` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Boiler And Machinery

| | |
|---|---|
| **SF picklist label** | `Boiler And Machinery` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Business Owners

| | |
|---|---|
| **SF picklist label** | `Business Owners` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Church/Religious Organization

| | |
|---|---|
| **SF picklist label** | `Church/Religious Organization` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Commercial Articles

| | |
|---|---|
| **SF picklist label** | `Commercial Articles` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Commercial Cyber And Privacy Liability

| | |
|---|---|
| **SF picklist label** | `Commercial Cyber And Privacy Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Commercial Fire

| | |
|---|---|
| **SF picklist label** | `Commercial Fire` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Commercial Inland Marine

| | |
|---|---|
| **SF picklist label** | `Commercial Inland Marine` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Commercial Output Program

| | |
|---|---|
| **SF picklist label** | `Commercial Output Program` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Commercial Package

| | |
|---|---|
| **SF picklist label** | `Commercial Package` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `trucking` |
| **Covers** | _TBD_ |
#### Computers

| | |
|---|---|
| **SF picklist label** | `Computers` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Consulting Agreement

| | |
|---|---|
| **SF picklist label** | `Consulting Agreement` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Contractor's Equipment Floater

| | |
|---|---|
| **SF picklist label** | `Contractor's Equipment Floater` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Contractors Special Liability

| | |
|---|---|
| **SF picklist label** | `Contractors Special Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Crime

| | |
|---|---|
| **SF picklist label** | `Crime` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Crop

| | |
|---|---|
| **SF picklist label** | `Crop` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Directors And Officers

| | |
|---|---|
| **SF picklist label** | `Directors And Officers` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Earthquake

| | |
|---|---|
| **SF picklist label** | `Earthquake` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal` |
| **Covers** | _TBD_ |
#### Electronic Data Processing

| | |
|---|---|
| **SF picklist label** | `Electronic Data Processing` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Employers Liability

| | |
|---|---|
| **SF picklist label** | `Employers Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Employment Practices Liability

| | |
|---|---|
| **SF picklist label** | `Employment Practices Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Equine Liability

| | |
|---|---|
| **SF picklist label** | `Equine Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Errors And Omissions

| | |
|---|---|
| **SF picklist label** | `Errors And Omissions` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Excess Flood

| | |
|---|---|
| **SF picklist label** | `Excess Flood` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal` |
| **Covers** | _TBD_ |
#### Excess Liability

| | |
|---|---|
| **SF picklist label** | `Excess Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal`, `trucking` |
| **Covers** | _TBD_ |
#### Fiduciary

| | |
|---|---|
| **SF picklist label** | `Fiduciary` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Flood

| | |
|---|---|
| **SF picklist label** | `Flood` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal` |
| **Covers** | _TBD_ |
#### Garage And Dealers

| | |
|---|---|
| **SF picklist label** | `Garage And Dealers` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `trucking` |
| **Covers** | _TBD_ |
#### Garage Keepers Legal Liability

| | |
|---|---|
| **SF picklist label** | `Garage Keepers Legal Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `trucking` |
| **Covers** | _TBD_ |
#### Glass

| | |
|---|---|
| **SF picklist label** | `Glass` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal` |
| **Covers** | _TBD_ |
#### HR Consulting

| | |
|---|---|
| **SF picklist label** | `HR Consulting` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Hospital Indemnity

| | |
|---|---|
| **SF picklist label** | `Hospital Indemnity` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Inland Marine

| | |
|---|---|
| **SF picklist label** | `Inland Marine` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Installation / Builders Risk

| | |
|---|---|
| **SF picklist label** | `Installation / Builders Risk` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal` |
| **Covers** | _TBD_ |
#### Insurance Agents

| | |
|---|---|
| **SF picklist label** | `Insurance Agents` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Internet Liability

| | |
|---|---|
| **SF picklist label** | `Internet Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Joint Apprentice Training Committee

| | |
|---|---|
| **SF picklist label** | `Joint Apprentice Training Committee` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Kidnap and Ransom

| | |
|---|---|
| **SF picklist label** | `Kidnap and Ransom` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Lawyers Professional

| | |
|---|---|
| **SF picklist label** | `Lawyers Professional` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Liquor Liability

| | |
|---|---|
| **SF picklist label** | `Liquor Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Livestock Mortality

| | |
|---|---|
| **SF picklist label** | `Livestock Mortality` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Media Professional

| | |
|---|---|
| **SF picklist label** | `Media Professional` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Medical Professional Liability

| | |
|---|---|
| **SF picklist label** | `Medical Professional Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Miscellaneous Professional Liability

| | |
|---|---|
| **SF picklist label** | `Miscellaneous Professional Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Municipal Fiduciary Liability

| | |
|---|---|
| **SF picklist label** | `Municipal Fiduciary Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Non Profit Directors & Officers

| | |
|---|---|
| **SF picklist label** | `Non Profit Directors & Officers` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Occupational Accident

| | |
|---|---|
| **SF picklist label** | `Occupational Accident` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `trucking` |
| **Covers** | _TBD_ |
#### Ocean Marine

| | |
|---|---|
| **SF picklist label** | `Ocean Marine` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Open Cargo

| | |
|---|---|
| **SF picklist label** | `Open Cargo` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Owners & Contractors

| | |
|---|---|
| **SF picklist label** | `Owners & Contractors` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Physicians And Surgeons

| | |
|---|---|
| **SF picklist label** | `Physicians And Surgeons` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Pollution Liability

| | |
|---|---|
| **SF picklist label** | `Pollution Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Railroad Protective Liability

| | |
|---|---|
| **SF picklist label** | `Railroad Protective Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Roadside Assistance

| | |
|---|---|
| **SF picklist label** | `Roadside Assistance` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal`, `trucking` |
| **Covers** | _TBD_ |
#### Signs

| | |
|---|---|
| **SF picklist label** | `Signs` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Social Media

| | |
|---|---|
| **SF picklist label** | `Social Media` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Special Event

| | |
|---|---|
| **SF picklist label** | `Special Event` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Special Multi-Peril

| | |
|---|---|
| **SF picklist label** | `Special Multi-Peril` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Stop-Loss

| | |
|---|---|
| **SF picklist label** | `Stop-Loss` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Surety

| | |
|---|---|
| **SF picklist label** | `Surety` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal`, `trucking` |
| **Covers** | _TBD_ |
#### Truckers

| | |
|---|---|
| **SF picklist label** | `Truckers` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `trucking` |
| **Covers** | _TBD_ |
#### Trustee Fiduciary Liability

| | |
|---|---|
| **SF picklist label** | `Trustee Fiduciary Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Union Liability

| | |
|---|---|
| **SF picklist label** | `Union Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Unladen Liability

| | |
|---|---|
| **SF picklist label** | `Unladen Liability` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `trucking` |
| **Covers** | _TBD_ |
#### Valuable Papers

| | |
|---|---|
| **SF picklist label** | `Valuable Papers` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal` |
| **Covers** | _TBD_ |
#### Wind Policies

| | |
|---|---|
| **SF picklist label** | `Wind Policies` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `personal` |
| **Covers** | _TBD_ |
#### Workplace Violence

| | |
|---|---|
| **SF picklist label** | `Workplace Violence` |
| **Department** | `commercial` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |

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

### Additional `trucking` picklist values *(stored only — no wire code yet)*

These `VRNA__Policy_Type__c` values are valid stored states in this department but are not yet exposed as `policy.lineOfBusiness` wire codes. To promote one, follow the procedure in [`department-lob-matrix.md`](./department-lob-matrix.md#adding-a-new-lob-or-department).

#### Business Automobile

| | |
|---|---|
| **SF picklist label** | `Business Automobile` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Commercial Package

| | |
|---|---|
| **SF picklist label** | `Commercial Package` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Contingent Cargo

| | |
|---|---|
| **SF picklist label** | `Contingent Cargo` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Contingent Liability

| | |
|---|---|
| **SF picklist label** | `Contingent Liability` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Excess Liability

| | |
|---|---|
| **SF picklist label** | `Excess Liability` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial`, `personal` |
| **Covers** | _TBD_ |
#### Garage And Dealers

| | |
|---|---|
| **SF picklist label** | `Garage And Dealers` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Garage Keepers Legal Liability

| | |
|---|---|
| **SF picklist label** | `Garage Keepers Legal Liability` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### General Liability

| | |
|---|---|
| **SF picklist label** | `General Liability` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Motor Carrier

| | |
|---|---|
| **SF picklist label** | `Motor Carrier` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Motor Truck Cargo

| | |
|---|---|
| **SF picklist label** | `Motor Truck Cargo` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Non-Trucking Liability

| | |
|---|---|
| **SF picklist label** | `Non-Trucking Liability` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Occupational Accident

| | |
|---|---|
| **SF picklist label** | `Occupational Accident` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Physical Damage

| | |
|---|---|
| **SF picklist label** | `Physical Damage` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Roadside Assistance

| | |
|---|---|
| **SF picklist label** | `Roadside Assistance` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial`, `personal` |
| **Covers** | _TBD_ |
#### Surety

| | |
|---|---|
| **SF picklist label** | `Surety` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial`, `personal` |
| **Covers** | _TBD_ |
#### Transportation

| | |
|---|---|
| **SF picklist label** | `Transportation` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Covers** | _TBD_ |
#### Unladen Liability

| | |
|---|---|
| **SF picklist label** | `Unladen Liability` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |
#### Worker's Compensation

| | |
|---|---|
| **SF picklist label** | `Worker's Compensation` |
| **Department** | `trucking` |
| **Wire code** | — (not yet exposed) |
| **Also stored under** | `commercial` |
| **Covers** | _TBD_ |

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
