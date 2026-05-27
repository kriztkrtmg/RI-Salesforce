# CAP Webhook Receiver Guide

Receivers registered in `CAP_Webhook_Endpoint__mdt` get an HTTP POST when a
Submission__c reaches a terminal state (`completed`, `partial`, or `failed`).
The body shape is documented in `submission-api.yaml#/components/schemas/WebhookPayload`.

This guide covers the parts the OpenAPI spec can't express: signature
verification, retry semantics, and the security model.

---

## Endpoint registration

CAP only POSTs to hostnames listed in active `CAP_Webhook_Endpoint__mdt` rows.
To onboard a new receiver, deploy a metadata record with:

| Field             | Required | Notes                                                                                                  |
| ----------------- | -------- | ------------------------------------------------------------------------------------------------------ |
| `Hostname__c`     | Yes      | Lower-case host (no scheme, no path). Example: `webhooks.partner.com`.                                 |
| `Active__c`       | Yes      | Toggle without redeploying to pause deliveries.                                                        |
| `Signing_Secret__c` | Yes    | Shared HMAC-SHA256 secret. Set in the UI; never log. Rotate by deploying a new value.                  |
| `Max_Attempts__c` | No       | Per-endpoint override of the default retry cap (5). Useful for high-volume vs. critical-only receivers. |
| `Description__c`  | No       | Human-readable note about which partner this serves.                                                   |

The hostname check is **HTTPS-only**. Plaintext URLs are rejected at schedule
time and at dispatch time — there is no opt-out.

---

## Signature verification

Every POST carries `X-CAP-Signature`:

```
X-CAP-Signature: t=1716800000000,v1=8c4b9b...
```

`t` is the unix timestamp in milliseconds and `v1` is hex-encoded
`HMAC-SHA256(secret, "<t>.<raw-body>")`.

Verification flow (pseudocode):

```python
def verify(headers, raw_body, secret):
    sig = headers["X-CAP-Signature"]
    parts = dict(p.split("=", 1) for p in sig.split(","))
    t, v1 = parts["t"], parts["v1"]

    # 1. Reject stale timestamps (5-minute window recommended).
    if abs(now_ms() - int(t)) > 5 * 60 * 1000:
        raise Replay()

    # 2. Recompute MAC over `t.raw_body` and constant-time compare.
    mac = hmac.new(secret.encode(), f"{t}.{raw_body}".encode(), "sha256").hexdigest()
    if not hmac.compare_digest(mac, v1):
        raise BadSignature()
```

**Always use a constant-time compare** (`hmac.compare_digest`, `crypto.timingSafeEqual`)
to avoid timing attacks. Also reject signatures whose `t` is too far from now
to prevent replay of a captured payload.

---

## Retry & idempotency

| Attempt | Delay after previous failure |
| ------- | ---------------------------- |
| 1       | (initial)                    |
| 2       | 1 minute                     |
| 3       | 5 minutes                    |
| 4       | 30 minutes                   |
| 5       | 2 hours                      |
| —       | (then 12 hours, capped at `Max_Attempts__c`) |

After the cap, the row is marked `abandoned` and CAP gives up. Receivers can
reconcile by polling `GET /api/v2/cap/{accountId}` — the response includes a
`callbacks[]` array with the full delivery history.

**Idempotency:** the same `submissionId` may be delivered multiple times
(once per attempt). Receivers MUST treat `(submissionId, attemptNumber)` as
unique and process payloads idempotently. The `attemptNumber` field starts at
1 for the first POST and increments on each retry.

**Success criteria:** CAP treats any 2xx response as delivered. Bodies are
captured (truncated to 32k) for debugging but their content does not affect
the delivery decision. Non-2xx responses and connection-level errors are both
retried until the cap.

---

## Failure modes a receiver should plan for

| Scenario                                  | What CAP does                                                                                |
| ----------------------------------------- | -------------------------------------------------------------------------------------------- |
| Receiver returns 5xx                      | Retried with backoff. `Error_Message__c` records the HTTP code + status text.                |
| Receiver times out (> 30s)                | Same as 5xx. `Error_Message__c` records the timeout.                                          |
| Receiver returns 4xx                      | Retried the same way as 5xx — 4xx is **not** treated as a permanent failure. Sender doesn't know whether the receiver's code is buggy or genuinely rejecting. |
| Endpoint deactivated mid-flight           | Row is marked `abandoned` with `Error_Message__c` noting the allowlist mismatch.              |
| Signing secret rotated mid-flight         | The next attempt uses the new secret. In-flight retries do not preserve the prior secret.    |

If a receiver wants CAP to stop sending (e.g. permanent shutdown), the partner
should ask an admin to flip `Active__c` to false on the metadata row. There is
no in-band "stop" response.

---

## Operations

| Task                                  | How                                                                                        |
| ------------------------------------- | ------------------------------------------------------------------------------------------ |
| Pause deliveries to a receiver        | Set `CAP_Webhook_Endpoint__mdt.Active__c = false` on that row. Takes effect on next dispatch. |
| See delivery history for a submission | `GET /api/v2/cap/{accountId}` returns `callbacks[]` with status, HTTP code, error message.  |
| Manually retry abandoned callbacks    | Update the row's `Status__c = 'failed'` and set `Next_Retry_At__c` to a past timestamp.    |
| Schedule the retry sweeper            | Run once from anonymous Apex: `System.schedule('CAP Webhook Retry', '0 */5 * * * ?', new RI_CapWebhookRetryScheduler());` |

---

## Outstanding work (tracked in `cap-schema-v2-followups.md`)

- Choosing whether to expose `X-CAP-Webhook-Id` (the `Submission_Callback__c.Id`)
  so receivers can pin retries to a single attempt for debugging.
- Decision on whether to expose `Request_Payload__c` via a per-callback detail
  endpoint (currently surfaced only in the SF UI).
