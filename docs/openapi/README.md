# OpenAPI specs

> **Role in ARIA-as-Brain:** the Submission / CAP API is the **long-tail and
> drift-repair surface** for the ARIA canonical projector per
> **ADR-013 — Canonical Sync Mechanisms**. The hot path (10 enumerated event
> types) flows over CDC / Pub-Sub; bulk backfill, schema reconciliation, and
> the W-02 renewal-agent scoring inputs read through this API. See:
>
> - [`department-lob-matrix.md`](./department-lob-matrix.md) — `department` ↔ `lineOfBusiness` allowed combinations (wire-API subset)
> - [`policy-type-department-matrix.md`](./policy-type-department-matrix.md) — full Salesforce `VRNA__Policy_Type__c` ↔ department picklist matrix
> - [`line-of-business-glossary.md`](./line-of-business-glossary.md) — plain-English LOB definitions + industry shortcuts
> - [`api-gaps-renewal-scoring.md`](./api-gaps-renewal-scoring.md) — BRD-W02 §8.2 / §8.2a scoring inputs (all server-derived) and the one remaining `Open_Service_Requests` gap
>
> Working vault references (internal): `~/vaults/renegade/services/plans/aria-as-brain/`
> — `cap-api-reference.md` (full contract), `master-plan.md`, ADR-011 (charter),
> ADR-013 (sync mechanisms), ADR-014 (agent surface), ADR-016 (analytics & authz).


| Spec                  | Source of truth                  | Deployable artifact                                                                                                                |
| --------------------- | -------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| Submission & v2 mirror | `docs/openapi/submission-api.yaml` | `force-app/main/default/staticresources/Submission_API_OpenAPI_Spec.yaml` (raw YAML) and `Submission_API_Docs.zip` (renderers + YAML) |
| MCP                   | `docs/openapi/mcp-api.yaml`        | `force-app/main/default/staticresources/MCP_OpenAPI_Spec.yaml`                                                                     |

The repo-side (`docs/openapi/`) and the static-resource copies must stay in
sync. After editing `submission-api.yaml`, run the sync helper below to refresh
both static resources.

## Sync helper

```bash
# From repo root
cp docs/openapi/submission-api.yaml \
   force-app/main/default/staticresources/Submission_API_OpenAPI_Spec.yaml

# Rebuild the docs zip (renderers + spec + every doc the nav references).
# IMPORTANT: bundle ALL markdown files docs.html links to — partial bundles
# produce broken nav entries that 404 when clicked.
( cd docs/openapi && rm -f /tmp/Submission_API_Docs.zip && zip -q /tmp/Submission_API_Docs.zip \
    submission-api.yaml \
    redoc.html swagger-ui.html docs.html marked.min.js \
    cap-implementation-guide.md \
    webhook-receiver-guide.md \
    cap-post-required-fields.md \
    cap-api-picklists.md \
    line-of-business-glossary.md \
    department-lob-matrix.md \
    policy-type-department-matrix.md \
    cap-sf-schema-mapping.md \
    api-gaps-renewal-scoring.md )
mv /tmp/Submission_API_Docs.zip \
   force-app/main/default/staticresources/Submission_API_Docs.zip
```

## Deploying to a sandbox

Both static resources go in one shot. From the repo root:

```bash
sf project deploy start -o orion \
  --source-dir force-app/main/default/staticresources/Submission_API_OpenAPI_Spec.yaml \
  --source-dir force-app/main/default/staticresources/Submission_API_OpenAPI_Spec.resource-meta.xml \
  --source-dir force-app/main/default/staticresources/Submission_API_Docs.zip \
  --source-dir force-app/main/default/staticresources/Submission_API_Docs.resource-meta.xml \
  --ignore-conflicts
```

The files under `docs/openapi/` (HTML, Markdown, redocly.yaml) are repo-only
and **do not deploy** — that's why DX rejects them with `TypeInferenceError`.

## Renderers

Two single-file renderers ship inside `Submission_API_Docs.zip`. Both load
`./submission-api.yaml` from the same folder:

- `redoc.html` — three-pane reference layout, best for read-only consumers.
- `swagger-ui.html` — interactive layout (try-it-out is disabled by default
  since the endpoints require live OAuth).

### Local preview

```bash
cd docs/openapi
npx http-server . -p 8080
# open http://localhost:8080/redoc.html
# or   http://localhost:8080/swagger-ui.html
```

Browsers block `file://` → `file://` fetches; you must serve the folder over
HTTP. `http-server` ships with Node and needs no install.

### On Salesforce (after deploy)

| URL                                                          | Serves                                        |
| ------------------------------------------------------------ | --------------------------------------------- |
| `/resource/Submission_API_OpenAPI_Spec`                      | Raw YAML (for tooling — codegen, CI lint, etc.) |
| `/resource/Submission_API_Docs/submission-api.yaml`          | Same raw YAML (inside the zip)                |
| `/resource/Submission_API_Docs/redoc.html`                   | Rendered ReDoc page                           |
| `/resource/Submission_API_Docs/swagger-ui.html`              | Rendered Swagger UI page                      |

> Lightning Experience requires the resource path to be served from a Site
> or Visualforce wrapper to avoid CSP issues. Sandbox previews work directly
> at the URLs above.

## Validation

Run the linters before committing:

```bash
npx @apidevtools/swagger-cli validate docs/openapi/submission-api.yaml
npx @redocly/cli lint --config docs/openapi/redocly.yaml docs/openapi/submission-api.yaml
```

Both runners catch missing `$ref` targets and bad enums, the most common drift
sources.

## Source-to-spec mapping

The Apex source of truth for each tag:

| Tag              | Apex class                                                |
| ---------------- | --------------------------------------------------------- |
| Submissions      | `RI_SubmissionRestApi` (+ `RI_SubmissionIngestService`)   |
| Accounts         | `RI_AccountRestApi` / `RI_AccountService`                 |
| Contacts         | `RI_ContactRestApi` / `RI_ContactService`                 |
| Policies         | `RI_PolicyRestApi` / `RI_PolicyApiService` (+ patch service for child collections) |
| Agencies         | `RI_AgencyRestApi` / `RI_AgencyService`                   |
| Producers        | `RI_ProducerRestApi` / `RI_ProducerService`               |
| Sub-Producers    | `RI_SubProducerRestApi` / `RI_SubProducerService`         |
| User Permissions | `RI_UserPermissionsRestApi` / `RI_UserPermissionsService` |

When you change a DTO or response shape, update both the Apex class and
`submission-api.yaml`, then run the sync helper above.
