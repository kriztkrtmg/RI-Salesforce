# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Salesforce DX project for Renegade Insurance (package: **RenegadeVRNA**). Comprehensive insurance platform with 62+ feature modules under `force-app/main/`, built with Lightning Web Components and Apex. Uses a modular, feature-based architecture.

## Renegade Engineering Vault

Shared engineering knowledge lives at `~/vaults/renegade` (Obsidian + Git). Read it before architectural changes, incident response, or unfamiliar onboarding.

- Service notes: `~/vaults/renegade/services/`
- ADRs: `~/vaults/renegade/adrs/`
- Runbooks: `~/vaults/renegade/runbooks/`
- Incidents: `~/vaults/renegade/incidents/`

This service's vault note: `~/vaults/renegade/services/salesforce-renegadevrna.md` — create if missing; update when architecture, ownership, or operational profile changes. New architectural decisions go in `~/vaults/renegade/adrs/` before implementation. Apex governor-limit playbooks belong in `~/vaults/renegade/runbooks/`.

## Development Commands

```bash
# Format (runs automatically on pre-commit via Husky)
npx prettier --write "**/*.{cls,trigger}"

# Run LWC unit tests
npm run test:unit

# Apex tests
sf apex run test --test-level RunLocalTests --wait 10
sf apex run test --class-names RI_ClassName_TEST --wait 10

# Deploy
sf project deploy start
sf project deploy start --source-dir force-app/main/<module>

# Validate (check-only)
sf project deploy start --dry-run --test-level RunLocalTests

# Pull from org
sf project retrieve start
```

## Architecture

### Modular Structure (`force-app/main/`)

**Business Domain Modules:** `cancellationPipeline`, `renewalPipeline`, `policyPipeline`, `quotingTool`, `ratingAndQuoting`, `quoteAssist`, `documentRequest`, `documentUpload`, `carrierLibrary`, `carrierAppointment`, `newBusiness`, `submission`, `policyDrawer`, and 49+ more.

**Technical Framework Modules:** `shared` (common logic, 43 files), `utilities`, `lwcUtils` (30+ base components), `controllers`, `selectors` (30+ SOQL classes), `networkFramework`, `logging`, `customExceptions`, `default` (30 triggers).

**External Integrations:** `briza`, `enigma`, `twilio`, `tinyUrl`.

### Apex Layer Separation

```
LWC → Controllers (@AuraEnabled) → Services → Helpers → Selectors → Database
```

### Naming Conventions

- Apex classes: `RI_` prefix — e.g. `RI_PolicyHelper`, `RI_PolicySelector`, `RI_DocumentMapperController`
- Test classes: `RI_<ClassName>_TEST`
- LWC components: `ri_` prefix — e.g. `ri_customCancellationTable`
- Custom objects/fields: `VRNA__` managed package prefix

### Key Patterns

- **Selectors** (`selectors/`): All SOQL queries go here — centralized, with CRUD/FLS checks. Never write inline queries in controllers.
- **Controllers**: `@AuraEnabled(cacheable=true)` for reads; try-catch with `AuraHandledException` for errors.
- **Services**: Stateless business logic and HTTP callout orchestration via `RI_HttpCalloutUtility`.
- **LWC**: Use `lwcUtils/` base components (`baseDatatable`, `tableService`). Store user preferences in localStorage. Event-driven parent-child communication.

## Code Quality

- `with sharing` on all controllers and selectors; CRUD/FLS checks in selectors
- `String.escapeSingleQuotes()` for dynamic SOQL; PMD suppressions require justification
- Prettier print width: 120 for Apex/HTML, 80 for JS; tab width: 4 spaces
- Test structure: `@testSetup` → `Test.startTest()` → Act → `Test.stopTest()` → Assert
- Test positive, negative, null, exception, and bulk (200-record) cases
- Mock external callouts with `RI_HttpCalloutGenericMockImpl`

## Package Configuration

- Package: `RenegadeVRNA` | No namespace | API version: 59.0
- Default branch: `develop` — target all PRs here, not `main`

## When to Update the Vault

- New cross-cutting architectural decision → ADR before implementation
- Governor limit incident or playbook → `~/vaults/renegade/runbooks/`
- Production incident → `~/vaults/renegade/incidents/`
- Architecture or ownership change → update `services/salesforce-renegadevrna.md`
