# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Salesforce DX project for Renegade Insurance (package name: RenegadeVRNA), containing a comprehensive insurance platform with 62+ feature modules. The codebase uses a modular, feature-based architecture with Lightning Web Components (LWC) and Apex.

### Module-specific architecture docs

When working in a module that has its own `ARCHITECTURE.md`, read it first — it is the source of truth for that module's design, scheduling, data model, and known quirks.

- **Lifecycle Automation** — [`force-app/main/automation/ARCHITECTURE.md`](force-app/main/automation/ARCHITECTURE.md). Older `AUTOMATION_FEATURES.md` / `AUTOMATION_USER_GUIDE.md` / `EMAIL_TEMPLATE_COMPOSER_DOCUMENTATION.md` files in that folder are potentially stale; trust `ARCHITECTURE.md` over them.

## Development Commands

### Code Formatting

```bash
# Format Apex classes and triggers (runs automatically on pre-commit)
npx prettier --write "**/*.{cls,trigger}"

# Format all supported file types
npx prettier --write "**/*.{cls,trigger,html,js,css,json,xml}"
```

### Testing Commands

```bash
# Run LWC tests with Jest
npm run test:unit

# Run specific LWC test
npm run test:unit -- path/to/component/__tests__/

# Run Apex tests (via Salesforce CLI)
sf apex run test --test-level RunLocalTests --wait 10
```

### Salesforce CLI Operations

```bash
# Deploy to org
sf project deploy start

# Deploy specific source
sf project deploy start --source-dir force-app/main/<module-name>

# Pull source from org
sf project retrieve start

# Run single Apex test class
sf apex run test --class-names RI_ClassName_TEST --wait 10

# Validate deployment
sf project deploy start --dry-run --test-level RunLocalTests
```

## Code Architecture

### Modular Organization

The codebase follows a **feature-based modular architecture** under `force-app/main/` with 62+ modules:

**Business Domain Modules:**

- `cancellationPipeline`, `renewalPipeline`, `policyPipeline` - Policy lifecycle management
- `quotingTool`, `ratingAndQuoting`, `quoteAssist` - Quoting workflows
- `documentRequest`, `documentUpload` - Document management
- `carrierLibrary`, `carrierAppointment` - Carrier management
- `policyDrawer` - Policy detail viewer
- `newBusiness`, `submission` - New business workflows

**Technical Framework Modules:**

- `shared` - Common business logic and helpers (43 files)
- `utilities` - General-purpose utilities
- `lwcUtils` - Reusable LWC components (30+ components including base components)
- `controllers` - Apex controllers
- `selectors` - Data access layer with centralized SOQL queries (30+ selector classes)
- `networkFramework` - HTTP callout utilities
- `logging` - Centralized logging framework
- `customExceptions` - Custom exception types
- `default` - Core triggers and shared components (30 triggers)

Each module typically contains: `classes/`, `lwc/`, `triggers/`, `objects/`, `flows/` as needed.

### Naming Conventions

**Apex Classes:**

- Prefix: `RI_` (Renegade Insurance) for all custom classes
- Controllers: `RI_<Feature>Controller` (e.g., `RI_DocumentMapperController`)
- Services: `RI_<Feature>Service` (e.g., `RI_RNQ_Service`)
- Helpers: `RI_<Feature>Helper` (e.g., `RI_PolicyHelper`)
- Selectors: `RI_<Object>Selector` (e.g., `RI_PolicySelector`)
- DTOs: `RI_<Feature>DTO`
- Test classes: `RI_<ClassName>_TEST`

**Lightning Web Components:**

- Prefix: `ri_` for all custom components
- Pattern: `ri_<featureName>` or `ri_<ComponentPurpose>`
- Examples: `ri_customCancellationTable`, `ri_supersededPolicyDrawer`
- Base components in `lwcUtils/` may omit prefix: `baseDatatable`, `baseListbox`

**Custom Objects:**

- Managed package prefix: `VRNA__` (e.g., `VRNA__Policy__c`)
- Custom fields: `Field_Name__c`

