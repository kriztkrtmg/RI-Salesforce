# CAP API v2 — Picklist Reference

**Endpoint:** `POST /services/apexrest/api/v2/cap`
**Generated:** 2026-05-27

> **Note:** The validator and department → LOB matrix use `trucker` as the canonical wire code. The OpenAPI enum at `submission-api.yaml:2195` still lists `trucking` (stale; tracked for follow-up). Send `trucker` going forward.

---

## SubmissionMeta (`submission`)

| Field | Allowed values |
| --- | --- |
| `source` | Free-form string (schema v2). No enum enforced. |
| `channel` | Free-form string (schema v2). Defaults to `"API"`. |

## Account (`account`)

| Field | Allowed values |
| --- | --- |
| `type` | `individual`, `commercial` |

## Business (`business`) — required when `account.type = commercial`

| Field | Allowed values |
| --- | --- |
| `entityType` | `llc`, `corporation`, `sole_proprietor`, `partnership`, `non_profit` |

## Contact (`contacts[]`)

| Field | Allowed values |
| --- | --- |
| `role` | `primary_insured`, `spouse`, `dependent`, `other`, `business_owner`, `officer`, `employee`, `authorized_representative` |

## Policy — Core LOB / Lifecycle (`policies[]`)

| Field | Allowed values |
| --- | --- |
| `lineOfBusiness` | `personal_auto`, `homeowners`, `life`, `commercial_auto`, `bop`, `general_liability`, `commercial_property`, `workers_compensation`, `umbrella`, `trucker` |
| `department` | `personal`, `commercial`, `benefits` |
| `term` | `12_months`, `6_months`, `10_years`, `15_years`, `20_years`, `30_years`, `whole`, `universal`, `variable` |

## Department → LOB Matrix (validator-enforced)

| Department | Allowed LOBs |
| --- | --- |
| `personal` | `personal_auto`, `homeowners` |
| `commercial` | `commercial_auto`, `bop`, `general_liability`, `commercial_property`, `workers_compensation`, `umbrella` |
| `trucking` | `trucker` |
| `benefits` | `life` |

## Policy — `recordType` (DeveloperName)

| Field | Allowed values |
| --- | --- |
| `recordType` | `Prospective_PL_LOB`, `Prospective_P_C_LOB`, `Prospective_Basic_Benefits` |
| _(default)_ | Server picks a default by `department` + `lineOfBusiness` when omitted. |

## Policy — Read-only enumerations (GET only)

| Field | Allowed values |
| --- | --- |
| `agentOfRecord` | `N/A`, `Mid-Term AOR`, `Renewal AOR` |
| `customerTier` | `Diamond`, `Platinum`, `Gold`, `Silver` |
| `policyTag` | `Cross_Sell`, `Win_Back`, `Anchor` |

## Premium / Billing

| Field | Allowed values |
| --- | --- |
| `premium.currency` | ISO 4217 code (e.g., `USD`, `CAD`, `EUR`) |
| `billing.frequency` | `monthly`, `quarterly`, `semi_annual`, `annual` |
| `billing.type` | `direct_bill`, `agency_bill` |
| `billing.paymentMethod` | `ach_eft`, `credit_card`, `check`, `mortgagee_pay` |

## Driver (`policies[].drivers[]`)

| Field | Allowed values |
| --- | --- |
| `licenseClass` | `A`, `B`, `C` (CDL — required for `trucker`) |
| `relationship` | `insured`, `spouse`, `dependent`, `other`, `owner`, `employee`, `subcontractor` |
| `mvrStatus` | `clean`, `minor_violations`, `major_violations` |

## Vehicle (`policies[].vehicles[]`)

| Field | Allowed values |
| --- | --- |
| `usage` | `pleasure`, `commute`, `business`, `commercial`, `service`, `delivery` |
| `ownershipType` | `owned`, `financed`, `leased` |
| `vehicleType` | `private_passenger`, `semi_truck`, `box_truck`, `van`, `pickup`, `trailer`, `flatbed`, `tanker`, `refrigerated`, `dump`, `tow` |
| `vehicleClass` | `class_1`, `class_2`, `class_3`, `class_4`, `class_5`, `class_6`, `class_7`, `class_8` (required for `trucker`) |
| `radiusOfOperation` | `local`, `intermediate`, `long_haul` |

## Property (`policies[].property`) — Homeowners

| Field | Allowed values |
| --- | --- |
| `dwellingType` | `single_family`, `condo`, `townhouse`, `mobile_home` |
| `occupancy` | `owner_occupied`, `tenant`, `seasonal` |
| `use` | `primary`, `secondary`, `seasonal` |
| `constructionType` | `frame`, `masonry`, `mixed` |
| `basement.type` | `finished`, `unfinished` |

## Location (`policies[].locations[]`) — BOP / Commercial Property

| Field | Allowed values |
| --- | --- |
| `buildingOwnership` | `owned`, `leased` |
| `constructionType` | `frame`, `masonry`, `mixed`, `fire_resistive` |
| `occupancyType` | `office`, `retail`, `warehouse`, `manufacturing`, `restaurant` |

## LifeInsured (`policies[].lifeInsured`) — Life

| Field | Allowed values |
| --- | --- |
| `healthClass` | `preferred_plus`, `preferred`, `standard_plus`, `standard`, `substandard` |

## Beneficiary (`policies[].beneficiaries[]`) — Life

| Field | Allowed values |
| --- | --- |
| `relationship` | `spouse`, `child`, `parent`, `sibling`, `trust`, `estate`, `other` |
| `type` | `primary`, `contingent` |

## TruckingOperations (`policies[].truckingOperations`)

| Field | Allowed values |
| --- | --- |
| `operationType` | `for_hire`, `private_carrier`, `both` |
| `radiusOfOperation` | `local`, `intermediate`, `long_haul` |

