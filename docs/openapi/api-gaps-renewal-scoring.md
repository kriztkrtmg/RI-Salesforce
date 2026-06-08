# CAP API — gaps blocking the W-02 renewal-scoring engine

> Companion to [`submission-api.yaml`](./submission-api.yaml), [`department-lob-matrix.md`](./department-lob-matrix.md), and [`line-of-business-glossary.md`](./line-of-business-glossary.md).
> Source of requirements: [`BRD-W02-Renewal-Agent - v2.md`](../../../Downloads/BRD-W02-Renewal-Agent%20-%20v2.md) §8.2 (multi-select categories) and §8.2a (single-field signals).
>
> **ARIA-as-Brain context:** the W-02 renewal agent is one of the agents
> defined under the ARIA-as-Brain charter (ADR-011). It consumes CAP reads
> per ADR-013's long-tail path. The risk score itself is computed by the
> agent against the agency-configurable scoring profile — this API only
> exposes the scoring **inputs**.

The W-02 scoring engine reads policy state via `GET /api/v2/cap/policies/{policyId}` and computes a 0–100 risk score. **All scoring inputs are now exposed as first-class API fields — the engine never has to compute derived values from raw columns or chase extra GETs.** Server-side derivation is documented per field. This doc tracks the work landed on `feature/cap-policy-read-symmetry` and the one remaining real gap.

## Landed in this branch

All fields below are **server-derived** — computed in `RI_PolicyReadDTO.fromRecord(...)` from existing SF columns + one-hop relationship traversal, with no new SF picklist creation required.

### Top-level `Policy` fields

| Wire field | Server-side derivation |
|---|---|
| `policy.agentOfRecord` | direct read from `VRNA__Policy__c.Agent_of_Record__c` |
| `policy.customerTier` | direct read from `Account.Customer_Tier__c` via `VRNA__Account__r` traversal |
| `policy.renewalPriceIncreasePct` | Backward-looking: `((VRNA__Initial_Premium_Amount__c − VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c) / VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c) × 100`; uses the originally-bound premium on each term, traversed live through `VRNA__Prior_Expired_Policy__r` (replaces the snapshot `Prior_Policy_Initial_Premium_Amount__c`); null when prior premium is zero/missing or there is no prior policy |
| `policy.supersededPriceIncreasePct` | Forward-looking sibling of the above: `((VRNA__Superseded_By__r.VRNA__Initial_Premium_Amount__c − VRNA__Initial_Premium_Amount__c) / VRNA__Initial_Premium_Amount__c) × 100`; surfaces the upcoming-term increment for at-risk renewal flagging; null when there is no superseded-by policy or the current premium is zero |
| `policy.carrierNonRenewal` | `'Carrier_Non_Renewal' in riskFlags.carrierRelatedRisks` |
| `policy.previousTermCarrierNonRenewed` | `INCLUDES(VRNA__Prior_Expired_Policy__r.Carrier_Related_Risk__c, 'Carrier_Non_Renewal')` |
| `policy.policyTag` | precedence: `Cross_Sell__c` → `Cross_Sell` else `Has_Winback_Prospect__c` → `Win_Back` else `annualPremium ≥ 5000` → `Anchor` else null |
| `policy.crossSellOpportunities` | given expected lineup per account type (`individual` ⇒ `{personal_auto, homeowners, umbrella, life}`; `commercial` ⇒ `{bop, commercial_auto, workers_compensation, umbrella}`), counts LOBs the account doesn't hold — single-record GET only (governor-limit safety on bulk paths) |

### `riskFlags` arrays

| Wire field | Server-side derivation |
|---|---|
| `riskFlags.priorTermClaims[]` | remap of prior policy's current-term `claimsRelatedRisks[]` via map: `Recent_Claims_Filed → Prior_Term_Recent_Claims`, `Multiple_Claims → Prior_Term_Multiple_Claims`, `High_Severity_Claims → Prior_Term_High_Severity`, `Open_or_Unresolved_Claims → Prior_Term_Open_or_Unresolved_Claims` |
| `riskFlags.serviceRelatedRisks[]` | `Endorsements_This_Term` ← any `VRNA__Change_Request_Endorsement__c` with `VRNA__Endorsement_Effective_Date__c` in `[effectiveDate, expirationDate)`; `No_Endorsement_or_Claim_This_Term` ← above is empty AND `claimsRelatedRisks[]` is empty |

## One remaining true gap

