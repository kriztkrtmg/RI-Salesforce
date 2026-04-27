# ADR-003: Multi-Tenant Authentication for CCM Outbound API

- **Status:** Proposed
- **Date:** 2026-04-23
- **Scope:** `/services/apexrest/ccm/v1/credentials/*` — the outbound REST API that Salesforce, Agency Height, and other consumers call to retrieve credentials
- **Deciders:** Renegade Engineering + Security

## Context

The legacy `RI_EnigmaOutBoundApi` accepts `agentId` in the request body and relies solely on standard Salesforce session auth. There is no consumer identification beyond "you're logged in." Any authenticated caller can request any agent's credentials.

The new CCM API must:

1. Identify **which consumer** is calling (SF / Agency Height / other).
2. Enforce that the caller can only read credentials belonging to their tenant.
3. Allow consumer-specific payload shapes (via `Accept-Profile` header) without weakening auth.
4. Be auditable — every credential read logged with consumer identity.
5. Support rotation of consumer credentials without coordinated downtime.

## Options

### (A) Connected App per consumer + OAuth 2.0 client-credentials flow **(recommended)**
Each consumer (SF internal, Agency Height, others) gets a dedicated Connected App with distinct `client_id` / `client_secret`. Consumers authenticate via OAuth client-credentials against the Renegade org. The Connected App is bound to a specific Integration User whose profile maps to exactly one `Credential_Consumer__mdt` record.

- ✅ Native, auditable (Login History, OAuth Usage, Event Monitoring).
- ✅ Rotation via regenerating client secret in Setup.
- ✅ Tenant derived from `UserInfo.getUserId()` → profile → mdt — **tenant never comes from the request body**.
- ✅ Per-consumer rate limits possible (Connected App session policies).
- ✅ Scales to N consumers with zero code changes.
- ❌ Each consumer = admin provisioning (Connected App + Integration User + Permission Set). Documented runbook required.
- ❌ Integration Users consume license seats (Salesforce Integration license is cheapest; confirm SKU).

### (B) Long-lived API key per consumer (Protected CMT lookup)
Consumer sends `X-API-Key: <key>` header; server looks up the key in a Protected Custom Metadata Type to resolve tenant.

- ✅ Simplest to implement.
- ✅ No license implications.
- ❌ Keys live in the database — same failure mode as the deprecated custom setting pattern.
- ❌ No native audit of who retrieved keys.
- ❌ Rotation is a data change, not a config change.
- ❌ Brittle for credential-grade APIs.

### (C) JWT Bearer with tenant claim
Consumers send a JWT signed by Renegade's key; `tenant` is a claim. Apex validates signature + expiry.

- ✅ Stateless, cryptographic, easy rotation.
- ❌ App owns signature verification code (`Crypto.verify`), and that code is hard to get right.
- ❌ No native Salesforce tooling for JWT bearer on the receiving end of apex-REST.
- ❌ Token issuance becomes a whole separate service.

### (D) Mutual TLS (mTLS)
Each consumer presents a client certificate.

- ✅ Strong cryptographic identity.
- ❌ Salesforce Apex REST does not expose client-cert details to Apex in a clean, portable way.
- ❌ Certificate rotation is operationally heavy.

Rejected — too much friction for the value vs Option (A).

## Decision

**Adopt Option (A): Connected App per consumer + OAuth client-credentials flow.**

## Architecture

```
┌─────────────┐    client_credentials     ┌──────────────────────┐
│  Consumer   │──────────────────────────▶│  Salesforce OAuth    │
│  (AH / SF)  │◀── access_token ──────────│  Token Endpoint      │
└─────────────┘                           └──────────────────────┘
       │
       │ GET /services/apexrest/ccm/v1/credentials
       │ Authorization: Bearer <access_token>
       ▼
┌──────────────────────────────────────────────────────────────────┐
│  RI_CCM_OutboundApi (apex-rest)                                  │
│    1. UserInfo.getUserId() → Integration User                    │
│    2. User.ProfileId → Permission Set Group                      │
│    3. Custom Label / User.FederationIdentifier → Consumer_Code   │
│    4. Credential_Consumer__mdt.getInstance(Consumer_Code)        │
│    5. Reject if Consumer_Code blank or inactive                  │
│    6. Query scoped by Tenant_Code__c = Consumer_Code             │
└──────────────────────────────────────────────────────────────────┘
```

The **tenant is resolved from auth context only**; any `tenant` or `consumer` field in the request body is ignored.

## Rationale

- Salesforce-native OAuth is the only option here that integrates with the platform's existing audit + rate-limiting + rotation tooling.
- Client-credentials (not user-password / JWT-bearer) is the correct OAuth grant for service-to-service; no human user involved on the consumer side.
- Tenant-from-auth eliminates an entire class of IDOR (insecure direct object reference) bugs.

## Consequences

- Each consumer requires: (1) Connected App, (2) Integration User, (3) Permission Set granting access to apex-rest endpoint + the CCM objects, (4) `Credential_Consumer__mdt` record, (5) client secret delivered out-of-band.
- Runbook for provisioning a new consumer must be authored before first external consumer onboarding.
- Unit tests: mock `UserInfo` via a test double or use `@TestSetup` to create an Integration User and run tests with `System.runAs(...)`.
- Every credential read goes to `Credential_Access_Log__b` Big Object with `{consumerCode, credentialId, calledAt}`.

## Interface Contract

Request:
```
GET /services/apexrest/ccm/v1/credentials
Authorization: Bearer <oauth_token>
Accept-Profile: sf.v1               (optional; default: ccm.v1)
X-Request-Id: <uuid>                (optional; echoed in response + logs)

Body:
{
  "externalAgentId": "A1234",
  "carrierCodes":    ["CHUBB", "MARKEL"],
  "policyTypes":     ["BOP"],
  "states":          ["GA"]
}
```

Responses:
- `200` — credentials (shape determined by `Accept-Profile`)
- `401` — no/invalid token
- `403` — consumer not authorized for requested agent/carrier
- `404` — consumer recognized but no credentials match filters
- `410` — requested on deprecated resource (used during cutover)

## Open Questions

- License SKU for Integration Users (confirm with Salesforce AE).
- Whether one Connected App per consumer scales to 10+ external consumers (yes, but admin ergonomics degrade — revisit if we cross that threshold).
- Per-consumer rate limiting — platform-level (Connected App session policy) is coarse; if per-route limits are needed, add app-layer throttling keyed on Consumer_Code.