### Architectural Patterns

**Apex Layer Separation:**

```text
LWC (@wire, imperative calls)
    ↓
Controllers (@AuraEnabled methods)
    ↓
Services (business logic)
    ↓
Helpers (utility functions)
    ↓
Selectors (data access)
    ↓
Database
```

**Key Patterns:**

1. **Selector Pattern (Data Access Layer):**
   - Located in `force-app/main/selectors/`
   - Centralized SOQL queries
   - CRUD/FLS security checks
   - Example: `RI_PolicySelector`, `RI_VehicleSelector`

2. **Controller Pattern:**
   - `@AuraEnabled(cacheable=true)` for read operations
   - Try-catch with `AuraHandledException` for error handling
   - Stateless methods for LWC communication

3. **Service Pattern:**
   - Stateless service classes for complex business logic
   - HTTP callout orchestration via `RI_HttpCalloutUtility`
   - Integration with external systems

4. **Helper Pattern:**
   - Shared utilities in `force-app/main/shared/`
   - Feature-specific helpers for reusable logic
   - Static utility methods

5. **DTO Pattern:**
   - Data encapsulation for API/LWC communication
   - Type safety and field mapping

**LWC Patterns:**

- Reactive properties with `@api`, `@track`, `@wire`
- Event-driven communication with `CustomEvent`
- Component composition with base components from `lwcUtils/`
- State persistence using localStorage for user preferences
- Lifecycle hooks: `connectedCallback()`, `renderedCallback()`, `disconnectedCallback()`

### Shared Dependencies

**Core modules used across features:**

- `shared/` - `RI_Utils`, `RI_PolicyHelper`, `RI_SFObjectDTO`
- `selectors/` - Data access for all modules
- `lwcUtils/` - `baseDatatable`, `tableService`, base components
- `networkFramework/` - `RI_HttpCalloutUtility` for external integrations
- `logging/` - Centralized logging framework

**External integrations:** `briza`, `enigma`, `twilio`, `tinyUrl` modules

## Code Quality Standards

### Security

- Use `with sharing` keyword on controllers and selectors
- Implement CRUD/FLS checks in selector classes
- Use `String.escapeSingleQuotes()` for dynamic SOQL
- Suppress PMD violations only with justification: `@SuppressWarnings('PMD.ApexCRUDViolation')`

### Formatting

- Prettier configuration in `.prettierrc`
- Print width: 120 for Apex/HTML, 80 for JavaScript
- Single quotes for JavaScript, tab width: 4 spaces
- Pre-commit hooks via Husky run formatting automatically

### Testing

- Test classes must follow `<ClassName>_TEST` convention
- Use `@testSetup` for test data creation
- Structure: Arrange → Test.startTest() → Act → Test.stopTest() → Assert
- Test positive cases, negative cases, null inputs, exceptions, and bulk operations
- Mock external callouts with `RI_HttpCalloutGenericMockImpl`

## Important Notes

### Package Configuration

- Package name: "RenegadeVRNA"
- No namespace (uses `RI_` prefix convention instead)
- API version: 59.0
- Main branch: `develop` (use for PRs, not `main`)

### Multi-Module Changes

When working across multiple modules:

1. Check dependencies in `shared/`, `selectors/`, and `lwcUtils/`
2. Run all affected tests after changes to shared utilities
3. Consider impact on feature modules that depend on modified base components

### Pipeline Components

For cancellation/renewal/policy pipeline features:

- Consistent table/drawer pattern across pipelines
- Use filtering, sorting, pagination utilities from `lwcUtils/tableService`
- Store user preferences (column widths, filters) in localStorage

### Working with Selectors

- Always use selector classes for SOQL queries (don't write inline queries in controllers)
- Add new query methods to existing selectors when possible
- Include CRUD/FLS security checks
- Define field sets at class level for reusability

### LWC Component Development

- Import base components from `lwcUtils/` for common patterns (datatables, modals, drawers)
- Use `tableService` for datatable operations
- Follow event-driven architecture for parent-child communication
- Persist user preferences in localStorage with a consistent key structure
