# Salesforce Policy Type ↔ Wire Department reference

> Companion reference for [`department-lob-matrix.md`](./department-lob-matrix.md) and [`line-of-business-glossary.md`](./line-of-business-glossary.md).
>
> Full matrix of `VRNA__Policy_Type__c` picklist values, organised by **wire department**. The CAP REST API emits three wire departments: `personal`, `commercial`, and `benefits`. The SF picklist `VRNA__Department__c` also has a `Trucking` value, but the CAP wire never surfaces it (see the [read-side override](./department-lob-matrix.md#read-side-override)); records stored under Trucking are listed here under **Commercial** with an inline SF-storage note.

## Scope vs. the wire API

The CAP REST API exposes a curated subset of these picklist values via the `policy.lineOfBusiness` enum (see [`line-of-business-glossary.md`](./line-of-business-glossary.md)). Picklist values not in the curated set:

- **On read** — surface through `policy.lineOfBusiness` as the raw picklist label, not a snake_case wire code (`RI_PolicyReadDTO` falls through to `VRNA__Policy_Type__c` when the inverse map has no entry).
- **On write** — rejected by `POST /api/v2/cap` with a 400 because the wire enum doesn't include them.

To promote a Salesforce picklist value to a first-class wire code, follow the procedure in [`department-lob-matrix.md`](./department-lob-matrix.md#adding-a-new-lob-or-department).

## Multi-department picklist labels (on the wire)

Several picklist labels appear under more than one wire department even after Trucking is folded into Commercial — they're **polysemous** stored values where the same picklist string carries different business meaning depending on the parent policy's department.

| Picklist label | Wire department(s) |
|---|---|
| Accident | `benefits`, `commercial`, `personal` |
| Earthquake | `commercial`, `personal` |
| Excess Flood | `commercial`, `personal` |
| Excess Liability | `commercial`, `personal` |
| Flood | `commercial`, `personal` |
| Glass | `commercial`, `personal` |
| Installation / Builders Risk | `commercial`, `personal` |
| Life | `benefits`, `personal` |
| Roadside Assistance | `commercial`, `personal` |
| Surety | `commercial`, `personal` |
| Valuable Papers | `commercial`, `personal` |
| Wind Policies | `commercial`, `personal` |

> 📌 **Validator implication:** the current `RI_PolicyApiService.DEPARTMENT_TO_LOBS` map is single-department-per-wire-code. When the API promotes one of these polysemous labels, it must either (a) mint two distinct wire codes (e.g., `personal_surety` and `commercial_surety`), or (b) extend the matrix to allow the same code under multiple departments.

## Full matrix

### Personal (37)

| Picklist label | SF storage notes |
|---|---|
| Accident | Also surfaces under wire department(s): `benefits`, `commercial` |
| Animal Liability |  |
| Condominium |  |
| Dwelling Fire |  |
| Earthquake | Also surfaces under wire department(s): `commercial` |
| Excess Flood | Also surfaces under wire department(s): `commercial` |
| Excess Liability | Also surfaces under wire department(s): `commercial` |
| Fine Arts |  |
| Flood | Also surfaces under wire department(s): `commercial` |
| Glass | Also surfaces under wire department(s): `commercial` |
| Golf Cart |  |
| Home Protection |  |
| Homeowners |  |
| Hurricane |  |
| Identity Theft |  |
| Installation / Builders Risk | Also surfaces under wire department(s): `commercial` |
| Life | Also surfaces under wire department(s): `benefits` |
| Mobile Homeowners |  |
| Motorcycle |  |
| Personal & Premises Liability |  |
| Personal Auto |  |
| Personal Inland Marine |  |
| Personal Liability |  |
| Personal Package |  |
| Personal Umbrella |  |
| Pet Insurance |  |
| Recreational Vehicles |  |
| Renters |  |
| Roadside Assistance | Also surfaces under wire department(s): `commercial` |
| Scheduled Property |  |
| Small Farm/Ranch |  |
| Surety | Also surfaces under wire department(s): `commercial` |
| Travel |  |
| Valuable Papers | Also surfaces under wire department(s): `commercial` |
| Watercraft |  |
| Wind Policies | Also surfaces under wire department(s): `commercial` |
| Yacht |  |


### Commercial (90)

| Picklist label | SF storage notes |
|---|---|
| Accident | Also surfaces under wire department(s): `benefits`, `personal` |
| Accountants Professional |  |
| Agricultural Output Program |  |
| Agriculture Liability |  |
| Agriculture Package |  |
| Agriculture Property |  |
| Agriculture Scheduled & Unscheduled Personal Property |  |
| Architects Professional |  |
| Artisans |  |
| Aviation |  |
| BOP Liability |  |
| BOP Property |  |
| Boiler And Machinery |  |
| Business Automobile | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Business Owners |  |
| Church/Religious Organization |  |
| Commercial Articles |  |
| Commercial Cyber And Privacy Liability |  |
| Commercial Fire |  |
| Commercial Inland Marine |  |
| Commercial Output Program |  |
| Commercial Package | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Commercial Property |  |
| Commercial Umbrella |  |
| Computers |  |
| Consulting Agreement |  |
| Contingent Cargo | Stored as `VRNA__Department__c='Trucking'` in SF; projected as `commercial` on read |
| Contingent Liability | Stored as `VRNA__Department__c='Trucking'` in SF; projected as `commercial` on read |
| Contractor's Equipment Floater |  |
| Contractors Special Liability |  |
| Crime |  |
| Crop |  |
| Directors And Officers |  |
| Earthquake | Also surfaces under wire department(s): `personal` |
| Electronic Data Processing |  |
| Employers Liability |  |
| Employment Practices Liability |  |
| Equine Liability |  |
| Errors And Omissions |  |
| Excess Flood | Also surfaces under wire department(s): `personal` |
| Excess Liability | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read; Also surfaces under wire department(s): `personal` |
| Fiduciary |  |
| Flood | Also surfaces under wire department(s): `personal` |
| Garage And Dealers | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Garage Keepers Legal Liability | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| General Liability | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Glass | Also surfaces under wire department(s): `personal` |
| HR Consulting |  |
| Hospital Indemnity |  |
| Inland Marine |  |
| Installation / Builders Risk | Also surfaces under wire department(s): `personal` |
| Insurance Agents |  |
| Internet Liability |  |
| Joint Apprentice Training Committee |  |
| Kidnap and Ransom |  |
| Lawyers Professional |  |
| Liquor Liability |  |
| Livestock Mortality |  |
| Media Professional |  |
| Medical Professional Liability |  |
| Miscellaneous Professional Liability |  |
| Motor Carrier | Stored as `VRNA__Department__c='Trucking'` in SF; projected as `commercial` on read |
| Motor Truck Cargo | Stored as `VRNA__Department__c='Trucking'` in SF; projected as `commercial` on read |
| Municipal Fiduciary Liability |  |
| Non Profit Directors & Officers |  |
| Non-Trucking Liability | Stored as `VRNA__Department__c='Trucking'` in SF; projected as `commercial` on read |
| Occupational Accident | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Ocean Marine |  |
| Open Cargo |  |
| Owners & Contractors |  |
| Physical Damage | Stored as `VRNA__Department__c='Trucking'` in SF; projected as `commercial` on read |
| Physicians And Surgeons |  |
| Pollution Liability |  |
| Railroad Protective Liability |  |
| Roadside Assistance | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read; Also surfaces under wire department(s): `personal` |
| Signs |  |
| Social Media |  |
| Special Event |  |
| Special Multi-Peril |  |
| Stop-Loss |  |
| Surety | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read; Also surfaces under wire department(s): `personal` |
| Transportation | Stored as `VRNA__Department__c='Trucking'` in SF; projected as `commercial` on read |
| Truckers | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Trustee Fiduciary Liability |  |
| Union Liability |  |
| Unladen Liability | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Valuable Papers | Also surfaces under wire department(s): `personal` |
| Wind Policies | Also surfaces under wire department(s): `personal` |
| Worker's Compensation | Also stored as `VRNA__Department__c='Trucking'` in SF; projects as `commercial` on read |
| Workplace Violence |  |


### Benefits (38)

| Picklist label | SF storage notes |
|---|---|
| Accident | Also surfaces under wire department(s): `commercial`, `personal` |
| Accidental Death & Dismemberment |  |
| Annuity |  |
| COBRA |  |
| Cancer Policy |  |
| Critical Illness |  |
| Dental (for use with accounting download only - Std. 703) |  |
| FSA |  |
| Group Dental |  |
| Group Life |  |
| Group Medical |  |
| Group Vision |  |
| HRA |  |
| HSA |  |
| Health |  |
| Individual Dental |  |
| Individual Life |  |
| Individual Medical |  |
| Individual Retirement Account |  |
| Individual Short-Term Medical |  |
| Individual Vision |  |
| Life | Also surfaces under wire department(s): `personal` |
| Life & AD&D |  |
| Life Dependent |  |
| Long-Term Care |  |
| Long-Term Disability |  |
| Medicare Advantage |  |
| Medicare Part D |  |
| Medicare Supplement |  |
| Medigap |  |
| Mutual Fund |  |
| Organ Transplant |  |
| Retirement Plan |  |
| Self-Funded RX |  |
| Short-Term Disability |  |
| Tail Coverage |  |
| Term Life |  |
| Whole Life |  |


## Source

Imported from the agency-maintained `Policy Type based on Department` CSV (2026-05-28). This file should be regenerated whenever the picklist matrix changes in Salesforce setup.

The CSV's separate `Trucking` department rows are folded into **Commercial** here per the wire-side override; SF storage for those values continues to use `VRNA__Department__c='Trucking'` and is noted inline.

## See also

- [`department-lob-matrix.md`](./department-lob-matrix.md) — the wire-API subset that the validator enforces today, plus the read-side override.
- [`line-of-business-glossary.md`](./line-of-business-glossary.md) — plain-English LOB descriptions for the curated wire codes.
- `RI_PolicyApiService.LOB_TO_VRNA_TYPE` — wire code → picklist label map.
- `RI_PolicyApiService.DEPARTMENT_TO_LOBS` — wire dept → allowed wire LOBs.
