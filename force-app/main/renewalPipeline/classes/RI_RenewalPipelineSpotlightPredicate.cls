/**
 * @description Spotlight Smart Filter predicates for the Renewal Pipeline.
 * Each filter key returns a SOQL WHERE fragment that the QueryService AND-combines with
 * existing base/quick/advanced filters. Filter keys mirror Spotlight_Filter__mdt.Filter_Key__c.
 *
 * Branch-aware filters (#4 / #5) compare Renewal_Price_Increase__c to a per-branch
 * threshold sourced from Branch_Settings__mdt. Each Branch_Settings__mdt record's
 * Branch_Key__c must match the policy's VRNA__Branch__c picklist value, with one
 * record where Branch_Key__c = 'Default' as the fallback.
 */
public with sharing class RI_RenewalPipelineSpotlightPredicate {
    public static final String KEY_EXPIRED_STILL_PENDING = 'expiredStillPending';
    public static final String KEY_NON_RENEWALS_NOT_EXPIRED = 'nonRenewalsNotExpired';
    public static final String KEY_NON_RENEWALS_NO_QUOTE = 'nonRenewalsNoQuote';
    public static final String KEY_PRICE_INCREASE_NO_ENDORSEMENT = 'priceIncreaseNoEndorsement';
    public static final String KEY_PRICE_INCREASE_ABOVE_THRESHOLD = 'priceIncreaseAboveThreshold';
    public static final String KEY_ES_MORTGAGE_MANUAL_PAY = 'esMortgageManualPay';

    private static final String DEFAULT_BRANCH_KEY = 'Default';

    /**
     * @description Returns the SOQL WHERE fragment for a given Spotlight filter key.
     * @param filterKey Filter_Key__c from Spotlight_Filter__mdt
     * @return SOQL fragment, or null if the key is not recognized.
     */
    public static String buildPredicate(String filterKey) {
        if (String.isBlank(filterKey)) {
            return null;
        }

        Date today = Date.today();
        String dateIn60 = String.valueOf(today.addDays(60));
        String dateIn30 = String.valueOf(today.addDays(30));

        switch on filterKey {
            when 'expiredStillPending' {
                return '(VRNA__Expiration_Date__c < TODAY ' +
                    'AND (' +
                    'VRNA__Superseded_By__c = null ' +
                    'OR VRNA__Superseded_By__r.VRNA__Status__c NOT IN (\'Written (Sold)\', \'Renewal\', \'New\')' +
                    ') ' +
                    'AND VRNA__Status__c NOT IN (\'Not Written (Not Sold)\', \'Expired\'))';
            }
            when 'nonRenewalsNotExpired' {
                return '(Latest_PCH_Type__c = \'Non-Renewal\' ' + 'AND VRNA__Expiration_Date__c >= TODAY)';
            }
            when 'nonRenewalsNoQuote' {
                return '(Latest_PCH_Type__c = \'Non-Renewal\' ' +
                    'AND Alternative_Quotes_Obtained__c = false ' +
                    'AND VRNA__Expiration_Date__c >= N_DAYS_AGO:30)';
            }
            when 'priceIncreaseNoEndorsement' {
                return '(' +
                    buildBranchThresholdClause() +
                    ' AND Service_Related_Risks__c INCLUDES (\'No_Endorsement_Or_Claim_This_Term\') ' +
                    'AND VRNA__Expiration_Date__c >= TODAY ' +
                    'AND VRNA__Expiration_Date__c <= ' +
                    dateIn60 +
                    ')';
            }
            when 'priceIncreaseAboveThreshold' {
                return '(' +
                    buildBranchThresholdClause() +
                    ' AND VRNA__Expiration_Date__c >= TODAY ' +
                    'AND VRNA__Expiration_Date__c <= ' +
                    dateIn60 +
                    ')';
            }
            when 'esMortgageManualPay' {
                return '(' +
                    '(Billed_Via_Broker__c = true ' +
                    'OR Mortgagee_Full_Name__c != null ' +
                    'OR Pay_Mode__c = \'Manual\') ' +
                    'AND VRNA__Expiration_Date__c >= TODAY ' +
                    'AND VRNA__Expiration_Date__c <= ' +
                    dateIn30 +
                    ')';
            }
            when else {
                return null;
            }
        }
    }

    /**
     * @description Builds the per-branch threshold OR clause. Each configured Branch_Settings__mdt
     * record contributes a "(VRNA__Branch__c = 'X' AND Renewal_Price_Increase__c > threshold)"
     * clause; policies in branches without a specific record fall through to the Default record.
     * @return SOQL fragment comparing Renewal_Price_Increase__c against the appropriate threshold.
     */
    @TestVisible
    private static String buildBranchThresholdClause() {
        List<Branch_Settings__mdt> settings = [
            SELECT Branch_Key__c, Price_Increase_Threshold__c
            FROM Branch_Settings__mdt
            WHERE Price_Increase_Threshold__c != NULL
        ];

        Decimal defaultThreshold = null;
        Map<String, Decimal> perBranchThreshold = new Map<String, Decimal>();
        for (Branch_Settings__mdt s : settings) {
            if (s.Branch_Key__c == DEFAULT_BRANCH_KEY) {
                defaultThreshold = s.Price_Increase_Threshold__c;
            } else {
                perBranchThreshold.put(s.Branch_Key__c, s.Price_Increase_Threshold__c);
            }
        }

        List<String> orParts = new List<String>();
        for (String branchKey : perBranchThreshold.keySet()) {
            orParts.add(
                '(VRNA__Branch__c = \'' +
                    String.escapeSingleQuotes(branchKey) +
                    '\' AND Renewal_Price_Increase__c > ' +
                    perBranchThreshold.get(branchKey) +
                    ')'
            );
        }

        if (defaultThreshold != null) {
            String configuredBranchesClause = '';
            if (!perBranchThreshold.isEmpty()) {
                List<String> escaped = new List<String>();
                for (String branchKey : perBranchThreshold.keySet()) {
                    escaped.add('\'' + String.escapeSingleQuotes(branchKey) + '\'');
                }
                configuredBranchesClause =
                    'AND (VRNA__Branch__c = null OR VRNA__Branch__c NOT IN (' +
                    String.join(escaped, ',') +
                    ')) ';
            }
            orParts.add('(Renewal_Price_Increase__c > ' + defaultThreshold + ' ' + configuredBranchesClause + ')');
        }

        if (orParts.isEmpty()) {
            return 'Renewal_Price_Increase__c > 9999';
        }

        return '(' + String.join(orParts, ' OR ') + ')';
    }
}
