# ADR-004: Credential Verification Framework

- **Status:** Proposed
- **Date:** 2026-04-23
- **Scope:** How the CCM module validates whether stored carrier credentials are actually valid with the carrier
- **Deciders:** Renegade Engineering
- **Related:** ADR-001 (data model includes `Verification_Status__c` et al), ADR-002 (encryption, independent concern), ADR-003 (auth)

## Context

ADR-001 reserved four fields on `Carrier_Credential__c` for verification state and a `Verifier_Class__c` field on `Carrier_Credential_Schema__mdt`, but did not specify how verification actually runs. Without a framework:

- Credentials sit in `Unverified` forever; agents don't know if their entry was typo'd.
- Consumers (Phase 3 API) have no signal to skip broken credentials when serving quotes.
- Every carrier integration would invent its own ad-hoc "did this work?" check.

Verification has some awkward realities that drove this ADR:

1. **Carriers are heterogeneous.** Some (Briza-intermediated commercial carriers) effectively verify on save — the Briza API rejects bad credentials. Others expose a dedicated "test credentials" endpoint. Most personal-lines carriers expose **no verification API at all** — their only auth path is a login form meant for humans.
2. **Verification involves outbound HTTP.** Synchronous on save means every save is gated by the carrier's API latency (sometimes seconds; sometimes minutes; sometimes timeouts).
3. **Re-verification is needed.** Credentials rot: carriers rotate producer codes, reset passwords, deactivate accounts. A "Verified" status from three months ago is not trustworthy.
4. **Rate limits matter.** Bulk re-verify across all tenants × all carriers could trivially exceed carrier rate limits.
5. **Failure is noisy.** A single Failed verification can mean wrong credentials, OR it can mean the carrier is down. We must distinguish these.

## Decisions

### D1. Adapter pattern, dispatched from metadata

One Apex class per carrier implements `RI_CCM_ICredentialVerifier`. `Carrier_Credential_Schema__mdt.Verifier_Class__c` names the class; the dispatcher resolves it via `Type.forName(...)`.

```apex
public interface RI_CCM_ICredentialVerifier {
    RI_CCM_VerificationResult verify(Id credentialId);
}

public class RI_CCM_VerificationResult {
    public String status;            // Verified | Failed | Unsupported | Error
    public String message;           // User-readable reason (nullable)
    public Integer httpStatus;       // From the carrier call, nullable
    public Datetime verifiedAt;      // Always set
}
```

Rationale: new carriers = new Apex class + CMT record. Zero changes to the dispatcher, queue, or service layer. Mirrors the schema-driven pattern already used for credential field definitions.

### D2. Four result states, "Unsupported" is first-class

