# ADR-002: Credential Encryption Strategy

- **Status:** Proposed
- **Date:** 2026-04-23
- **Scope:** Encryption of `Carrier_Credential_Field__c.Value__c` in the CCM module
- **Deciders:** Renegade Engineering + Security
- **Supersedes:** legacy AES-256 via `Renegade_Org_Settings__c` (deprecated)

## Context

We are replacing the legacy Enigma encryption path, which stored the AES-256 key + IV in a **Hierarchy Custom Setting** (`Renegade_Org_Settings__c.Enigma_Key__c` / `Enigma_IV__c`). This is deprecated because:

1. Hierarchy Custom Settings are readable by any admin with **Customize Application** permission.
2. No native rotation, no audit of key access.
3. The symmetric key is effectively shared off-platform with every third-party consumer that decrypts the returned payload.

We need an encryption approach that:

- Protects secrets at rest against privileged Salesforce admins.
- Supports **key rotation** without rewriting data on every rotation.
- Is accessible only through a controlled service layer (`RI_CCM_IEncryptionProvider`).
- Leaves a forward path to native Shield if licensing changes.
- Works for multi-tenant data (one tenant's key compromise must not expose others).

## Options

### (A) Shield Platform Encryption
Native Salesforce feature. Encrypts at the platform level; app code reads/writes plaintext; Shield handles keys, rotation, tenant secrets.

- ✅ Native, audited, rotatable, key derivation on Salesforce side.
- ✅ No app-level encryption code.
- ✅ Best-in-class audit via Setup Audit Trail + Event Monitoring.
- ❌ **Paid add-on** — license required; pricing non-trivial.
- ❌ SOQL restrictions on encrypted fields (no `LIKE`, limited `WHERE`); acceptable for `Value__c` (never queried) but worth noting.
- ❌ Tenant isolation only via field-level tenant secret (one secret per org, not per `Tenant__c`).

### (B) External Credential with custom auth scheme holding the AES key
Store the AES key inside an **External Credential** (principal-type: named principal) per tenant. App calls `Auth.CredentialType.getAuthorizationHeader(...)` or reads the principal's custom auth header to retrieve the key at runtime. Encryption itself still done via `Crypto.encrypt('AES256', …)`.

- ✅ Native secret storage — not visible to admins without External Credential permission.
- ✅ Per-tenant key supported (one External Credential per `Credential_Consumer__mdt` record).
- ✅ Rotation via Setup UI.
- ✅ No paid add-on.
- ❌ App owns encryption code + IV handling.
- ❌ Salesforce's External Credentials API is evolving; some access patterns require callouts to self, adding latency.
- ❌ Slightly awkward for pure at-rest encryption (the feature is designed for outbound callout auth).

### (C) Custom AES with key in Protected Custom Metadata Type (NOT Custom Setting)
AES-256 via `Crypto.encrypt`, key + IV stored in a **Protected Custom Metadata Type** (e.g. `CCM_Encryption_Key__mdt`), one record per tenant.

- ✅ No paid license.
- ✅ Per-tenant key natively supported (one mdt record per tenant).
- ✅ CMT is versioned in metadata; accidental admin edits are harder.
- ❌ In an **unmanaged** codebase (Renegade is not a managed package) the "Protected" flag provides **no real access boundary** — admins with Customize Application can still read it. This is the same failure mode as the deprecated custom setting.
- ❌ Rotation still a manual Apex + data migration step.

### (D) Classic Encrypted Text field
Salesforce `EncryptedText` field type.

- ✅ Zero-code.
- ❌ **175-character maximum** — insufficient for JSON-wrapped commercial credentials and for some base64-encoded carrier tokens.
- ❌ No key management exposed to the app.

Rejected for length alone.

## Decision

**Adopt Option (B): External Credential per tenant holding the AES key, with a pluggable `RI_CCM_IEncryptionProvider` interface fronting it.**

The interface explicitly permits swapping to Option (A) Shield Platform Encryption later without service-layer changes — the seam is the same.

## Rationale

- No license dependency; feasible on day one.
- Per-tenant keys align with the multi-tenant design (ADR-003); compromise of one tenant's key does not expose others.
- External Credentials are the Salesforce-recommended modern secret store and directly replace the custom-setting anti-pattern.
- Pluggable interface means ADR-002 is not locked in forever — if Shield licensing lands in 2027, the migration is a single new `RI_CCM_ShieldEncryptionProvider` class plus a data-encrypt batch.

## Consequences

- Every tenant onboarded requires an External Credential provisioned in Setup (runbook to document).
- Key rotation = create new key on External Credential, run re-encrypt batch keyed on tenant, retire old key. Budget a documented runbook.
- App owns IV generation (random 16 bytes per value, prepended to ciphertext).
- All encryption must route through `RI_CCM_IEncryptionProvider`. Direct use of `Crypto.encrypt` outside the provider is a code-review block.
- Tests use a deterministic `RI_CCM_TestEncryptionProvider` that echoes plaintext — no Apex tests ever hit real keys.

## Interface Contract (for implementers)

```apex
public interface RI_CCM_IEncryptionProvider {
    String encrypt(String tenantCode, String plaintext);
    String decrypt(String tenantCode, String ciphertext);
    String getActiveKeyVersion(String tenantCode);
}
```

- `tenantCode` is the `Credential_Consumer__mdt.Consumer_Code__c`.
- Ciphertext format: `v<version>:<base64(iv || ciphertext)>` — lets re-encrypt batches identify stale key versions.

## Open Questions

- Shield licensing timeline — revisit this ADR quarterly.
- Whether External Credentials expose the underlying secret material to Apex without a callout round-trip on current API version. If not, cache the derived key per transaction in a static variable (never longer).
