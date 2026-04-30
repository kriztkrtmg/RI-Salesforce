/**
 * @description Spotlight Smart Filter predicates for the Prospect Pipeline.
 * Each filter key returns a SOQL WHERE fragment that the FilterBuilder appends to
 * the existing condition list (AND-combined). Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c.
 *
 * Field reuse notes:
 * - Win-back classification reuses existing Tag__c formula (no Policy_Tag__c needed).
 * - Written date reuses existing VRNA__Date_First_Written__c.
 * - Active prospect stages map to VRNA__Status__c picklist values.
 */
public with sharing class RI_PolicyPipelineSpotlightPredicate {
    public static final String KEY_NO_ACTIVITY_7_DAYS = 'noActivity7Days';
    public static final String KEY_PROPOSAL_NO_FOLLOW_UP = 'proposalNoFollowUp';
    public static final String KEY_MONOLINE_CROSS_SELL = 'monolineCrossSell';
    public static final String KEY_WIN_BACK = 'winBack';
    public static final String KEY_WRITTEN_LAST_30_PENDING = 'writtenLast30Pending';

    private static final String ACTIVE_STAGES_CLAUSE = 'VRNA__Status__c IN (\'Pre-Qualification\', \'Quoting\', \'Proposal\', \'Pending\')';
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
                return '(' +
                    ACTIVE_STAGES_CLAUSE +
                    ' AND LastActivityDate < N_DAYS_AGO:7 ' +
                    'AND ' +
                    NOT_TERMINAL_CLAUSE +
                    ')';
            }
            when 'proposalNoFollowUp' {
                return '(VRNA__Status__c IN (\'Proposal\', \'Pending\') ' +
                    'AND (NB_Policy_Follow_Up_Date__c = null OR NB_Policy_Follow_Up_Date__c < TODAY))';
            }
            when 'monolineCrossSell' {
                return '(Coverage_Related_Risk__c INCLUDES (\'Monoline_Policy\') ' + 'AND ' + NOT_TERMINAL_CLAUSE + ')';
            }
            when 'winBack' {
                return '(Policy_Identifier_Tag__c = \'Winback\' AND ' + NOT_TERMINAL_CLAUSE + ')';
            }
            when 'writtenLast30Pending' {
                return '(VRNA__Status__c = \'Written (Sold)\' ' +
                    'AND VRNA__Date_First_Written__c >= LAST_N_DAYS:30 ' +
                    'AND Documents_Related_Risk__c != null)';
            }
            when else {
                return null;
            }
        }
    }
}