## Coverage — common `type` values (`policies[].coverages[]`)

| LOB | Allowed values |
| --- | --- |
| Personal / Commercial Auto | `bodily_injury_liability`, `property_damage_liability`, `collision`, `comprehensive`, `uninsured_motorist`, `underinsured_motorist`, `medical_payments`, `personal_injury_protection`, `roadside_assistance`, `rental_reimbursement` |
| Homeowners | `dwelling`, `other_structures`, `personal_property`, `loss_of_use`, `personal_liability`, `medical_payments` |
| BOP | `general_liability_occurrence`, `business_personal_property`, `business_income`, `equipment_breakdown`, `liquor_liability`, `hired_non_owned_auto` |
| Life | `term_life`, `whole_life`, `accidental_death`, `waiver_of_premium` |
| Workers Comp | `employers_liability`, `statutory` |
| Umbrella | `excess_liability` |

## SubmissionAcceptedResult / Submission PATCH

| Field | Allowed values |
| --- | --- |
| `status` | `processing`, `partial`, `completed`, `failed`, `cancelled` |

## Duplicate Summary (response)

| Field | Allowed values |
| --- | --- |
| `duplicates.*.outcome` | `created`, `reused` |

## RiskFlags — read-only multiselect picklists on `VRNA__Policy__c`

| Field | Allowed values |
| --- | --- |
| `riskCategory` | `Critical`, `High`, `Moderate`, `Low` |
| `carrierRelatedRisks[]` | `Carrier_De_Population`, `Carrier_Non_Renewal`, `Excess_and_Surplus`, `Lapsed_Policy_History`, `Pending_Policy_Inspection`, `Pending_Underwriting_Decision`, `Policy_Delays`, `Previously_Remarketed_Policy` |
| `claimsRelatedRisks[]` | `High_Severity_Claims`, `Multiple_Claims`, `Open_or_Unresolved_Claims`, `Recent_Claims_Filed` |
| `coverageRelatedRisks[]` | `Coverage_Gaps_Identified`, `Inadequate_Coverage_Limits`, `Monoline_Policy`, `New_Assets_Uninsured`, `No_Bundled_Policies`, `No_Cross_Sell_Products`, `No_Umbrella_Coverage`, `Non_Standard_Endorsements` |
| `documentsRelatedRisks[]` | `Compliance_Document_Gaps`, `Delayed_Document_Submission`, `Expired_or_Invalid_Documents`, `Incomplete_Policy_Application`, `Inconsistent_Supporting_Documents`, `Incorrect_Documentation`, `Late_Document_Notification`, `Missing_Inspection_Reports`, `Missing_Key_Policy_Documents`, `Missing_Proof_of_Insurance`, `Missing_Proof_of_Ownership`, `Outdated_Policy_Information`, `Pending_Endorsements`, `Pending_Underwriting_Document_Approval`, `Unverified_Customer_Documents` |
| `engagementRelatedRisks[]` | `Client_Dissatisfaction_Flagged`, `Low_CSAT`, `Low_Engagement_Score`, `Missing_Contact_Information`, `No_Recent_Contact`, `No_Risk_Review_Conducted`, `Persistent_Issue`, `Unresolved_Issue` |
| `paymentRelatedRisks[]` | `Expiring_Discounts`, `Manual_Payment`, `Missed_Payments`, `Premium_Increase_0_to_14`, `Premium_Increase_15_to_24`, `Premium_Increase_Greater_Than_25`, `Premium_Increase_Without_Endorsement` |
| `peopleRelatedRisks[]` | `Broker_of_Record_Change`, `Client_Relationship_Duration_Concern`, `House_Account`, `Inactive_Producer`, `Recent_Change_in_Account_Manager`, `Recent_Change_in_Service_Staff` |
| `riskProfileRelatedRisks[]` | `Aging_Asset`, `Change_in_Risk_Profile`, `High_Premium_Value`, `High_Risk_Location`, `Increased_Usage_or_Exposure` |
| `priorTermClaims[]` _(derived)_ | `Prior_Term_Recent_Claims`, `Prior_Term_Multiple_Claims`, `Prior_Term_High_Severity`, `Prior_Term_Open_or_Unresolved_Claims` |
| `serviceRelatedRisks[]` _(derived)_ | `Endorsements_This_Term`, `No_Endorsement_or_Claim_This_Term`, `Open_Service_Requests` |

## Free-form (no API enum, constrained downstream)

| Field | Allowed values |
| --- | --- |
| `policies[].status` | `VRNA__Policy__c.VRNA__Policy_Status__c` — e.g. `Quoted`, `Submitted`, `Bound`, `In-Force`, `Cancelled` |
| `policies[].agency` | Agency picklist on `VRNA__Policy__c` |
| `policies[].branch` | Branch picklist on `VRNA__Policy__c` |
| `policies[].paymentType` | Payment-type picklist |
| `policies[].policyIssuingState` | USPS 2-char state codes |
| `policies[].limitCategory` | Limit-category picklist |
| `contacts[].gender` / `maritalStatus` | Standard Contact picklists |
| `drivers[].gender` / `maritalStatus` / `licenseStatus` | Free-form (no API enum) |
| `vehicles[].bodyType` / `fuelType` / `driveSystem` | Free-form |
| Property visual fields | `constructionStyle`, `buildingQuality`, `condition`, `roofMaterial`, `exteriorWall`, `hvac.airConditioning`, `security.doorLocks`, `exposures.animals` (all free-form) |
| `address.state` | ISO / USPS 2-char code (e.g., `CO`, `NY`) |
| `address.country` | ISO 3166-1 code (e.g., `US`, `CA`) |
