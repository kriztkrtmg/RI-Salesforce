# RenegadeVRNA — Salesforce DX Project

Salesforce managed package for Renegade Insurance. Implements the full insurance platform inside Salesforce: quoting, policy lifecycle, document management, carrier integrations, renewals, cancellations, and agent workflows — across 62+ feature modules built with Apex and Lightning Web Components (LWC).

**Package:** `RenegadeVRNA` (alias `0HoHn0000008OJXKA2`) | **API version:** 59.0 | **Default branch:** `develop`

---

## Repository Layout

```
force-app/
└── main/
    ├── default/              # Core triggers, shared objects, org-wide metadata
    └── <module>/             # 62+ feature modules (see below)
        ├── classes/
        ├── lwc/
        ├── triggers/
        ├── flows/
        └── objects/
verunaUnpackaged/             # Unpackaged org metadata
scripts/
├── pipeline/                 # CI/CD shell scripts (diff, manifest, deploy, scan)
└── apex/                     # Utility Apex scripts
.github/workflows/            # GitHub Actions: PR validation, dev/QA/prod deploy
sfdx-project.json
package.json
```

### Key Feature Modules

| Module | Purpose |
|---|---|
| `policyPipeline`, `cancellationPipeline`, `renewalPipeline` | Policy lifecycle management |
| `quotingTool`, `ratingAndQuoting`, `quoteAssist` | Quoting and rating workflows |
| `documentRequest`, `documentUpload` | Document management |
| `carrierLibrary`, `carrierAppointment` | Carrier management |
| `newBusiness`, `submission` | New business intake |
| `selectors/` | Centralized data access layer (30+ SOQL selector classes) |
| `shared/` | Common Apex utilities and helpers (43 files) |
| `lwcUtils/` | Reusable LWC base components (30+ components) |
| `networkFramework/` | HTTP callout utilities |
| `logging/` | Centralized logging framework |

External integrations: `briza`, `enigma`, `twilio`, `tinyUrl`.

---

## Prerequisites

- [Salesforce CLI (sf)](https://developer.salesforce.com/tools/salesforcecli) — `salesforce/cli:latest-full`
- Node.js >= 18, npm >= 9
- A connected Salesforce org (dev sandbox, QA stage, or scratch org)
- JWT-based auth configured for CI (see `.github/workflows/`)

---

## Local Setup

```bash
npm install            # install Prettier + Husky pre-commit hooks
sf org login web       # authenticate interactively (local dev)
```

---

## Build & Test

```bash
# Format Apex and LWC (also runs automatically on git commit via Husky)
npx prettier --write "**/*.{cls,trigger}"
npx prettier --write "**/*.{html,js,css,json,xml}"

# Run LWC unit tests (Jest)
npm run test:unit

# Run all Apex tests against connected org
sf apex run test --test-level RunLocalTests --wait 10

# Run a single Apex test class
sf apex run test --class-names RI_PolicyHelper_TEST --wait 10
```

---

## Deploy

```bash
# Deploy changed components to default org
sf project deploy start

# Deploy a specific module
sf project deploy start --source-dir force-app/main/<module-name>

# Check-only validation with tests (mirrors CI)
sf project deploy start --dry-run --test-level RunLocalTests

# Pull metadata from org
sf project retrieve start
```

---

## CI/CD Pipeline

All CI runs inside `salesforce/cli:latest-full` Docker containers on GitHub Actions. Secrets (JWT server key, consumer keys, usernames) are stored as GitHub Actions secrets — never in source.

| Trigger | Workflow | What it does |
|---|---|---|
| PR opened / updated | `pr-validation.yml` | Diff → manifest → PMD/ESLint scan → check-only deploy to validation org |
| Push to `develop` | `deploy-develop.yml` | Diff → manifest → flow cleanup → deploy to DEVORG |
| Push to `release/qa-*/**` | `deploy-qa-stages.yml` | Deploy to the matching QA stage org (A/B/D/M) |
| Push to `master` | `deploy-production.yml` | Build + manifest, then manual-approval gates for UAT and Production |

Pipeline scripts live in `scripts/pipeline/`:
- `diffGenerator.sh` — detects changed Salesforce files
- `generateManifest.sh` — builds `manifest/changed-components.xml`
- `codeScanner.sh` — runs PMD and ESLint
- `cleanupOldFlows.sh` — removes obsolete flow versions before deploy

---

## Branch Convention

| Branch pattern | Purpose |
|---|---|
| `develop` | Integration branch — all feature PRs target here |
| `feature/<ticket>` | Feature development |
| `bugfix/<ticket>` | Bug fixes |
| `release/qa-<name>/<version>` | QA stage deployments (amardeep, bijaya, dipika, monika) |
| `hotfix/<ticket>` | Production hotfixes |
| `master` | Production-ready; triggers UAT + Production deploy pipeline |

**Default branch is `develop`.** Open PRs against `develop`, not `main` or `master`.

---

## Code Conventions

- All custom Apex classes: `RI_` prefix (e.g. `RI_PolicySelector`, `RI_DocumentMapperController`)
- Test classes: `RI_<ClassName>_TEST`
- LWC components: `ri_` prefix (e.g. `ri_customCancellationTable`)
- Custom objects/fields: `VRNA__` managed package prefix
- Use `with sharing` on all controllers and selectors
- All SOQL must go through `selectors/` classes — no inline queries in controllers
- Bulk-safe Apex always: no SOQL or DML inside loops

See `CLAUDE.md` for full architecture, naming rules, and testing standards.

---

## Engineering Vault

Shared knowledge at `~/vaults/renegade`. This service's note: `~/vaults/renegade/services/salesforce-renegadevrna.md`. ADRs before architectural changes; runbooks for governor-limit incidents.
