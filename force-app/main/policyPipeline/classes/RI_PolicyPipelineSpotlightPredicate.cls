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
    private static final String PROSPECTIVE_RECORD_TYPES_CLAUSE = 'RecordType.DeveloperName IN (\'Prospective_PL\', \'Prospective_P_C\', \'Prospective_Basic_Benefits\')';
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
                return '(' +
                    ACTIVE_STAGES_CLAUSE +
                    ' AND CreatedDate <= N_DAYS_AGO:7' +
                    notInPart +
                    ' AND ' +
                    NOT_TERMINAL_CLAUSE +
                    ')';
            }
            when 'monolineCrossSell' {
                return '(Policy_Identifier_Tag__c = \'Cross-Sell\' ' +
                    'AND VRNA__Status__c NOT IN (\'Not Written (Not Sold)\') ' +
                    'AND ' +
                    PROSPECTIVE_RECORD_TYPES_CLAUSE +
                    ')';
            }
            when 'winBack' {
                return '(Policy_Identifier_Tag__c = \'Winback\' ' +
                    'AND VRNA__Status__c NOT IN (\'Not Written (Not Sold)\') ' +
                    'AND ' +
                    PROSPECTIVE_RECORD_TYPES_CLAUSE +
                    ')';
            }
            when 'writtenLast30Pending' {
                return '(VRNA__Status__c = \'New\' ' +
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
}
