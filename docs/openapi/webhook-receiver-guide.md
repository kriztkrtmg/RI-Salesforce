# CAP Callback Receiver Guide

When a CAP submission reaches a terminal state (`completed`, `partial`, or
`failed`), CAP POSTs a notification to the `callbackUrl` you supplied on the
original request. The body shape is documented in
`submission-api.yaml#/components/schemas/WebhookPayload`.

This guide covers the parts the OpenAPI spec can't express: how the URL is
resolved at delivery time, retry semantics, idempotency, and how to reconcile
when deliveries fail.

---

## URL & authentication

The destination URL is supplied on the submission itself
(`request.submission.callbackUrl`) and stored on `RI_Callback__c.URL__c`. CAP
does not maintain a separate allowlist of receiver hostnames — the URL travels
end-to-end with the submission.

Authentication is per-source via Named Credentials. At dispatch time the
handler resolves the parent record's source identifier and looks up
`RI_Callback_Source_Routing__mdt` for a matching `Named_Credential__c`. If a
match is found, the call is made as `callout:<NC>/<path-from-URL>` so the NC's
auth (bearer / OAuth client-credentials / Basic — whatever it's configured
with) is injected by Salesforce. If no NC is configured for the source, the
URL is called directly with no extra credentials. Most partners are expected
to land on the Named Credential path so auth doesn't have to live in the URL.

Headers sent on every POST:

| Header | Value |
| --- | --- |
| `Content-Type` | `application/json` |
| `User-Agent` | `Renegade-Callback/1` |

The legacy `X-CAP-Signature` HMAC header is **no longer sent**. Replay
protection and authenticity now ride on the Named Credential's auth scheme.

---

## Retry & idempotency

| Attempt | Delay after previous failure |
| ------- | ---------------------------- |
| 1       | (initial)                    |
| 2       | 1 minute                     |
| 3       | 5 minutes                    |
| 4       | 30 minutes                   |
| 5       | 2 hours                      |
| —       | (then 12 hours, capped at 5 attempts) |

After the cap, the row is marked `abandoned` and CAP gives up. The retry
sweeper (`RI_CallbackRetryScheduler`) runs on a 4-job cron at the 00/15/30/45
minute marks, so the maximum extra latency between a `failed` row's
`Next_Retry_At__c` arriving and a retry firing is ~15 minutes.

**Idempotency:** the same `submissionId` may be delivered multiple times
(once per attempt). Receivers MUST treat `(submissionId, attemptNumber)` as
unique and process payloads idempotently. The `attemptNumber` field starts at
1 for the first POST and increments on each retry.

**Success criteria:** CAP treats any 2xx response as delivered. Bodies are
captured (truncated to 32k) on `RI_Callback__c.Response_Body__c` for
debugging but their content does not affect the delivery decision. Non-2xx
responses and connection-level errors are both retried until the cap. The
per-attempt timeout is 30 seconds.

---

## Failure modes a receiver should plan for

| Scenario | What CAP does |
| --- | --- |
| Receiver returns 5xx | Retried with backoff. `Error_Message__c` records the HTTP code + status text. |
| Receiver times out (> 30s) | Same as 5xx. `Error_Message__c` records the timeout. |
| Receiver returns 4xx | Retried the same way as 5xx — 4xx is **not** treated as a permanent failure. The sender doesn't know whether the receiver's code is buggy or genuinely rejecting. |
| Named Credential misconfigured (e.g. expired token) | Treated as an IO error. Retries via the same backoff. Fix the NC in Setup to recover. |
| Reaches 5 attempts | Row marked `abandoned`. No more deliveries. Receivers reconcile via `GET /api/v2/cap/{accountId}` — the response includes `callbacks[]` with the full delivery history. |

If a partner needs to stop receiving callbacks permanently, stop sending
`callbackUrl` on new submissions. In-flight rows continue to retry up to the
cap; admin can mark them `abandoned` manually via the `RI_Callback__c` UI.

---

## Operations

| Task | How |
| --- | --- |
| See delivery history for a submission | `GET /api/v2/cap/{accountId}` returns `callbacks[]` with status, HTTP code, error message, and attempt count. |
| Manually retry an abandoned callback | Update the `RI_Callback__c` row's `Status__c = 'failed'` and set `Next_Retry_At__c` to a past timestamp. The retry sweeper will pick it up on its next 15-min scan. |
| Inspect the outbound body | `RI_Callback__c.Request_Payload__c` holds the JSON body of the most recent attempt. |
| Schedule the retry sweeper (per-org one-time setup) | Run from anonymous Apex — see "Scheduling the retry sweeper" below. |
| Route a new partner via a Named Credential | Create the NC in Setup, then add an `RI_Callback_Source_Routing__mdt` row with `Source__c = <partner source id>` and `Named_Credential__c = <NC API name>`. |

### Scheduling the retry sweeper

`System.schedule` rejects lists in the minutes field, so 15-min cadence
requires four separate jobs. From anonymous Apex:

```apex
for (Integer m : new List<Integer>{ 0, 15, 30, 45 }) {
    String mm = m < 10 ? '0' + m : String.valueOf(m);
    System.schedule(
        'CAP Callback Retry ' + mm,
        '0 ' + m + ' * * * ?',
        new RI_CallbackRetryScheduler()
    );
}
```

Verify with:

```sql
SELECT Id, CronJobDetail.Name, CronExpression, NextFireTime
FROM CronTrigger
WHERE CronJobDetail.Name LIKE 'CAP Callback Retry%'
```

---

## Outstanding work (tracked in `cap-schema-v2-followups.md`)

- Decision on whether to expose `RI_Callback__c.Id` as a per-attempt
  identifier (header or response field) so receivers can pin retries to a
  single attempt for debugging.
- Decision on whether to expose `Request_Payload__c` via a per-callback
  detail endpoint (currently surfaced only in the SF UI).
