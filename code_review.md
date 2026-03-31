# Salesforce Veruna — Full Codebase Review

**Date:** 2026-03-04
**Scope:** Apex triggers, handlers, controllers, services, LWC components, batch/scheduler classes, test architecture

---

## Critical Findings (Fix Immediately)

### Triggers & Handlers

| # | Issue | File(s) | Impact |
|---|-------|---------|--------|
| 1 | **`TF_NoteTriggerHandler` referenced but doesn't exist** — `RI_NotesTrigger` will throw on every `RI_Notes__c` DML | `RI_NotesTrigger.trigger:8` | Runtime crash |
| 2 | **`isLateSubmission` NullPointerException** — null `Days_Between_Bind_Submit__c` crashes entire Policy trigger transaction | `TF_PolicyFieldUpdateService.cls:221` | Runtime crash |
| 3 | **6 objects have duplicate triggers** — Account, Policy, CallLog, PL_Schedule, Outreach (undefined execution order, split logic) | See [Duplicate Triggers](#duplicate-triggers-detail) | Data integrity |
| 4 | **`afterUndelete` registered but implementation commented out** — silently drops undelete events on Account/Policy | `TF_TriggerHandlerFactory.cls`, `AccountTrigger.trigger`, `PolicyTrigger.trigger` | Silent data loss |

### Controllers & Services

| # | Issue | File(s) | Impact |
|---|-------|---------|--------|
| 5 | **SOQL injection via string concatenation** — selectors build WHERE clauses by joining user-supplied strings | `RI_AccountSelector.cls:57-59`, `RI_PolicySelectorHelper.cls:21-22` | Security |
| 6 | **`fetchCarrierAttributes` accepts arbitrary SOQL string from LWC** — textbook SOQL injection | `RI_CarrierAttributeController.cls:44-61, 311` | Security |
| 7 | **Silent DML failure in `addAssets`** — catches exception, logs it, returns nothing to user | `RI_AddAccountAssetController.cls:36-39` | Data loss |
| 8 | **SOQL injection in `RI_AgencyObjectSharingBatch.start()`** — userId concatenated into dynamic query | `RI_AgencyObjectSharingBatch.cls:27-30` | Security |

### LWC

| # | Issue | File(s) | Impact |
|---|-------|---------|--------|
| 9 | **Hardcoded `'2 \| 4'` placeholder shipped to production** — users see fake policy/opportunity counts | `ri_PolicyAccountHeader.js:113-116` | Wrong data shown |
| 10 | **Inline DOM manipulation bypasses LWC reactivity** — merge field pills inserted via `document.createElement` | `ri_SmsTemplateBuilder.js:531-638`, `ri_EmailTemplateBuilder` | Re-render bugs, memory leaks |
| 11 | **Duplicate `setupDragAndDropRestrictions` definition** — second silently overwrites first, event listeners never cleaned up | `ri_SmsTemplateBuilder.js:67, 346` | Memory leak |

### Batch/Scheduler

| # | Issue | File(s) | Impact |
|---|-------|---------|--------|
| 12 | **SOQL in class field initializer** — crashes if `Veruna Admin` user doesn't exist | `RI_Policy_ChangeOwnerScheduler.cls:2-3` | Runtime crash |
| 13 | **4 SOQL queries per batch chunk** (same data re-queried every chunk) | `RI_PolicyRetentionForXDateScheduler.cls:36-64` | Governor limits |

---

## Important Findings (Should Fix)

### Architecture & Design Patterns

| # | Issue | Recommendation |
|---|-------|---------------|
| 14 | **`RI_ExceptionUtils` exists but is used by zero files** — meanwhile 182+ files throw `AuraHandledException` with ad-hoc formatting | Route all `catch (DmlException)` blocks through `RI_ExceptionUtils.extractUserFriendlyMessage()` |
| 15 | **`Test.isRunningTest()` guards disable ALL trigger logic during tests** (Account, Policy, Contact handlers) | Remove guards; use `TF_TriggerHandlerBase.bypass()` for specific test isolation |
| 16 | **No base batch class** — 13+ schedulers duplicate `finish()`, `execute(SchedulableContext)`, and `SaveResult` error logging | Create `RI_BaseBatch` abstract class |
| 17 | **`RI_SchedulerLogHelper` used by only 1 of 13 batch classes** — other 12 duplicate the same SaveResult loop | Adopt across all batch classes |
| 18 | **Selector has `@AuraEnabled`** — `RI_PolicySelector.getPoliciesByAccountId` couples data layer directly to LWC | Move to a controller; selectors should never be `@AuraEnabled` |
| 19 | **N+1 query in `RI_CallLogController`** — two queries for what should be one subquery | Collapse into single query with subselect |

### Redundancies & Reusability

| # | Issue | Recommendation |
|---|-------|---------------|
| 20 | **`ri_PoliciesWidget` and `ri_OpportunitiesWidget` are ~95% identical** (CSS, JS structure, tab logic) | Extract shared `listWidget` base component |
| 21 | **Two automation layout controllers (~800 + ~600 lines) with near-identical architecture** | Extract shared `automationUtils.js` module |
| 22 | **`ri_PolicyLayoutLeftSidebar` defines `setPolicyStatus` that shadows its own import** from `policyUtils` | Delete local method, use the imported one |
| 23 | **`RI_NotesController` has 5 methods with identical SELECT clauses** differing only in WHERE/LIMIT | Extract query builder with parameterized conditions |
| 24 | **`getCancellationText` and `getPendingCancellationText` have identical implementations** | Merge into one function |
| 25 | **Naming chaos: `Helper`, `Util`, `Service`, `Manager` used interchangeably** — e.g., `RI_CommAutomationSaveHelper` calls `RI_CommAutomationSaveUtil` | Adopt convention: `*Service` = business logic + DML, `*Selector` = queries, `*Util` = stateless helpers |
| 26 | **`TF_PolicyFieldUpdateServiceSecond`** — a 35-line class exists because someone didn't want to edit the first | Merge `updateFollowUpCount` into `TF_PolicyFieldUpdateService` |
| 27 | **Hardcoded org-wide email addresses** in `RI_EmailControllerHelper` | Query `OrgWideEmailAddress` dynamically |
| 28 | **Duplicate `VALID_STATUSES` constant** in both scheduler and its test class | Use `@TestVisible` to expose production constant |
| 29 | **Two change-owner scheduler tests with near-identical setup** (~40 lines each) | Extract user lookup/creation into `RI_TestUtility` |

### Controllers with Business Logic (Should Be Services)

| Controller | Lines | What It Does Inline |
|-----------|-------|-------------------|
| `RI_AgentAcquisitionFormController` | 250 | Account + Contact + Outreach insert, email dispatch |
| `RI_CommercialAccountCreationController` | 553 | Duplicate detection, NAICS upsert, Account + Contact + Task creation |
| `RI_NotesController` | 200+ | Note building, validation, insert, field population |

---

## Minor Findings

| # | Issue | File |
|---|-------|------|
| 30 | `RI_Account_RecordType_Initial_Trigger` entirely commented out but deployed | `RI_Account_RecordType_Initial_Trigger.trigger` |
| 31 | `RI_TaskTrigger` uses `TF_` framework but has `RI_` name prefix | `RI_TaskTrigger.trigger` |
| 32 | `::ng-deep` CSS (Angular-only) silently ignored in LWC | `ri_Activities.css:17-51` |
| 33 | `window.open` bypasses `NavigationMixin` | `ri_PoliciesWidget.js:215`, `ri_OpportunitiesWidget.js:192` |
| 34 | 1,040+ `console.log` statements across 177 LWC files | Codebase-wide |
| 35 | `@track` on primitive values (unnecessary since API v38+) | Multiple automation LWCs |
| 36 | `compareDatesDesc` exported but never used | `dateFormattingUtils.js:114-125` |
| 37 | `RI_TestUtility.createUser` sets `Alias` twice (second overwrites first) | `RI_TestUtility.cls:158-162` |
| 38 | `RI_CommAutomationLoadHelper.getAllAutomations` duplicate `isAccessible()` check | `RI_CommAutomationLoadHelper.cls:246-252` |
| 39 | Most batch jobs default to chunk size 200 — too aggressive given SOQL per chunk | Multiple scheduler classes |
| 40 | No bulk tests (200+ records) for any batch class | All batch test classes |
| 41 | `RI_PolicyRemarketScheduler_TEST` is a placeholder with zero real assertions | `RI_PolicyRemarketScheduler_TEST.cls` |
| 42 | `saveNoteRecord` inserts inside `validateNoteData` then re-sets fields on the already-saved record | `RI_NotesController.cls:100-130` |

---

## Duplicate Triggers Detail

| Object | Trigger A | Trigger B | Overlapping Events | Status |
|--------|-----------|-----------|-------------------|--------|
| **Account** | `RI_AccountTrigger` → `RI_Account` (phone normalization) | `AccountTrigger` → `TF_AccountTriggerHandler` (field updates) | before insert, before update, after insert, after update | Logic split across both; undefined execution order |
| **Policy** | `RI_PolicyTrigger` → `RI_Policy` (duplicate ID, lost date, risk address, consent) | `PolicyTrigger` → `TF_PolicyTriggerHandler` (field updates) | before insert, after insert, before update, after update | Neither trigger alone is complete |
| **CallLog** | `RI_CallLogTrigger` → `RI_CallLog` (all real logic) | `CallLogTrigger` → `TF_CallLogTriggerHandler` (entirely commented out) | after insert, after update | TF trigger is inert overhead |
| **PL_Schedule** | `RI_ScheduleTrigger` → `RI_Schedule` | `RI_PLScheduleTrigger` → `RI_PLScheduleHandler` (mortgagee sync) | before update, after insert, after delete | Different purposes, no coordination |
| **Outreach** | `RI_Outreach_HandleFormsTrigger` (after insert) | `RI_Outreach_Link_Email_To_Client_Trigger` (after update) | None currently | Violates one-trigger-per-object convention |
| **Account** (3rd) | `RI_Account_RecordType_Initial_Trigger` (entirely commented out) | — | — | Dead trigger still deployed |

**Resolution:** Migrate all logic into the `TF_` framework (one trigger per object), then delete the `RI_*Trigger` files. See [Priority Execution Order](#priority-execution-order) for sequencing.

---

## Recommended Design Patterns

### 1. Trigger Framework (Already Started — Complete It)

The `TF_` framework (Interface -> Abstract Base -> Factory Dispatcher) is well-designed. Complete the migration:

```
{Object}Trigger (one per object)
  -> TF_TriggerHandlerFactory.execute()
    -> TF_{Object}TriggerHandler (extends TF_TriggerHandlerBase)
      -> TF_{Object}FieldUpdateService (field mutations)
      -> TF_{Object}ValidationService (validation rules)
      -> TF_{Object}NotificationService (emails, notifications)
```

**What's done well:** `TF_TriggerScopeUtils.getScopeRecords()` with `FieldChangeMode` enum eliminates repetitive `oldMap.get(id).field != newRecord.field` boilerplate. `TF_ChangeRequestTriggerHandler` wraps service calls in try-catch with structured logging — standardize this across all handlers.

### 2. Service Layer Pattern

```
LWC
  -> @AuraEnabled Controller (thin, 2-5 lines per method)
    -> Service (business logic, DML, transaction management)
      -> Selector (all SOQL, no DML, no @AuraEnabled)
      -> Utility (stateless helpers)
```

**Good examples already in codebase:**
- `RI_AgencyCodeLookupController` -> `RI_BillingCompanyService` (clean delegation)
- `RI_CommAutomationCoreController` -> `RI_CommAutomationSaveHelper` / `RI_CommAutomationLoadHelper`

**Bad examples to refactor:**
- `RI_AgentAcquisitionFormController` (250 lines of inline DML)
- `RI_CommercialAccountCreationController` (553 lines of inline business logic)
- `RI_NotesController` (insert hidden inside validation method)

### 3. Abstract Base Batch

```apex
public abstract class RI_BaseBatch implements Database.Batchable<SObject>, Schedulable {

    protected virtual Integer getBatchSize() { return 50; }

    public void execute(SchedulableContext sc) {
        Database.executeBatch(this, getBatchSize());
    }

    public virtual void finish(Database.BatchableContext bc) {
        Logger.info(getClassName() + ' batch completed');
        Logger.saveLog();
    }

    protected void logErrors(List<Database.SaveResult> results) {
        for (Database.SaveResult r : results) {
            if (!r.isSuccess()) {
                for (Database.Error err : r.getErrors()) {
                    Logger.error(err.getMessage());
                }
            }
        }
        Logger.saveLog();
    }

    private String getClassName() {
        return String.valueOf(this).split(':')[0];
    }
}
```

This would reduce each scheduler by 15-25 lines and enforce batch size discipline.

### 4. Error Handling Convention

Wire all catch blocks through the existing (but unused) `RI_ExceptionUtils`:

```apex
// Instead of ad-hoc:
throw new AuraHandledException(e.getMessage());

// Use the existing utility:
throw RI_ExceptionUtils.throwAuraHandledException(
    RI_ExceptionUtils.extractUserFriendlyMessage(dmlEx)
);
```

### 5. LWC Composition

- Extract `listWidget` base component for Policies/Opportunities widget pattern
- Extract `automationLayoutBase.js` shared module for automation layouts
- Model template builder merge fields as reactive tracked state, not DOM manipulation
- Use `NavigationMixin.Navigate` exclusively for record navigation
- Adopt convention: `@track` only for objects/arrays needing deep reactivity

### 6. Naming Conventions

| Suffix | Purpose | Example |
|--------|---------|---------|
| `*Service` | Business logic with DML | `RI_CommercialAccountService` |
| `*Selector` | Query-only, no DML, no `@AuraEnabled` | `RI_PolicySelector` |
| `*Controller` | Thin `@AuraEnabled` methods, delegates to services | `RI_CommercialAccountController` |
| `*Util` / `*Utils` | Stateless pure functions | `RI_AddressUtility`, `RI_ExceptionUtils` |
| `*Helper` | Internal implementation detail (not cross-class) | `RI_EmailControllerHelper` |
| `*Batch` / `*Scheduler` | Batch/schedulable classes | `RI_PolicyActiveFlagScheduler` |

---

## What Is Done Well

### Apex
- **`TF_` trigger framework** — clean Strategy + Template Method pattern with reusable `TF_TriggerScopeUtils`
- **`TF_PolicyFieldUpdateService`** — small named methods, single responsibility, SOQL isolated in private query methods with FLS checks
- **Automation module** (`RI_CommAutomation*`) — excellent decomposition: separate classes for save, load, validation, scheduling, email, SMS, task, and user activation
- **`RI_BillingCompanyService` / `RI_PolicyService`** — proper controller-to-service delegation pattern
- **Selector layer** (`force-app/main/selectors/`) — 12+ selectors established, just needs wider adoption
- **FLS enforcement** — consistent use of `WITH SECURITY_ENFORCED` and `Schema.sObjectType.isAccessible()` checks
- **`RI_ExceptionUtils`** — well-designed DML error parsing (just needs to be wired in)

### LWC
- **`policyUtils` module** — textbook LWC service module with barrel exports (`dateFormattingUtils`, `policyStatusUtils`, `policySortingUtils`)
- **`genericCacheUtils` factory** — reusable Platform Cache -> localStorage fallback
- **`ri_PolicyLayoutLeftSidebar`** — correct "smart parent / dumb child" data-fetching orchestrator
- **`cancellationPipelineDatatable`** — proper custom type extension of `LightningDatatable`
- **`commercialAccountCreate`** — clean `buildRequest()` form-to-payload mapping with duplicate detection flow

### Batch/Test
- **`RI_PolicyActiveFlagScheduler`** — clear single-responsibility helpers, partial success with `Database.update(..., false)`
- **`RI_RenewPolicyScheduler`** — mature design: `Database.Stateful`, lazy transient services, per-policy failure tracking, actionable finish report
- **`RI_PolicyRenewalReminderScheduler`** — inner-class decomposition (`EmailProcessingData`, `PolicyQueryCriteria`, `EmailValidator`, `EmailBuilder`)
- **`RI_TestUtility`** — broad shared factory covering accounts, policies, users, agencies, goals, events, tasks, and automation data
- **`RI_PartnerStageScheduler_TEST`** — behavior-focused testing with distinct data states and specific transition assertions

---

## Priority Execution Order

| Priority | Items | Risk | Effort |
|----------|-------|------|--------|
| **P0 — Immediate** | #1 (missing handler), #2 (NPE), #5-6 (SOQL injection), #8 (batch injection), #12 (SOQL in constructor) | Production crashes / security vulnerabilities | Low-Medium |
| **P1 — This Sprint** | #7 (silent DML), #9 (fake data), #10-11 (DOM/memory leak), #13 (governor limits), #15 (test guards) | Data loss / incorrect UX / test quality | Medium |
| **P2 — Next Sprint** | #3-4 (trigger consolidation), #14 (ExceptionUtils adoption), #16-17 (base batch), #18-19 (selector/N+1) | Architecture debt | High |
| **P3 — Incremental** | #20-29 (redundancy reduction), service layer extraction for fat controllers | Maintainability | High |
| **P4 — Hygiene** | #30-42 (minor fixes, console.log cleanup, naming conventions) | Code quality | Low |