| Status | When |
|---|---|
| `Verified` | Carrier returned a successful auth-test response |
| `Failed` | Carrier returned an auth failure (wrong creds — user's fault) |
| `Unsupported` | Carrier has no `Verifier_Class__c` or verifier returned "no API available" |
| `Error` | Verifier threw an exception, callout timed out, carrier returned 5xx (not user's fault) |

`Unverified` (the default at insert time) is not a terminal state — it means "we haven't tried yet." `Unsupported` is terminal for that carrier until someone adds a real verifier.

Rationale: without a distinct `Unsupported`, agents see `Unverified` forever on carriers we *can't* verify and assume it's a bug. Separating "no verifier" from "never tried" is critical UX.

### D3. Async by default; sync on request

Verification runs as an `RI_CCM_VerificationQueueable` chained from the save transaction. The save returns immediately with `Verification_Status__c = 'Unverified'`; the queueable updates it within seconds.

Consumers (controllers, REST) can opt in to synchronous verification with a flag (`?verify=sync` on the REST endpoint, or a parameter on the LWC save action). Sync path still uses the adapter, just inline.

Rationale: carrier APIs are slow and unreliable. A synchronous save that waits on Chubb's auth endpoint will occasionally timeout and leave the user thinking the save failed when it succeeded. Async decouples UX from carrier latency. Sync opt-in exists for flows that genuinely need the result (e.g., an agent clicking "Test Now" and watching a spinner).

### D4. Scheduled re-verification

An `RI_CCM_ReverificationSchedulable` runs nightly and batch-enqueues re-verification for:
- `Verified` credentials older than **30 days** (configurable via `CCM_Settings__mdt.Reverify_Cadence_Days__c`)
- `Failed` credentials with exponential backoff: 1h, 6h, 24h, 7d, then daily, capped
- `Error` credentials with a shorter backoff: 15m, 1h, 6h, daily

`Unsupported` and `Unverified` are never re-run by the scheduler.

Rationale: credential rot is inevitable. A 30-day confidence window matches typical carrier credential rotation cadence. Backoff on failures prevents bombarding carriers with known-bad credentials (which some carriers treat as a security signal and lock the account).

### D5. Rate limiting per (carrier, tenant)

The queueable consults `RI_CCM_RateLimiter` before each callout: no more than N calls per carrier per minute (carrier-specific, from `Carrier_Credential_Schema__mdt.Rate_Limit_Per_Minute__c` — new field). When throttled, the queueable requeues itself with delay rather than dropping the verification.

Rationale: bulk re-verify at 3am could blow through carrier rate limits and trigger account lockouts. Per-carrier limits are the only safe way to run at scale.

### D6. Verifier implementations live outside `credentialManagement/`

Each concrete verifier goes in its own module: `force-app/main/ccmVerifiers/<carrier>/RI_CCM_<Carrier>Verifier.cls`. The core CCM module only knows about the interface and the dispatcher.

Rationale: keeps carrier-specific HTTP integration code out of the core module. Also means a carrier adapter can be written, reviewed, and deployed independently of framework changes.

### D7. Briza verifier is the first implementation

Briza's API **rejects the credential POST with a specific error shape when auth fails**. Wrap that response into `VerificationResult`. One verifier covers ~10 commercial carriers (BTIS, AmTrust, Coalition, Coterie, Chubb, Hiscox, Markel, Next, Pie, Travelers).

Rationale: highest ROI per line of code. Demonstrates the end-to-end flow before investing in per-carrier verifiers for personal lines (most of which will likely stay `Unsupported`).

## Architecture

```
           save/edit
               │
               ▼
  RI_CCM_CredentialService
               │
               ├── persist (status = Unverified)
               └── enqueue RI_CCM_VerificationQueueable
                               │
                               ▼
            resolve Verifier_Class__c from schema mdt
                               │
                               ▼
                   Type.forName(...)  → RI_CCM_ICredentialVerifier
                               │
                               ▼
                       verifier.verify(id)
                               │
                               ▼
         RI_CCM_CredentialService.recordVerificationResult(...)
                               │
                               ▼
                    credential row updated


           nightly
               │
               ▼
  RI_CCM_ReverificationSchedulable
               │
               ▼
  batch-enqueue N RI_CCM_VerificationQueueable jobs (respecting RateLimiter)
```

## Consequences

- Every carrier integration must produce a verifier class, even if it returns `Unsupported`. No verifier means `Verifier_Class__c` is null; dispatcher produces `Unsupported` automatically.
- `RI_CCM_Credential_Access_Log__b` (Phase 6) gains verification events as a distinct action type — useful for diagnosing "why did every carrier fail last Tuesday?"
- `CCM_Settings__mdt` is introduced for framework-level tunables (reverify cadence, default rate limits, timeout). New metadata surface but small.
- Sync vs async mode choice must surface in the UI (Phase 4). "Save" is async; "Test Now" button is sync.
- Unit testing verifiers requires `HttpCalloutMock` per carrier. Borrow the existing `RI_HttpCalloutGenericMockImpl` pattern from the repo.
- Personal-lines carriers mostly land as `Unsupported`. The business must accept this — dashboards need to distinguish "Unsupported" from "Verified" and avoid framing the former as a bug.

## Open Questions

- **Headless browser verification for personal lines** — tempting but fragile, often against carrier ToS, and introduces an infra dependency. Rejected for v1; revisit only if business demands it.
- **User-visible verification history** — do we store every result or only latest? Start with latest only (current fields) + rely on Field History Tracking. Revisit if agents ask for a timeline view.
- **Cross-tenant shared verifier state** — if Agency Height verifies a credential and SF serves the same agent, does the SF-side status update? No — each tenant's credential is a distinct record; verification status is per-record.