### `Open_Service_Requests` (BRD-W02 §8.2 Cat 6, +2 pts when fires)

**Why blocked:** `Case` (Salesforce standard object) does not have a `Policy__c` lookup in the current data model. The CAP API can't query Cases by Policy without that relationship.

**Options (pick one):**

1. **Add `Case.Policy__c` lookup** (preferred) — one custom-field metadata + Case trigger / flow to set it on relevant case categories. Then `serviceRelatedRisks[]` gains `Open_Service_Requests` projection without any other change.
2. **Use a different object** if "service request" is tracked elsewhere (e.g., `VRNA__Service_Request__c` if it exists in the managed package). Verify with the W-08 / W-10 workflow owners.
3. **Score-as-zero** until landed. Engine treats absence of the flag as "no open service requests" — acceptable for MVP, loses up to 2 score points per renewal.

**Owner:** Platform / Renegade Engineering. Estimated effort: 1 ticket, ~half-day.

## Items the scoring engine still needs from the platform (not API gaps)

These are **not** CAP API surface gaps — they're inputs the engine itself owns or that live in a different system:

| Concern | Owner |
|---|---|
| Agency-configurable scoring profile (per-flag points, category caps, banded thresholds) | W-02 scoring engine + Agency Settings UI |
| State × LOB premium-increase threshold matrix (v2 §7.3) | Agency Settings (one matrix per agency) |
| Average premium reference table for `crossSellValue` ($ per state × LOB) | Analytics platform / ARIA (not on CAP today) |
| `anchorPremiumThreshold` / `anchorPolicyCountThreshold` (currently hardcoded `5000` in `RI_PolicyReadDTO`) | Agency Settings (post-MVP, per v2 §8.4 extensibility) |
| Customer-tier picklist values: SF has `Diamond/Platinum/Gold/Silver`; BRD assumes `Platinum/Gold/Silver/Bronze` — agency scoring profile must align | **Product decision pending** — see §"Data-model discrepancy" below |

## Data-model discrepancy (open question for product)

BRD v2 §8.2a says Customer Tier maps `Platinum -10 / Gold -7 / Silver -3 / Bronze 0`. Actual SF picklist values on `Account.Customer_Tier__c` are **Diamond / Platinum / Gold / Silver** — no Bronze. Two options:

- **(a)** Update the scoring-profile defaults to use the SF values (e.g., `Diamond -12 / Platinum -10 / Gold -7 / Silver -3`).
- **(b)** Add `Bronze` to the SF picklist if the BRD is right and that tier still applies.

Aman to confirm with product before the scoring engine ships.

## Bulk-path performance follow-up

`policy.crossSellOpportunities` and `riskFlags.serviceRelatedRisks[]` run an additional SOQL per policy (account-policy aggregate + endorsement count). To keep `/cap/list` and `/cap/search` under the 12-SOQL per-page ceiling, these fields are emitted only on:

- `GET /api/v2/cap/policies/{policyId}` (single-record)
- `GET /api/v2/cap/{accountId}` (single-record envelope; uses `RI_PolicyReadDTO.fromRecord(p)` per policy)

They return **null** on `/cap/list` and `/cap/search`. Bulkifying these for list paths is a follow-up — design sketch:

- Build a `Map<Id, Integer> endorsementCountByPolicyId` once per page via a single aggregate query keyed by policy IDs.
- Build a `Map<Id, Set<String>> heldLobsByAccountId` once per page.
- Pass both as a new `RenewalScoringExtras` parameter into the bulk `fromRecord` overload (parallels existing `LobChildren` pattern).

Estimated effort: 1 ticket, ~1 day. Filed when needed by an actual bulk consumer.

## Tracking

Suggested Jira / Linear breakdown:

- `[SAL-XXXX]` Add `Case.Policy__c` lookup so the CAP API can project `Open_Service_Requests` (P0 for full BRD §8.2 Cat 6 coverage)
- `[SAL-XXXX]` Confirm Customer_Tier__c values with product (BRD says Bronze; SF says Diamond) and align scoring defaults (P0 — config decision)
- `[SAL-XXXX]` Bulkify renewal-scoring extras on `/cap/list` / `/cap/search` (P2 — pull when a bulk consumer asks)
- `[SAL-XXXX]` Surface `anchorPremiumThreshold` as Agency Settings input (P2 — currently hardcoded `5000`)
- `[SAL-XXXX]` Sub-product: average-premium reference data for `crossSellValue` (P2 — context-only field, not on CAP today)
