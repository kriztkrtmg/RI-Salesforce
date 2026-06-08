# Lifecycle Automation — Architecture Reference (v2)

> **Status**: Living document. This is the source of truth for how the Automation module works.
> **Last verified against code**: 2026-06-03 (biz-days catch-up window feature shipped)
> **Supersedes (treat as potentially stale)**: `AUTOMATION_FEATURES.md`, `AUTOMATION_USER_GUIDE.md`, `EMAIL_TEMPLATE_COMPOSER_DOCUMENTATION.md` in this folder. Verify against code before trusting anything in those files.
> **Maintenance protocol**: when any file under `force-app/main/automation/` is added/renamed/deleted, or when a non-trivial behavior changes, update the affected section here in the same PR and bump the "Last verified" date. Add a row to the [Maintenance Log](#15-maintenance-log).

---

## Table of contents

1. [What this module does](#1-what-this-module-does)
2. [Entry point](#2-entry-point)
3. [Data model](#3-data-model)
4. [Layered architecture](#4-layered-architecture)
5. [Apex classes by responsibility](#5-apex-classes-by-responsibility)
6. [LWC components](#6-lwc-components)
7. [Async execution engine](#7-async-execution-engine)
8. [Scheduling mechanism](#8-scheduling-mechanism)
9. [Channel resolution: Email / SMS / Task](#9-channel-resolution-email--sms--task)
10. [Eligibility & filtering pipeline](#10-eligibility--filtering-pipeline)
11. [Logging & observability](#11-logging--observability)
12. [Known quirks / non-obvious behavior](#12-known-quirks--non-obvious-behavior)
13. [How to extend](#13-how-to-extend)
14. [End-to-end flow diagram](#14-end-to-end-flow-diagram)
15. [Maintenance log](#15-maintenance-log)

---

## 1. What this module does

Lets admins and agency managers configure scheduled "Communication Automations" that, on a cron schedule, find target records (Policies, Accounts, or Policy-Change Endorsements) matching a no-code condition builder and fan out **emails (Salesforce Messaging)**, **SMS (Twilio)**, and/or **Tasks** to recipients tied to those records. Subscribers (per-user activations) opt into automations, automations are organized into a Lifecycle / Period / Sub-Menu taxonomy (Sales / New Business / Retention / Renewed / Service / Events), and every run writes to `RI_Log__c` for observability.

---

## 2. Entry point

**Custom tab**: `Lifecycle_Automation_Tab` ([tabs/Lifecycle_Automation_Tab.tab-meta.xml](tabs/Lifecycle_Automation_Tab.tab-meta.xml)) — uses LWC-as-tab and loads `ri_LifecycleAutomationLayout` directly. **No Aura wrapper, no Visualforce.**

```xml
<lwcComponent>ri_LifecycleAutomationLayout</lwcComponent>
```

**Boot sequence** (in [lwc/ri_LifecycleAutomationLayout/ri_LifecycleAutomationLayout.js](lwc/ri_LifecycleAutomationLayout/ri_LifecycleAutomationLayout.js)):

1. `connectedCallback()` → `loadAllAutomations()` calls Apex `RI_CommAutoUserActivationController.getAutomationsForUser()`.
2. Each returned wrapper is enriched in JS with derived properties (channels, accent color, status icon, schedule label, permission flags).
3. `loadCountsForCurrentLifecycle()` lazily fetches record counts, run counts, log summaries, and subscriber counts for the *currently visible* lifecycle slice only.

**LWC ↔ Apex contract** — every hop is a thin `@AuraEnabled` controller method:

| Purpose                       | Apex method                                                                  |
| ----------------------------- | ---------------------------------------------------------------------------- |
| List automations + my status  | `RI_CommAutoUserActivationController.getAutomationsForUser`                  |
| Subscribe / unsubscribe me    | `RI_CommAutoUserActivationController.toggleUserAutomation`                   |
| Subscribers / counts          | `RI_CommAutoUserActivationController.{getAutomationSubscribers,getSubscriptionCounts}` |
| Start / stop / delete         | `RI_CommAutomationLifecycleController.{startAutomation,stopAutomation,deleteAutomation}` |
| Save / load / update config   | `RI_CommAutomationCoreController.{saveAutomation,loadAutomation,updateAutomation}` |
| Record counts (per tile)      | `RI_CommAutomationDashboardController.getAutomationRecordCountsForSection`   |
| Run history & summaries       | `RI_CommAutomationLogController.{getAutomationLogs,getAutomationRunCounts}`  |
| Audit log (config-history)    | `RI_AutomationAuditLogController`                                            |

---

## 3. Data model

```
                        ┌────────────────────────────────────┐
                        │  Communication_Automation__c       │  (the config — parent)
                        └──────────────┬─────────────────────┘
                                       │ 1
              ┌────────────────────────┼─────────────────────────────────┐
              ▼ N                      ▼ N                               ▼ N
    ┌─────────────────────┐   ┌──────────────────┐               ┌──────────────────┐
    │ Email_Automation__c │   │ SMS_Automation__c│               │Task_Automation__c│
    └─────────────────────┘   └──────────────────┘               └──────────────────┘

    Communication_Automation_User_Activation__c   →  per-user subscription
    Skipped_Automation__c                          →  "this record was already processed today"
    Lifecycle_Question__c                          →  vocabulary for the no-code condition builder
```

### `Communication_Automation__c` — the parent / config

Located at [objects/Communication_Automation__c/](objects/Communication_Automation__c/). Drives all behavior.

| Field                     | Drives                                                              |
| ------------------------- | ------------------------------------------------------------------- |
| `Lifecycle_Stage__c`      | Top-level taxonomy bucket (Sales / New Business / Retention / Renewed / Service / Events) |
| `Period__c`, `Sub_Menu__c`| Sub-buckets — values currently hard-coded in the LWC, see §12      |
| `Target_Object__c`        | `Account` / `VRNA__Policy__c` / `VRNA__Change_Request_Endorsement__c` / `Contact` / `Holiday`. The drawer's UI allowlist (`objectTypeOptions` in `ri_LifecycleAutomationDrawer.js`) only exposes the first three; Contact / Holiday are picklist-valid for the new mapping rows but hidden from the drawer until Phase 2 wires up Birthday / Holiday execution. |
| `Where_Clause__c`         | Generated by the condition builder; fed into dynamic SOQL          |
| `Target_Agencies__c`, `Target_Producers__c` | Multi-select scoping filter (semicolon-delimited Ids) |
| `Schedule_Frequency__c`   | Picklist actually contains only `Once` + `Daily` today (with `Daily` as default). Apex helpers reference `Weekly` / `Monthly` / `On Demand` in dead-code branches; if you need those, add the picklist values explicitly. |
| `Execution_Time__c`       | DateTime; cron derives hour & minute from this. New drawer sets it via the **Send Email At** combobox (15-minute slots, picked time interpreted in user's SF TZ). Legacy modal still uses datetime-local input. |
| `Biz_Days_From_Anchor__c` | Per-record offset in business days from the lifecycle anchor date. Resolved at runtime via `Lifecycle_Stage_Mapping__c` (anchor field + Direction). `null` = no biz-day filter applied (legacy automations); `0` = anchor day; `N` = N biz days after (FROM) or before (BEFORE) the anchor. Weekends skipped; holidays not yet (Phase 2). |
| `Next_Execution_Time__c`  | Reconciled from `CronTrigger.NextFireTime` after `System.schedule` |
| `Last_Execution_Time__c`  | Set in batch `finish()`                                            |
| `Is_Active__c`            | Master on/off — gates every step in the pipeline                   |
| `Job_Id__c`               | The CronTrigger Id from `System.schedule`                          |
| `Type__c`                 | `Custom` / `Library` / `System Automation` (controls who can edit/toggle) |
| `Role__c`                 | (UI filter)                                                        |
| `OwnerId`                 | Standard owner — non-admins can only toggle/edit their own         |
| `Description__c`          |                                                                    |

### Channel children (each has a master-detail-style lookup `Communication_Automation__c`)

| Object                   | Fields of note                                                                                       |
| ------------------------ | ---------------------------------------------------------------------------------------------------- |
| `Email_Automation__c`    | `Email_Template__c`, `Sender_Type__c`, `Recipient_Type__c`, `Contact_Field__c`                       |
| `SMS_Automation__c`      | `SMS_Template__c`, `Recipient_Type__c`, `Custom_Message__c`                                          |
| `Task_Automation__c`     | `Task_Subject__c`, `Task_Type__c`, `Task_Priority__c`, `Assignee_Type__c`, `Assignee_Queue__c`, `Due_Date_Literal__c`, `Due_Date_Value__c`, `Dynamic_Days__c`, `Task_Description__c`, `Task_Record_Type__c` |

### Supporting objects

| Object                                          | Purpose                                                                                          |
| ----------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `Communication_Automation_User_Activation__c`   | Per-user subscription. Fields: `User__c`, `Filter_Type__c` (Producer/Agency/Branch), `Is_Active__c`, `Agency__c`, `Branch__c` |
| `Skipped_Automation__c`                         | Idempotency ledger. Fields: `Target_Record_ID__c`, `Next_Execution_Date__c`, `Active__c`, `Target_Record_Type__c` |
| `Lifecycle_Question__c`                         | Condition-builder vocabulary. Fields: `Object_Type__c`, `Field_Name__c`, `Type__c`, `Picker_Condition_JSON__c`, `Picklist_Values__c`, `Sort_Order__c` |

---

## 4. Layered architecture

```
   LWC (@wire / imperative)                          ri_LifecycleAutomationLayout
        │                                             ri_LifecycleAutomationDrawer
        ▼                                             …
   @AuraEnabled controllers (thin facade)            RI_CommAutomation*Controller
        │
        ▼
   Service / Helper (business logic)                 RI_CommAutomation*Helper / *Util
        │
        ▼
   Async engine (Scheduler / Batch)                  RI_CommAutomationScheduler
                                                     RI_CommAutomationImmediateBatch
        │
        ▼
   Channel handlers (Email / SMS / Task)             RI_CommAutomationEmail*
                                                     RI_CommAutomationSMS* / RI_SMS*
                                                     RI_CommAutomationTask* / RI_*Assignee
        │
        ▼
   Database  +  external services                    Communication_Automation__c (+ children)
                                                     Salesforce Messaging
                                                     Twilio (TwilioSF managed pkg)
                                                     Tasks (standard object)
```

**Patterns observed:**

1. **Strategy pattern** — [RI_CommAutomationTaskAssignee.cls](classes/RI_CommAutomationTaskAssignee.cls) defines an `AssigneeResolver` interface with implementations for `RecordOwner`, `PrimaryProducer`, `AccountManager`, `CSR`, `Queue`, dispatched via a Map keyed on `Assignee_Type__c`.
2. **Template Method** — [RI_FieldOptionsBase.cls](classes/RI_FieldOptionsBase.cls) is abstract; `RI_AccountFieldOptions`, `RI_PolicyFieldOptions`, `RI_ChangeRequestEndorsementFieldOptions` plug in.
3. **Facade / thin controller** — `RI_CommAutomationCoreController` (~50 lines) and `RI_CommAutomationLifecycleController` (~38 lines) just delegate to helpers.
4. **DTO** — `RI_CommAutomationWrapperHelper.AutomationData` is the single payload between LWC and Apex; `AutomationWithUserStatus` is the read-side DTO.
5. **Bulk pre-collection** — `collectBulkData()` builds maps (`orgWideEmailMap`, `producerUserMap`, `accountManagerUserMap`, `accountContactsMap`) once per batch chunk so per-record processing becomes map lookups, not SOQL.
6. **Idempotency ledger** — `RI_Log__c` rows with `Status='Success'` + `Action IN ('Email Sent','SMS Sent','Task Created')` are queried by `RI_CommAutomationProcessedFilter.filterAlreadyProcessed` (called from both the scheduler runtime and the dashboard counts path) to ensure a record processed in the current period isn't reprocessed. The biz-days catch-up branch added 2026-06-03 (see §12) extends this with anchor-keyed dedup. `Skipped_Automation__c` is a separate, manual user-toggle table — *not* the idempotency mechanism, despite the name.

---

## 5. Apex classes by responsibility

The module has ~101 Apex classes. Grouped:

### Controllers (`@AuraEnabled` facade — thin)

| Class                                          | Surface |
| ---------------------------------------------- | ------- |
| `RI_CommAutomationCoreController`              | save / load / update |
| `RI_CommAutomationLifecycleController`         | start / stop / delete |
| `RI_CommAutoUserActivationController`          | per-user subscriptions |
| `RI_CommAutomationDashboardController`         | record counts (per tile) |
| `RI_CommAutomationLogController`               | run history / counts |
| `RI_CommAutomationOptionsController`           | picklist + template option lookups |
| `RI_CommAutomationValidationController`        | save-time validation |
| `RI_AutomationAuditLogController`              | config-change history |
| `RI_OnboardingAutomationController`            | onboarding-specific entry points |
| `RI_OnboardingSequenceController`              | onboarding sequence UI |
| `RI_LifecycleQuestionAnswerController`         | condition builder Q&A |
| `RI_EmailTemplateBuilderController`            | template builder |
| `RI_SmsTemplateBuilderController`              | template builder |

### Save / Load helpers

| Class                                          | Role |
| ---------------------------------------------- | ---- |
| `RI_CommAutomationSaveHelper`                  | top-level save/update orchestration |
| `RI_CommAutomationSaveUtil`                    | record building, parsing, self-activation, validation. New `resolveDailyExecutionTime` detects bare-HH:mm vs ISO and routes the bare format around `convertToUtc` (see §12 #2 / #16). |
| `RI_CommAutomationRelatedRecordsHelper`        | Email/SMS/Task child INSERT |
| `RI_CommAutomationSchedulingHelper`            | scheduling-update branch on edit |
| `RI_CommAutomationLoader`, `RI_CommAutomationLoadHelper` | reads with sub-queries |
| `RI_CommunicationAutomationDataHelper`         | update related automations |

### Lifecycle (start/stop/delete)

| Class                                  | Role |
| -------------------------------------- | ---- |
| `RI_CommAutomationLifecycleHelper`     | implements start/stop/delete with CronTrigger management |

### Async execution

| Class                                       | Role |
| ------------------------------------------- | ---- |
| `RI_CommAutomationScheduler`                | `Schedulable` + `Database.Batchable<sObject>` + `Database.Stateful` (recurring) |
| `RI_CommAutomationImmediateBatch`           | `Database.Batchable<sObject>` + `Database.Stateful` ("Run Now" / single record) |
| `RI_CommAutomationSchedulerProcessor`       | record filtering & dispatch |
| `RI_CommAutomationBatchProcessor`           | shared bulk-processing functions |
| `RI_CommAutomationProcessingHelper`         | per-record processing, builds email/task/SMS payloads |
| `RI_CommAutomationSchedulerUtils`           | cron build, `System.schedule`, `System.abortJob` |
| `RI_CommAutomationSchedulerHelper`          | target-query building, CronTrigger lookup. New `applyBizDaysAnchorCondition` resolves the per-record `Biz_Days_From_Anchor__c` against `Lifecycle_Stage_Mapping__c` and appends a `TODAY_BIZ_DAYS_PLUS/MINUS_N` literal (see §12 #14). Wired into both `buildTargetQuery` here AND `RI_CommunicationAutomationDataHelper.buildRecordsQueryForAutomation` for dashboard parity. |

### Channel: Email

`RI_CommAutomationEmailHelper`, `RI_CommAutomationEmailHelperUtils`, `RI_CommAutomationEmailMessageBuilder`, `RI_CommAutomationEmailProcessor`, `RI_CommAutomationEmailTemplateHelper`, `RI_EmailPreviewDetailsUtil`, `RI_EmailPreviewHelper`, `RI_EmailTemplateCreationHelper`, `RI_EmailTemplateException`, `RI_EmailTemplateFolderUtility`, `RI_UserFolderUtility`.

### Channel: SMS

`RI_CommAutomationSMSHelper`, `RI_CommAutomationSMSTemplateHelper`, `RI_SMSEventCreator`, `RI_SMSMessageResolver`, `RI_SMSPhoneNumberResolver`. Transport: `TwilioSF.TwilioSendSMS` (managed package).

### Channel: Task

`RI_CommAutomationTaskHelper`, `RI_CommAutomationTaskAssignee` (Strategy interface + 5 resolvers), `RI_OwnerAssignee`, `RI_PrimaryProducerAssignee`, `RI_AccountManagerAssignee`, `RI_CSRAssignee`, `RI_QueueAssignee`.

### Filtering / eligibility

| Class                                      | Role |
| ------------------------------------------ | ---- |
| `RI_CommAutomationEligibilityHelper`       | producer/branch eligibility flags |
| `RI_CommAutomationUserFilterHelper`        | per-user activation filter |
| `RI_SkippedAutomationHandler`              | onboarding check + bulk skip-record management |
| `RI_SkippedAutomationHelper`               | end-of-run cleanup |
| `RI_CommAutomationRecordFilterUtil`        | record-level filters |

### Field/data extraction

| Class                                                  | Role |
| ------------------------------------------------------ | ---- |
| `RI_CommAutomationDataBuilder`                         | dynamic field-list builder for SOQL |
| `RI_CommAutomationFieldBuilder`                        | safe-system-fields list |
| `RI_CommAutomationFieldDefinitions`                    | field metadata constants |
| `RI_AccountFieldExtractor`, `RI_PolicyFieldExtractor`  | per-object field readers |
| `RI_PolicyChangeEndorsementExtractor`, `RI_RelationshipFieldExtractor` | … |
| `RI_FieldOptionsBase` (abstract) + `RI_AccountFieldOptions`, `RI_PolicyFieldOptions`, `RI_ChangeRequestEndorsementFieldOptions` | Template Method for picklist/option lists |
| `RI_FieldMerger`, `RI_FieldMergerHelper`               | merge-field resolution |
| `RI_CommunicationAutomationFieldHelper`                | field-level helpers |
| `RI_CommAutomationFieldDefinitions`                    | constants |

### Logging

| Class                                  | Role |
| -------------------------------------- | ---- |
| `RI_CommAutomationLoggingHelper`       | writes `RI_Log__c` rows for email/task/SMS results |
| `RI_CommAutomationLogUtility`          | helpers |

### Misc / utilities

`RI_CommunicationAutomationUtils`, `RI_CommunicationAutomationDateUtils`, `RI_CommunicationAutomationRecordHelper`, `RI_CommAutomationAnalyzer`, `RI_CommAutomationDashboardHelper`, `RI_CommAutomationException`, `RI_RecordTypeHelper`, `RI_TemplateFilterUtil`, `RI_TemplateValidationHelper`, `RI_OnboardingSequenceHelper`, `RI_OnboardingSequenceUtils`, `RI_LifecycleQuestionAnswerHelper`, `RI_AutomationAuditLogHelper`, `RI_CommAutoRelatedRecordHandler`.

---

### Two surfaces, two filter semantics

The module surfaces automations in two places, and they apply *different* visibility rules. Easy to confuse.

| Surface                                  | Component                          | Source                                 | What it shows |
| ---------------------------------------- | ---------------------------------- | -------------------------------------- | ------------- |
| **Lifecycle Automation tab** (org-wide)  | `ri_LifecycleAutomationLayout`     | `Lifecycle_Automation_Tab.tab-meta.xml`| All automations the current user is allowed to see. "Next target records" pill counts records that would fire — applies user-activation filter against **the record's primary producer**. `System Automation` admin-owned bypasses the filter. Includes inactive automations. |
| **Policy / Account record page → "Automations" tab** | `ri_OnboardingSequence` | Embedded in `RI_CAO_Written_Page` / `RI_CAO_Prospective_Page` / `RI_CAO_Remarket_Page` flexipages | Automations with `Is_Active__c = TRUE` AND `Schedule_Frequency__c != 'Immediate'` AND (current user owns OR is subscribed). Filter is keyed on **the viewer**, not the record's producer. Inactive automations are not shown at all. No `System Automation` bypass. |

Practical implication: an automation can show up on the lifecycle dashboard but not on a specific Policy's Automations tab (because it's inactive, or you're not subscribed and don't own it), and vice versa. When debugging "why doesn't this show on policy X but does on the dashboard?" — start with `Is_Active__c` and your subscription status.

## 6. LWC components

26 components. Hierarchy:

```
ri_LifecycleAutomationLayout                       ← entry (the tab)
  ├── ri_LifecycleAutomationDrawer                 ← create / edit / clone / view
  │     ├── ri_BasicInfoSection
  │     ├── ri_ConditionBuilderSection
  │     ├── ri_LifecycleQuestionAnswerFramework
  │     ├── ri_CommunicationTypesSection
  │     ├── ri_PermissionSection
  │     ├── ri_EmailTemplateBuilderModal     → ri_EmailTemplateBuilder
  │     ├── ri_SmsTemplateBuilderModal       → ri_SmsTemplateBuilder
  │     └── ri_TaskDueDateModal
  ├── ri_AddAutomationModal                  ← legacy quick-add modal (4,480 lines, refactor candidate)
  ├── ri_AutomationPreview                   ← preview rendered email/SMS/task with merge fields
  ├── ri_AutomationRecordsModal              ← records that match Where_Clause
  ├── ri_AutomationSubscribersModal          ← who's subscribed
  ├── ri_AutomationLogHistoryModal           ← run history
  ├── ri_AutomationAuditLogModal             ← config-change history
  ├── ri_LifecycleQuestionManagerModal       ← admin: manage condition vocabulary
  ├── ri_CommunicationAutomationLayout       ← alternate layout component
  ├── ri_OnboardingSequence                  ← onboarding-specific flow
  └── ri_CustomToggle                        ← reusable toggle primitive
```

**State management:** the Layout owns `allAutomations` (denormalized after enrichment) and lifecycle/filter selection. No LDS for the main list — imperative `await getAutomationsForUser()`. Drawer is opened by setting `showAutomationDrawer = true`, then the parent uses a `setTimeout(...100)` to call `drawer.loadAutomationForEditing(id)` (parent→child imperative API rather than props). Layout↔Drawer is event-driven (`automationcreated` event with `detail: { automationId }`).

---

## 7. Async execution engine

### Recurring scheduler — `RI_CommAutomationScheduler`

`Schedulable` + `Database.Batchable<sObject>` + `Database.Stateful`.

```
Salesforce cron fires
    ▼
execute(SchedulableContext)        → Database.executeBatch(self, 10)
    ▼
start(BatchableContext)            → loadAutomation() (with sub-queries)
                                   → buildTargetQuery()  (dynamic SOQL)
                                   → returns Database.QueryLocator
    ▼
execute(BatchableContext, scope)   → resolvePolicyChangeEndorsementsToPolicies (if applicable)
                                   → SchedulerProcessor.processRecords:
                                       1. isAutomationActive guard
                                       2. SkippedAutomationHandler  (drop processed-today)
                                       3. filterRecordsByProducerEligibility
                                       4. UserFilterHelper.filterRecordsByUserActivations
                                       5. collectBulkData (one shot, populates maps)
                                       6. processMultipleRecords:
                                            • EmailMessageBuilder builds Messaging.SingleEmailMessage
                                            • TaskHelper builds Task (assignee via Strategy)
                                            • SMSHelper builds Twilio SmsDetail
                                       7. Bulk fan-out (Messaging.sendEmail / DML insert / Twilio)
                                       8. LoggingHelper.log{Email,Task,SMS}Results → RI_Log__c
    ▼
finish(BatchableContext)           → SkippedAutomationHelper.deactivate today's ledger
                                   → Last_Execution_Time__c = now
                                   → Next_Execution_Time__c = CronTrigger.NextFireTime
                                   → If frequency='Once': Is_Active__c=false, abort job
                                   → update automation
                                   → Logger.saveLog()
```

### Run-Now / immediate — `RI_CommAutomationImmediateBatch`

Same pipeline, but:
- `start()` rewrites the WHERE clause to `Id = :recordId`
- Bypasses user-activation filtering (a user explicitly hitting "Run Now" doesn't need to be subscribed)
- For `VRNA__Change_Request_Endorsement__c` automations, `recordId` is treated as a **Policy Id** (triggered from a Policy page) — queries the policy directly

### Policy Change endorsements

When `Target_Object__c = VRNA__Change_Request_Endorsement__c`, the query returns endorsements but [RI_CommAutomationSchedulerHelper.cls:114](classes/RI_CommAutomationSchedulerHelper.cls#L114) `resolvePolicyChangeEndorsementsToPolicies()` collapses them to *unique* Policies before processing — one policy gets one communication per run, regardless of how many endorsements it has.

---

## 8. Scheduling mechanism

Pure **Scheduled Apex + Apex Batch** — no Platform Events, no Flows, no Apex triggers.

### Cron build — [RI_CommAutomationSchedulerUtils.cls:93-134](classes/RI_CommAutomationSchedulerUtils.cls#L93-L134)

| Frequency  | Cron expression                              | Note |
| ---------- | -------------------------------------------- | ---- |
| `Once`     | `0 m h d mo ? y`     (specific date+time)    | Auto-deactivates in `finish()` |
| `Daily`    | `0 m h * * ?`                                |  |
| `Weekly`   | `0 m h * * ?`                                | ⚠ effectively daily — see [§12](#12-known-quirks--non-obvious-behavior) |
| `Monthly`  | `0 m h day * ?`                              |  |
| `On Demand`| `null` — never scheduled                     | Run only via `RI_CommAutomationImmediateBatch` |

### Job naming convention

`Communication Automation - {Name} ({automationId})` — the trailing `(id)` is how the system finds the job later (`removeAutomationSchedule` uses `LIKE '… (' + autoId + ')'`).

### Limits to watch (Salesforce platform)

- 100 active scheduled jobs per org. Each active automation occupies one slot.
- 250k batch jobs/day.
- Messaging.sendEmail: 10M recipients/day.

---

## 9. Channel resolution: Email / SMS / Task

A single automation can have any combination of Email / SMS / Task children — all run independently for the same target record in the same batch chunk.

### Email

| Decision         | Source                                                | Resolver |
| ---------------- | ----------------------------------------------------- | -------- |
| Recipient        | `Email_Automation__c.Recipient_Type__c` (Primary Contact / Producer / AM / Custom Contact field) | `RI_CommAutomationEmailHelper.prepareEmailMessageWithReason` (uses `producerUserMap`, `accountManagerUserMap`, `accountContactsMap`) |
| Sender           | `Sender_Type__c` (`DoNotReply` etc.)                  | `orgWideEmailMap` |
| Template         | `Email_Template__c` lookup                            | merge fields via `RI_FieldMerger` + `RI_EmailPreviewHelper` |
| Send             | `Messaging.sendEmail` (bulk)                          | `RI_CommAutomationEmailProcessor.sendBulkEmailsWithResults` |

### SMS

| Decision         | Source                                                | Resolver |
| ---------------- | ----------------------------------------------------- | -------- |
| Recipient        | `SMS_Automation__c.Recipient_Type__c`                 | `RI_SMSPhoneNumberResolver` walks Contact/User/Account |
| Body             | `SMS_Template__c` lookup OR `Custom_Message__c`       | `RI_SMSMessageResolver` merges fields |
| Send             | TwilioSF managed package                              | `RI_CommAutomationSMSHelper.sendBulkSMSMessages` + `RI_SMSEventCreator` |

### Task

| Decision         | Source                                                | Resolver |
| ---------------- | ----------------------------------------------------- | -------- |
| Assignee         | `Task_Automation__c.Assignee_Type__c` → Strategy      | [RI_CommAutomationTaskAssignee.cls:122-138](classes/RI_CommAutomationTaskAssignee.cls#L122-L138). Map of `RecordOwner` / `PrimaryProducer` / `AccountManager` / `CSR` / `Queue` resolvers |
| Due date         | `Due_Date_Literal__c` (TODAY / NEXT_X_DAYS) + `Dynamic_Days__c` + `Due_Date_Value__c` | `RI_CommAutomationTaskHelper` |
| Insert           | DML (bulk)                                            | `RI_CommAutomationTaskHelper.insertBulkTasksWithResults` |

---

## 10. Eligibility & filtering pipeline

Records pass through these gates *in order* before any channel fires:

1. **Where clause + system flags** — appended in [RI_CommAutomationSchedulerHelper.cls:173-203](classes/RI_CommAutomationSchedulerHelper.cls#L173-L203) `appendCommunicationFlags`:
   - For `Account`: `Automated_Insured_Communication__c = TRUE`
   - For `VRNA__Policy__c`: `VRNA__Account__r.Automated_Insured_Communication__c = TRUE` AND `Related_Branch__r.Insured_Communication__c = TRUE` AND `CCV_Policy__c = FALSE`
   - For `VRNA__Change_Request_Endorsement__c`: same as Policy via `VRNA__Policy__r.…`
2. **Skipped check** — `Skipped_Automation__c.Active__c = TRUE` for that record/date → drop.
3. **Producer eligibility** — `RI_CommAutomationEligibilityHelper.filterPoliciesByProducerEligibility` / `filterAccountsByProducerEligibility`.
4. **User activation filter** — `RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations` requires the record's owning producer to have at least one active `Communication_Automation_User_Activation__c`. The "owning producer" is resolved the same way as gate 3: **House policies → `VRNA__Account_Manager__c`, all others → `VRNA__Primary_Producer__c`** (`getResponsibleProducerId`; see §12 #17). **System Automations bypass this filter** (admin-controlled, non-opt-in).

Each step logs its before/after counts. If you see "0 records processed" that's a false negative — the run still executed, just nothing matched at that step. `RI_Log__c` will have a per-record skip-reason row (`No communication sent`, `No recipient`, etc.).

---

## 11. Logging & observability

- **Custom `Logger` framework** lives in [../logging/](../logging/), not in this module. Used as `Logger.info`, `Logger.warn`, `Logger.error(msg, e)`, `Logger.saveLog()`. Logs buffer in memory and commit on `Logger.saveLog()` at batch-finish boundaries.
- **`RI_Log__c`** — written by `RI_CommAutomationLoggingHelper.log{Email,Task,SMS}Results` and `logRunSummaryPerRecord`. This is what the UI's run history and per-card success/failure totals query via `RI_CommAutomationLogController.getAutomationLogs`.
- **Audit log** — `RI_AutomationAuditLogController` + `RI_AutomationAuditLogHelper`, surfaced in `ri_AutomationAuditLogModal`. Tracks config changes (start/stop/edit) over time.
- **Salesforce-native** — Setup → Apex Jobs (each batch run); Setup → Scheduled Jobs (each `RI_CommAutomationScheduler` cron).

### Debug recipes

| Symptom                          | First place to look |
| -------------------------------- | ------------------- |
| Automation never fires           | Setup → Scheduled Jobs — is there a row named `Communication Automation - … ({Id})`? If not, `scheduleAutomation` failed (check `RI_Log__c`). |
| Fires but 0 records              | `RI_CommAutomationSchedulerHelper.buildTargetQuery` log line ("Built target query: …") shows the SOQL. Run in Workbench. Confirm `Automated_Insured_Communication__c` flags appended in `appendCommunicationFlags`. |
| Records found but no emails sent | `RI_CommAutomationSchedulerProcessor.filterRecordsForProcessing` strips by skipped → producer eligibility → user activation. Each step logs counts. |
| "Next target records: 0" but SOQL has matches | Almost always **zero subscribers**. Lifecycle counts apply the user-activation filter, which returns an empty list when no `Communication_Automation_User_Activation__c` rows exist. Common for admin-owned `Custom` automations — see [§12 #8](#12-known-quirks--non-obvious-behavior). Verify with `SELECT COUNT() FROM Communication_Automation_User_Activation__c WHERE Communication_Automation__c = '<id>' AND Is_Active__c = TRUE`. |
| Wrong recipient                  | `RI_CommAutomationEmailHelper.prepareEmailMessageWithReason` returns a `noEmailReason` (e.g. "No recipient"). Visible in `RI_Log__c`. |
| Task assigned to wrong user      | [RI_CommAutomationTaskAssignee.cls:128](classes/RI_CommAutomationTaskAssignee.cls#L128) — `Specific User` resolver currently falls back to `RecordOwner` (see §12). |
| SMS not sent                     | TwilioSF managed package logs (separate). `RI_SMSPhoneNumberResolver` returns null silently if no mobile is found. |

---

## 12. Known quirks / non-obvious behavior

These are things you can't infer just by reading code structure — record them here, not in commit messages.

1. **The drawer's `scheduleFrequency` is still hard-coded to `'Daily'`** (the `Schedule_Frequency__c` picklist only contains `Once` + `Daily`, and the drawer doesn't expose either as a control). **Execution time IS now configurable** via the **Send Email At** combobox (15-min slots) — see [ri_LifecycleAutomationDrawer.js handleSave](lwc/ri_LifecycleAutomationDrawer/ri_LifecycleAutomationDrawer.js). **Biz Days From Anchor** is also configurable now via the integer input + new `Communication_Automation__c.Biz_Days_From_Anchor__c` field. Adding Once support requires (a) a frequency dropdown in the drawer and (b) wiring `Once` through `_composeExecutionDateTime` to send a date+time instead of just `HH:mm`.

2. **`convertToUtc` treats UTC ISO input as local-time** — [RI_CommunicationAutomationDateUtils.cls:13-36](classes/RI_CommunicationAutomationDateUtils.cls#L13-L36). The LWC's *legacy modal* sends `new Date().toISOString()` (UTC, trailing `Z`), but `convertToUtc` ignores the `Z`, parses the components into a local DateTime, and re-applies the user's timezone offset. For users not in the org's GMT timezone this can shift execution time by `2 × offset` hours.

   **Mitigation in the new drawer flow**: `RI_CommAutomationSaveUtil.resolveDailyExecutionTime` detects whether `executionTime` is a bare `HH:mm` (new drawer) vs a full ISO `yyyy-MM-ddTHH:mm[:ss[.SSS]Z]` (legacy modal). For bare `HH:mm` it composes `DateTime.newInstance(today.year(), …, hour, minute, 0)` directly — Salesforce's standard local→UTC conversion handles things correctly, no `convertToUtc` involved. The legacy modal still hits the buggy path. Real fix to `convertToUtc` is deferred but the new drawer is unaffected.

   The **dashboard's** display side was also fixed in the same PR: `ri_LifecycleAutomationLayout.js` previously hardcoded `timeZone: 'America/New_York'` and the literal string `'EST'` — now uses `@salesforce/i18n/timeZone` + `timeZoneName: 'short'` so card times match what the drawer shows and the abbreviation follows DST.

3. **Weekly cron is daily** — [RI_CommAutomationSchedulerUtils.cls:118-122](classes/RI_CommAutomationSchedulerUtils.cls#L118-L122) emits `0 m h * * ?` for Weekly. There's a TODO comment about it.

4. **`Specific User` task assignee silently falls back to Record Owner** — [RI_CommAutomationTaskAssignee.cls:128](classes/RI_CommAutomationTaskAssignee.cls#L128). The picklist value exists but there's no `Task_Automation__c.Specific_User__c` field to hold it, so it's not actually wired up.

5. **First Daily run is almost always tomorrow** — `Date.now()` is "right now," and Salesforce's CronTrigger won't fire a job for a moment that has already passed. So saving a Daily automation at 9:14 AM almost certainly means the first run is *tomorrow* 9:14 AM, not today's 9:14 AM.

6. **Lifecycle taxonomy is hard-coded in the LWC** — [ri_LifecycleAutomationLayout.js:108-142](lwc/ri_LifecycleAutomationLayout/ri_LifecycleAutomationLayout.js#L108-L142). The 6 stages × periods × sub-menus are a JS literal `_lifecycleHierarchy`. Changing them requires a deploy. Moving to Custom Metadata is a backlog candidate.

7. **Eligibility flags are hard-coded** — `Automated_Insured_Communication__c`, `Insured_Communication__c`, `CCV_Policy__c` are baked into `appendCommunicationFlags`. Adding a flag requires editing Apex.

8. **Self-activation rule** — when a non-admin owner saves an automation, [RI_CommAutomationSaveUtil.cls:71-113](classes/RI_CommAutomationSaveUtil.cls#L71-L113) auto-creates a `Communication_Automation_User_Activation__c` row. Admin owners are *intentionally* excluded — they must opt in explicitly so they aren't treated as producers in the eligibility filter.

   **Visible consequence**: an admin-owned `Type__c = 'Custom'` automation will show **"Next target records: 0"** immediately after save, even when the SOQL matches plenty of records. Reason: `RI_CommAutomationUserFilterHelper.filterRecordsByUserActivations` returns an empty list when no `Communication_Automation_User_Activation__c` rows exist ([UserFilterHelper.cls:90-94](classes/RI_CommAutomationUserFilterHelper.cls#L90-L94)), and that filter is *always* applied to lifecycle counts. The bypass at [UserFilterHelper.cls:36-43](classes/RI_CommAutomationUserFilterHelper.cls#L36-L43) only triggers for `Type__c = 'System Automation'` + admin owner. To make an admin-owned Custom automation actually run, either (a) set `Type__c = 'System Automation'` (org-wide, no opt-in), or (b) have producers/agency managers subscribe via the toggle on their lifecycle card.

9. **No transaction boundary across save+schedule** — if `saveAutomation` succeeds but `scheduleAutomation` throws, the row exists with `Is_Active__c=true` and no cron job. The catch rethrows but doesn't roll back. Wrapping in `Database.setSavepoint()` would fix this.

10. **N+1 in run-history pills** — [ri_LifecycleAutomationLayout.js:769-788](lwc/ri_LifecycleAutomationLayout/ri_LifecycleAutomationLayout.js#L769-L788) calls `getAutomationLogs(autoId, 500)` once per visible automation in `Promise.all`. 30 visible automations = 30 imperative Apex hops on every tile click.

11. **Drawer parent→child uses `setTimeout(...100)`** — [ri_LifecycleAutomationLayout.js:1071-1099](lwc/ri_LifecycleAutomationLayout/ri_LifecycleAutomationLayout.js#L1071-L1099). The delay exists so the drawer's first render finishes before the parent calls `drawer.loadAutomationForEditing(id)`. Brittle — a more correct pattern would be a `connectedCallback`-driven lookup keyed off an `@api recordId`.

12. **`AutomationData` payload from drawer ≠ payload from legacy modal** — `ri_AddAutomationModal` (4,480 lines) sends a richer payload with frequency, time, and additional config. Don't assume the drawer's payload is the canonical shape; the Apex side handles both.

13. **Scheduled jobs re-evaluate the automation at fire time, not at scheduling time.** `System.schedule` only persists the `automationId` — every other piece of config (`Where_Clause__c`, channel children, `Target_Object__c`, scope filters, subscribers, `Is_Active__c`) is re-read from the database when the batch starts. So edits between schedule and execution take effect on the next run. **Exception**: the cron expression itself is computed once and registered with the platform; changing `Execution_Time__c` or `Schedule_Frequency__c` via direct DML does *not* re-register the cron — only the edit-via-UI path (`updateAutomation` → `RI_CommAutomationSchedulingHelper.handleSchedulingUpdate`) does. Same for `Is_Active__c=false` via direct DML: the cron keeps firing daily, but `RI_CommAutomationSchedulerProcessor` guards return early. To truly stop a cron job, use the lifecycle controller (`stopAutomation`) or call `RI_CommAutomationSchedulerUtils.removeAutomationSchedule` from anonymous Apex.

14. **Biz-days condition is appended at runtime, not baked into `Where_Clause__c`.** When `Communication_Automation__c.Biz_Days_From_Anchor__c` is non-null, `RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition` looks up the matching `Lifecycle_Stage_Mapping__c` row, gets the anchor field + Direction, and composes `${anchor_field} = TODAY_BIZ_DAYS_PLUS_N` (BEFORE) or `${anchor_field} = TODAY_BIZ_DAYS_MINUS_N` (FROM). The literal is then resolved by `RI_CommunicationAutomationUtils.processDynamicDates` — which calls `processTodayBizDaysPlus/MinusFormat` BEFORE `expandDateTimeEqualityToRanges` and the standard `TODAY_PLUS/MINUS` processors (longer literal must be consumed first to avoid the bare `TODAY` token inside `TODAY_BIZ_DAYS_PLUS_N` being prematurely matched). The same helper is wired into `RI_CommunicationAutomationDataHelper.buildRecordsQueryForAutomation` so the dashboard's "Next target records" pill stays in lockstep with what actually fires.

15. **Biz-day arithmetic only skips weekends, not holidays.** `RI_CommunicationAutomationDateUtils.addBusinessDays` walks day-by-day, skipping Sat/Sun via a 2000-01-02 (Sunday) baseline + `Math.mod(daysBetween, 7)`. Holidays from the standard `Holiday` SObject and the SOW Module 4 Agency Settings holiday list are NOT yet integrated. Phase 2 work.

16. **Two-format detection in `resolveDailyExecutionTime`.** [RI_CommAutomationSaveUtil](classes/RI_CommAutomationSaveUtil.cls) now accepts `automationData.executionTime` in two shapes: **bare `HH:mm`** (new drawer — composed directly via `DateTime.newInstance(today, hour, minute, 0)` in user's SF TZ, bypassing the buggy `convertToUtc`) or **`yyyy-MM-ddT…`** (legacy modal — falls through to `RI_CommunicationAutomationUtils.parseDateTime` to preserve backward compatibility, including its TZ quirk). Detection is "does the string contain a `T`?".

17. **"Owning producer" for a Policy is House-aware in *both* eligibility gates.** Gate 3 (`RI_CommAutomationEligibilityHelper.getProducerIdForPolicy`) and gate 4 (`RI_CommAutomationUserFilterHelper.getResponsibleProducerId`) both resolve `VRNA__House__c == true → VRNA__Account_Manager__c`, else `→ VRNA__Primary_Producer__c` — mirroring the canonical `RI_DetermineSenderReceiver.getEmployeeVsUserId`. **VRNA-12387**: gate 4 used to match on `VRNA__Primary_Producer__c` unconditionally, so House policies (Primary Producer typically blank) were silently dropped at the user-activation step even when the Account Manager was subscribed — no email/SMS/task fired and the record appeared stuck in the queue. Because gate 4's `filterPolicyRecords` is shared by the runtime scheduler, the dashboard "Next target records" count (`getUserActivationRecordCount`), and `RI_CommAutomationRecordFilterUtil`, the single fix corrected all three at once. The rule is still duplicated across three classes (eligibility helper, user-filter helper, DetermineSenderReceiver) — consolidating it into one shared resolver is a backlog candidate. Future-proof: if you add Once frequency, you'll send the full ISO and the legacy path handles it.

18. **Biz-days catch-up window (2026-06-03 onwards).** When `Communication_Automation__c.Biz_Days_From_Anchor__c` is non-null AND `Schedule_Frequency__c = 'Daily'` AND the `Automation_Catchup_Settings__c.Enable_Anchor_Catchup__c` feature flag is on, the anchor query expands from exact-equality to an OR-list of biz-day literals spanning a dynamic lookback window. Lookback = `biz_days_between(today, Catchup_Baseline_Time__c.date())` capped at `MAX_CATCHUP_BIZ_DAYS_SAFETY = 7` (defense-in-depth — baseline reset on `startAutomation` keeps the gap small in practice). Records picked up by the lookback are de-duped by `RI_CommAutomationProcessedFilter.filterByAnchorValue`, which queries `RI_Log__c` keyed on `(Record_ID__c, Anchor_Date_Value__c)`. The new `Communication_Automation__c.Catchup_Baseline_Time__c` field (DateTime, distinct from `Last_Execution_Time__c`) is reset to `now()` on automation **create** (`RI_CommAutomationSaveHelper`), **start** (`RI_CommAutomationLifecycleHelper.startAutomation` when `Is_Active__c` flips false → true), and every successful batch **finish** (`RI_CommAutomationScheduler.finish`) — so a long-paused automation that's restarted is treated as fresh, not as a 7-day catch-up sweep. Legacy automations (`Biz_Days_From_Anchor__c = null` or flag off) are untouched and continue with exact-equality + period-based dedup. One-time migration via `scripts/pipeline/backfillRILogAnchorDateValue.apex`. See `docs/superpowers/specs/2026-06-03-automation-catch-up-window-design.md`.

---

## 13. How to extend

### Add a new channel (e.g., Push notification)

1. Create `Push_Automation__c` custom object with master-detail `Communication_Automation__c`.
2. Create `RI_CommAutomationPushHelper` following the SMS helper as a template (`prepareMessagesForRecord`, `sendBulkMessages`, `MessageWrapper`).
3. Wire it into `RI_CommAutomationProcessingHelper.processRecordAutomations`.
4. Add bulk-send + logging in `RI_CommAutomationSchedulerProcessor.executeBulkOperations` and `RI_CommAutomationBatchProcessor.executeBulkOperations`.
5. Extend `extractChannels` in [ri_LifecycleAutomationLayout.js:870-882](lwc/ri_LifecycleAutomationLayout/ri_LifecycleAutomationLayout.js#L870-L882).
6. Add toggle + config UI in `ri_LifecycleAutomationDrawer` (mirror the Email pane).
7. Update `RI_CommAutomationSaveHelper` / `RI_CommAutomationRelatedRecordsHelper` to insert the new child.

### Add a new lifecycle stage

1. Add it to `_lifecycleHierarchy` in [ri_LifecycleAutomationLayout.js:108-142](lwc/ri_LifecycleAutomationLayout/ri_LifecycleAutomationLayout.js#L108-L142).
2. Add the `Lifecycle_Stage__c` picklist value in `Communication_Automation__c`.
3. Add corresponding values to `Period__c` and `Sub_Menu__c` picklists.
4. (Optional) Add an icon condition + CSS in the layout.

### Add a new task assignee type

1. Implement an `AssigneeResolver` in [RI_CommAutomationTaskAssignee.cls](classes/RI_CommAutomationTaskAssignee.cls).
2. Register it in the resolver Map at [RI_CommAutomationTaskAssignee.cls:122-129](classes/RI_CommAutomationTaskAssignee.cls#L122-L129).
3. Add the picklist value to `Task_Automation__c.Assignee_Type__c`.
4. Add UI option in the drawer's Task pane.

### Add a new target object

1. Implement a `…FieldExtractor` and `…FieldOptions` (extending `RI_FieldOptionsBase`).
2. Add cases in `RI_CommAutomationSchedulerProcessor.filterRecordsByProducerEligibility` and `RI_CommAutomationSchedulerHelper.appendCommunicationFlags`.
3. Add the API name to `Target_Object__c` picklist on `Communication_Automation__c`.
4. Update `getTargetObjectLabel` in the layout LWC.

---

## 14. End-to-end flow diagram

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                           USER ACTION (Browser)                                  │
└─────────────────────────────────────────────────────────────────────────────────┘
                                       │
   "Open Lifecycle tab"                              "Save new Email automation"
            │                                                       │
            ▼                                                       ▼
┌────────────────────────────┐                 ┌────────────────────────────────────┐
│ Custom Tab                  │                 │ ri_LifecycleAutomationDrawer       │
│ Lifecycle_Automation_Tab    │                 │   collects: name, target,          │
│ → loads LWC directly        │                 │   condition builder → whereClause, │
└──────────────┬──────────────┘                 │   schedule, channel templates      │
               ▼                                 └──────────────┬─────────────────────┘
┌────────────────────────────┐                                  │
│ ri_LifecycleAutomationLayout│                                 │ saveAutomation(data)
│  connectedCallback()        │                                 ▼
│   → getAutomationsForUser   │       ┌─────────────────────────────────────────────┐
│   → getAutomationRecord     │       │ APEX (LWC ↔ thin controllers)               │
│      CountsForSection       │       │   RI_CommAutomationCoreController.save      │
│   → getAutomationRunCounts  │       │      → RI_CommAutomationSaveHelper          │
└──────────────┬──────────────┘       │         1. validateSaveInput                │
               │                       │         2. INSERT Communication_Automation │
               │                       │         3. Self-activation row             │
               │                       │         4. INSERT Email/SMS/Task children  │
               │                       │         5. RI_CommAutomationScheduler-     │
               │                       │            Utils.scheduleAutomation        │
               │                       │            → System.schedule(jobName, cron,│
               │                       │              new RI_CommAutomationScheduler│
               │                       │              (autoId))                     │
               │                       └─────────────────────┬───────────────────────┘
               │                                              │
               │                                              ▼
               │                       ┌──────────────────────────────────────────────┐
               │                       │ DATABASE                                     │
               │                       │   Communication_Automation__c (parent)       │
               │                       │   Email/SMS/Task_Automation__c (children)    │
               │                       │   Communication_Automation_User_Activation__c│
               │                       │   CronTrigger row (managed by SF platform)   │
               │                       └──────────────────────┬───────────────────────┘
               │                                              │  …time passes…
               │                                              ▼
               │                       ┌──────────────────────────────────────────────┐
               │                       │ SCHEDULER  (Salesforce Cron)                 │
               │                       │   fires RI_CommAutomationScheduler.execute   │
               │                       │   → Database.executeBatch(self, 10)          │
               │                       └──────────────────────┬───────────────────────┘
               │                                              ▼
               │                       ┌──────────────────────────────────────────────┐
               │                       │ EXECUTION  (Apex Batch + Stateful)           │
               │                       │   start()  → buildTargetQuery + flags        │
               │                       │   execute()→ filter (skipped/producer/user)  │
               │                       │              collectBulkData (one shot)      │
               │                       │              per record:                     │
               │                       │                 • EmailMessageBuilder        │
               │                       │                 • TaskHelper + AssigneeStrat │
               │                       │                 • SMSHelper (Twilio)         │
               │                       │              bulk Messaging.sendEmail        │
               │                       │              bulk insert Task                │
               │                       │              bulk TwilioSF.TwilioSendSMS     │
               │                       │   finish() → update Last/Next_Execution_Time │
               │                       │              if Once → deactivate + abortJob │
               │                       └──────────────────────┬───────────────────────┘
               │                                              ▼
               │                       ┌──────────────────────────────────────────────┐
               │                       │ OUTCOME                                      │
               │                       │   • Outbound emails (SF Messaging)           │
               │                       │   • Tasks created (Task standard object)     │
               │                       │   • SMS sent (Twilio + Event__c records)     │
               │                       │   • RI_Log__c rows for every send/skip       │
               │                       │   • Skipped_Automation__c rows               │
               │                       └──────────────────────┬───────────────────────┘
               │                                              │
               └──────────────────────────────────────────────┘
                          (Layout re-fetches & shows updated counts)
```

---

## 15. Maintenance log

| Date       | Updated by | Section(s)        | Change                                                                 |
| ---------- | ---------- | ----------------- | ---------------------------------------------------------------------- |
| 2026-04-30 | Claude (with kishan) | All        | Initial v2 — supersedes the older 3 MD files in this folder. Verified against current code. |
| 2026-04-30 | Claude (with kishan) | §11, §12 #8 | Documented the "admin-owned Custom automation = 0 target records" trap after diagnosing it on dipika sandbox. Expanded #8 with the visible consequence + 2 fixes; added a debug-recipe row in §11. |
| 2026-04-30 | Claude (with kishan) | §5 (new "Two surfaces" subsection) | Added explicit comparison of the lifecycle-tab vs Policy-record-page Automations tab — they have different visibility rules (Is_Active__c gate, viewer-vs-producer subscription filter, System Automation bypass scope). |
| 2026-04-30 | Claude (with kishan) | §12 #13 | Documented the "scheduled jobs re-evaluate config at fire time" semantics + the cron-not-re-registered-on-direct-DML caveat. |
| 2026-06-01 | Claude (with kishan) | §10 (gate 4), §12 (new #17) | VRNA-12387 fix: `RI_CommAutomationUserFilterHelper.filterPolicyRecords` now resolves the policy's responsible user House-aware (`getResponsibleProducerId`: House → Account Manager, else Primary Producer) instead of always Primary Producer. Fixes House policies being dropped at the user-activation gate despite an active AM subscription (no email/SMS/task firing). One change covers runtime scheduler + dashboard count + record-filter util (shared method). Added test `RI_CommAutomationUserFilterHelper_TEST.testHousePolicyMatchesOnAccountManagerSubscription`. |
| 2026-05-06 | Claude (with kishan) | §3, §12 (#1, #2, new #14–#16) | Configurable schedule time + biz-days offset feature shipped to dipika. New `Communication_Automation__c.Biz_Days_From_Anchor__c` field; new `RI_CommunicationAutomationDateUtils.addBusinessDays` + `processTodayBizDaysPlus/MinusFormat`; new `RI_CommAutomationSchedulerHelper.applyBizDaysAnchorCondition` wired into both `buildTargetQuery` and `RI_CommunicationAutomationDataHelper.buildRecordsQueryForAutomation` for dashboard parity; new `RI_CommAutomationSaveUtil.resolveDailyExecutionTime` with HH:mm-vs-ISO format detection that bypasses `convertToUtc` for the new drawer flow. Drawer Timing section now exposes Biz Days input + 15-min Send Email At combobox. Dashboard layout switched from hardcoded `America/New_York`/'EST' to `@salesforce/i18n/timeZone` + dynamic TZ abbreviation. Picklist additions: `Contact` + `Holiday` on `Communication_Automation__c.Target_Object__c` (drawer allowlist hides them until Phase 2). Pre-existing `RI_TestUtility.createCommunicationAutomation` bug fixed (was setting `Lifecycle_Stage__c = 'Onboarding'` which is a Period value, breaking the now-restricted picklist). |
| 2026-06-03 | Kishan (with Claude) | §4 #6, §12 (new #18), §15 | Biz-days catch-up window shipped. New fields: `RI_Log__c.Anchor_Date_Value__c`, `Communication_Automation__c.Catchup_Baseline_Time__c`. New Custom Setting: `Automation_Catchup_Settings__c.Enable_Anchor_Catchup__c` (feature-flag gated rollout). Three baseline-write touch-points (`SaveHelper` on create, `LifecycleHelper.startAutomation` on restart, `Scheduler.finish` per fire). New `RI_AutomationCatchupBackfill` helper + `scripts/pipeline/backfillRILogAnchorDateValue.apex` for one-time migration. Corrected §4 #6 — `RI_Log__c` + `ProcessedFilter` is the actual idempotency ledger, not `Skipped_Automation__c`. |

When you make a non-trivial change to anything in `force-app/main/automation/`, add a row here (date, you, sections touched, one-line change description) and bump the "Last verified" date at the top.
