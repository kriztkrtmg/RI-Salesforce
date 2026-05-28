# Salesforce Policy Type ↔ Department reference

> Companion reference for [`department-lob-matrix.md`](./department-lob-matrix.md)
> and [`line-of-business-glossary.md`](./line-of-business-glossary.md).
>
> This document captures the **full Salesforce picklist matrix** of
> `VRNA__Policy_Type__c` values mapped to `VRNA__Department__c`. It is the
> authoritative storage matrix — every value listed here is a valid stored
> state in Salesforce, regardless of whether the CAP wire API exposes it as
> a dedicated `lineOfBusiness` code today.

## Scope vs. the wire API

The CAP REST API exposes a curated subset of these via the `lineOfBusiness`
enum (see [`line-of-business-glossary.md`](./line-of-business-glossary.md)).
Picklist values not in the curated set:

- **On read** — surface through `policy.lineOfBusiness` as the raw picklist
  label, not a snake_case wire code (`RI_PolicyReadDTO` falls through to
  `VRNA__Policy_Type__c` when the inverse map has no entry).
- **On write** — rejected by `POST /api/v2/cap` with a 400 because the
  wire enum doesn't include them.

To promote a Salesforce picklist value to a first-class wire code, follow
the procedure in [`department-lob-matrix.md`](./department-lob-matrix.md#adding-a-new-lob-or-department).

## Multi-department picklist labels

Several picklist labels appear under more than one department. These are
**polysemous** stored values — the same picklist string carries different
business meaning depending on the parent policy's department.

| Picklist label | Departments |
|---|---|
| Accident | Personal, Commercial, Benefits |
| Business Automobile | Commercial, Trucking |
| Commercial Package | Commercial, Trucking |
| Earthquake | Personal, Commercial |
| Excess Flood | Personal, Commercial |
| Excess Liability | Personal, Commercial, Trucking |
| Flood | Personal, Commercial |
| Garage And Dealers | Commercial, Trucking |
| Garage Keepers Legal Liability | Commercial, Trucking |
| General Liability | Commercial, Trucking |
| Glass | Personal, Commercial |
| Installation / Builders Risk | Personal, Commercial |
| Life | Personal, Benefits |
| Occupational Accident | Commercial, Trucking |
| Roadside Assistance | Personal, Commercial, Trucking |
| Surety | Personal, Commercial, Trucking |
| Truckers | Commercial, Trucking |
| Unladen Liability | Commercial, Trucking |
| Valuable Papers | Personal, Commercial |
| Wind Policies | Personal, Commercial |
| Worker's Compensation | Commercial, Trucking |

> 📌 **Validator implication:** the current `RI_PolicyApiService.DEPARTMENT_TO_LOBS`
> map is single-department-per-wire-code. The wire enum has not yet been
> extended to handle the many-to-many case. When the API promotes one of
> these polysemous labels, it must either (a) mint two distinct wire codes
> (e.g., `personal_surety` and `commercial_surety`), or (b) extend the
> matrix to allow the same code under multiple departments.

## Full matrix

### Personal (37)

| Picklist label |
|---|
| Accident |
| Animal Liability |
| Condominium |
| Dwelling Fire |
| Earthquake |
| Excess Flood |
| Excess Liability |
| Fine Arts |
| Flood |
| Glass |
| Golf Cart |
| Homeowners |
| Home Protection |
| Hurricane |
| Identity Theft |
| Installation / Builders Risk |
| Life |
| Mobile Homeowners |
| Motorcycle |
| Personal & Premises Liability |
| Personal Auto |
| Personal Inland Marine |
| Personal Liability |
| Personal Package |
| Personal Umbrella |
| Pet Insurance |
| Recreational Vehicles |
| Renters |
| Roadside Assistance |
| Scheduled Property |
| Small Farm/Ranch |
| Surety |
| Travel |
| Valuable Papers |
| Watercraft |
| Wind Policies |
| Yacht |

### Commercial (83)

| Picklist label |
|---|
| Accident |
| Accountants Professional |
| Agricultural Output Program |
| Agriculture Liability |
| Agriculture Package |
| Agriculture Property |
| Agriculture Scheduled & Unscheduled Personal Property |
| Architects Professional |
| Artisans |
| Aviation |
| Boiler And Machinery |
| BOP Liability |
| BOP Property |
| Business Automobile |
| Business Owners |
| Church/Religious Organization |
| Commercial Articles |
| Commercial Cyber And Privacy Liability |
| Commercial Fire |
| Commercial Inland Marine |
| Commercial Output Program |
| Commercial Package |
| Commercial Property |
| Commercial Umbrella |
| Computers |
| Consulting Agreement |
| Contractor's Equipment Floater |
| Contractors Special Liability |
| Crime |
| Crop |
| Directors And Officers |
| Earthquake |
| Electronic Data Processing |
| Employers Liability |
| Employment Practices Liability |
| Equine Liability |
| Errors And Omissions |
| Excess Flood |
| Excess Liability |
| Fiduciary |
| Flood |
| Garage And Dealers |
| Garage Keepers Legal Liability |
| General Liability |
| Glass |
| Hospital Indemnity |
| HR Consulting |
| Inland Marine |
| Installation / Builders Risk |
| Insurance Agents |
| Internet Liability |
| Joint Apprentice Training Committee |
| Kidnap and Ransom |
| Lawyers Professional |
| Liquor Liability |
| Livestock Mortality |
| Media Professional |
| Medical Professional Liability |
| Miscellaneous Professional Liability |
| Municipal Fiduciary Liability |
| Non Profit Directors & Officers |
| Occupational Accident |
| Ocean Marine |
| Open Cargo |
| Owners & Contractors |
| Physicians And Surgeons |
| Pollution Liability |
| Railroad Protective Liability |
| Roadside Assistance |
| Signs |
| Social Media |
| Special Event |
| Special Multi-Peril |
| Stop-Loss |
| Surety |
| Truckers |
| Trustee Fiduciary Liability |
| Union Liability |
| Unladen Liability |
| Valuable Papers |
| Wind Policies |
| Worker's Compensation |
| Workplace Violence |

### Trucking (19)

| Picklist label |
|---|
| Business Automobile |
| Commercial Package |
| Contingent Cargo |
| Contingent Liability |
| Excess Liability |
| Garage And Dealers |
| Garage Keepers Legal Liability |
| General Liability |
| Motor Carrier |
| Motor Truck Cargo |
| Non-Trucking Liability |
| Occupational Accident |
| Physical Damage |
| Roadside Assistance |
| Surety |
| Transportation |
| Truckers |
| Unladen Liability |
| Worker's Compensation |

### Benefits (38)

| Picklist label |
|---|
| Accident |
| Accidental Death & Dismemberment |
| Annuity |
| Cancer Policy |
| COBRA |
| Critical Illness |
| Dental (for use with accounting download only - Std. 703) |
| FSA |
| Group Dental |
| Group Life |
| Group Medical |
| Group Vision |
| Health |
| HRA |
| HSA |
| Individual Dental |
| Individual Life |
| Individual Medical |
| Individual Retirement Account |
| Individual Short-Term Medical |
| Individual Vision |
| Life |
| Life & AD&D |
| Life Dependent |
| Long-Term Care |
| Long-Term Disability |
| Medicare Advantage |
| Medicare Part D |
| Medicare Supplement |
| Medigap |
| Mutual Fund |
| Organ Transplant |
| Retirement Plan |
| Self-Funded RX |
| Short-Term Disability |
| Tail Coverage |
| Term Life |
| Whole Life |

## Source

Imported from the agency-maintained `Policy Type based on Department` CSV
(2026-05-28). This file should be regenerated whenever the picklist matrix
changes in Salesforce setup.

## See also

- [`department-lob-matrix.md`](./department-lob-matrix.md) — the wire-API
  subset that the validator enforces today.
- [`line-of-business-glossary.md`](./line-of-business-glossary.md) — plain-
  English LOB descriptions for the curated wire codes.
- `RI_PolicyApiService.LOB_TO_VRNA_TYPE` — wire code → picklist label map.
- `RI_PolicyApiService.DEPARTMENT_TO_LOBS` — wire dept → allowed wire LOBs.
