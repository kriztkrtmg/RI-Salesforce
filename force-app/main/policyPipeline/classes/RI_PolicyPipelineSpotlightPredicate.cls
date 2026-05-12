/**
 * @description Spotlight Smart Filter predicates for the Prospect Pipeline.
 * Each filter key returns a SOQL WHERE fragment that the FilterBuilder appends to
 * the existing condition list (AND-combined). Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c.
 *
 * Field reuse notes:
 * - Win-back classification reuses existing Tag__c formula (no Policy_Tag__c needed).
 * - Written date reuses existing VRNA__Date_First_Written__c.
 * - Active prospect stages map to VRNA__Status__c picklist values.
 *
 * Note on noActivity7Days: Task.WhatId is a polymorphic field and cannot be used in a
 * SOQL semi-join (NOT IN subquery). Instead, buildRecentlyActivePolicyIds() queries
 * Tasks directly and returns a literal ID list, matching the pattern used by
 * RI_RenewalPipelineSpotlightPredicate.buildBranchThresholdClause().
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_PolicyPipelineSpotlightPredicate {
    private static final String ACTIVE_STAGES_CLAUSE = 'VRNA__Status__c IN (\'Pre-Qualification\', \'Quoting\', \'Proposal\', \'Pending\', \'Submission to Carrier(s)\', \'Submission to Underwriters\')';
    private static final String NOT_TERMINAL_CLAUSE = 'VRNA__Status__c NOT IN (\'Written (Sold)\', \'Not Written (Not Sold)\')';
    /**
     * @description Returns the SOQL WHERE fragment for a given Spotlight filter key.
     * @param filterKey Filter_Key__c from Spotlight_Filter__mdt
     * @return SOQL fragment, or null if the key is not recognized.
     */
    public static String buildPredicate(String filterKey) {
        if (String.isBlank(filterKey)) {
            return null;
        }

        switch on filterKey {
            when 'noActivity7Days' {
                String recentIds = buildRecentlyActivePolicyIds();
                String notInPart = recentIds != null ? ' AND Id NOT IN (' + recentIds + ')' : '';
                return '(' + ACTIVE_STAGES_CLAUSE + notInPart + ' AND ' + NOT_TERMINAL_CLAUSE + ')';
            }
            when 'proposalNoFollowUp' {
                String ids = buildProposalPendingNoFollowUpIds();
                if (ids == null) {
                    return null;
                }
                return '(Id IN (' + ids + '))';
            }
            when 'monolineCrossSell' {
                return '(Policy_Identifier_Tag__c = \'CrossSell\' ' +
                    'AND VRNA__Status__c NOT IN (\'Not Written (Not Sold)\'))';
            }
            when 'winBack' {
                return '(Policy_Identifier_Tag__c = \'Winback\' ' +
                    'AND VRNA__Status__c NOT IN (\'Not Written (Not Sold)\'))';
            }
            when 'writtenLast30Pending' {
                return '(VRNA__Status__c = \'Written (Sold)\' ' +
                    'AND Submitted_Date__c >= LAST_N_DAYS:30 ' +
                    'AND Documents_Related_Risk__c != null)';
            }
            when else {
                return null;
            }
        }
    }

    /**
     * @description Queries Tasks created in the last 7 days (excluding Goal Activity
     * system tasks), extracts the Policy WhatIds, and returns a comma-separated
     * literal ID string for use in a SOQL NOT IN clause.
     * Task.WhatId is polymorphic and cannot be used in a semi-join subquery, so we
     * resolve the ID list here at the Apex level.
     * @return Comma-separated quoted ID literals, or a no-match sentinel if none found.
     */
    @TestVisible
    private static String buildRecentlyActivePolicyIds() {
        List<Task> recentTasks = [
            SELECT WhatId
            FROM Task
            WHERE
                Type != 'Goal Activity'
                AND Type != 'Call'
                AND (CreatedDate >= LAST_N_DAYS:7
                OR LastModifiedDate >= LAST_N_DAYS:7)
                AND WhatId != NULL
        ];

        List<EmailMessage> recentEmails = [
            SELECT RelatedToId
            FROM EmailMessage
            WHERE CreatedDate >= LAST_N_DAYS:7 AND RelatedToId != NULL
        ];

        Set<Id> policyIds = new Set<Id>();

        for (Task t : recentTasks) {
            if (t.WhatId.getSObjectType() == VRNA__Policy__c.SObjectType) {
                policyIds.add(t.WhatId);
            }
        }

        for (EmailMessage e : recentEmails) {
            if (e.RelatedToId.getSObjectType() == VRNA__Policy__c.SObjectType) {
                policyIds.add(e.RelatedToId);
            }
        }

        if (policyIds.isEmpty()) {
            return null;
        }

        List<String> idLiterals = new List<String>();
        for (Id pId : policyIds) {
            idLiterals.add('\'' + pId + '\'');
        }
        return String.join(idLiterals, ',');
    }

    // Queries Prospective policies in Proposal/Pending with a follow-up date, then finds
    // when each policy last entered its current status via field history (NewValue is a
    // polymorphic Object — not filterable in SOQL, so the date comparison runs in Apex).
    @TestVisible
    private static String buildProposalPendingNoFollowUpIds() {
        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Status__c, NB_Policy_Follow_Up_Date__c, CreatedDate
            FROM VRNA__Policy__c
            WHERE
                VRNA__Status__c IN ('Proposal', 'Pending')
                AND RecordType.DeveloperName LIKE 'Prospective_%'
                AND NB_Policy_Follow_Up_Date__c != NULL
        ];

        if (policies.isEmpty()) {
            return null;
        }

        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(policies).keySet();

        Map<Id, String> currentStatusMap = new Map<Id, String>();
        for (VRNA__Policy__c p : policies) {
            currentStatusMap.put(p.Id, p.VRNA__Status__c);
        }

        List<VRNA__Policy__History> historyRecords = [
            SELECT ParentId, NewValue, CreatedDate
            FROM VRNA__Policy__History
            WHERE ParentId IN :policyIds AND Field = 'VRNA__Status__c'
            ORDER BY CreatedDate DESC
        ];

        // First matching history record per policy where NewValue == current status
        Map<Id, Date> statusEntryDateMap = new Map<Id, Date>();
        for (VRNA__Policy__History h : historyRecords) {
            if (
                !statusEntryDateMap.containsKey(h.ParentId) &&
                String.valueOf(h.NewValue) == currentStatusMap.get(h.ParentId)
            ) {
                statusEntryDateMap.put(h.ParentId, h.CreatedDate.date());
            }
        }

        List<String> idLiterals = new List<String>();
        for (VRNA__Policy__c p : policies) {
            Date statusEntryDate = statusEntryDateMap.containsKey(p.Id)
                ? statusEntryDateMap.get(p.Id)
                : p.CreatedDate.date();
            if (p.NB_Policy_Follow_Up_Date__c < statusEntryDate) {
                idLiterals.add('\'' + p.Id + '\'');
            }
        }

        return idLiterals.isEmpty() ? null : String.join(idLiterals, ',');
    }
}
