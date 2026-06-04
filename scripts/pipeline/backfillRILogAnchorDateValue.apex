// One-time backfill for the lifecycle-automation catch-up window rollout.
//
// Populates:
//   - Communication_Automation__c.Catchup_Baseline_Time__c per §8.2:
//       Active + Last_Execution_Time__c set → baseline = Last_Execution_Time__c
//       Active + never fired                → baseline = System.now()
//       Inactive                            → baseline stays null (restart sets it)
//   - RI_Log__c.Anchor_Date_Value__c on recent (LAST_N_DAYS:2) Success rows whose
//     value is null, by reading the resolved anchor field on the linked target record.
//
// Idempotent — running it again is safe.
// Run as anonymous Apex:
//   sf apex run --file scripts/pipeline/backfillRILogAnchorDateValue.apex --target-org <org>
// See docs/superpowers/specs/2026-06-03-automation-catch-up-window-design.md §8.2.

RI_AutomationCatchupBackfill.run();
