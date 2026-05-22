/**
 * NAICS filter helper.
 *
 * Carrier_Attribute__c.Eligible_NAICS__c is a LongTextArea storing comma-
 * separated NAICS codes — SOQL cannot reliably substring-filter on long-text,
 * so matching runs in Apex. The match is EXACT (per AHP-55 v5.0.0); empty
 * Eligible_NAICS__c when a NAICS filter is active is treated as "code not
 * present" and discards the appetite (overriding the legacy "empty = all"
 * semantic).
 */
public with sharing class RI_NaicsMatcher {
    /**
     * @param eligibleNaicsCsv  Carrier_Attribute__c.Eligible_NAICS__c raw value.
     * @param requestedCode     Single NAICS code from the search request (already validated 3-6 digits).
     * @return true if requestedCode is null/blank (no filter), or if the CSV
     *         contains the code exactly. False otherwise.
     */
    public static Boolean matches(String eligibleNaicsCsv, String requestedCode) {
        if (String.isBlank(requestedCode)) {
            return true;
        }
        if (String.isBlank(eligibleNaicsCsv)) {
            return false;
        }
        String target = requestedCode.trim();
        for (String code : eligibleNaicsCsv.split(',')) {
            if (code.trim() == target) {
                return true;
            }
        }
        return false;
    }

    /** Parse a CSV value into a deduplicated, trimmed list (preserves order). */
    public static List<String> parseList(String eligibleNaicsCsv) {
        List<String> result = new List<String>();
        if (String.isBlank(eligibleNaicsCsv)) {
            return result;
        }
        Set<String> seen = new Set<String>();
        for (String code : eligibleNaicsCsv.split(',')) {
            String trimmed = code.trim();
            if (!String.isBlank(trimmed) && !seen.contains(trimmed)) {
                seen.add(trimmed);
                result.add(trimmed);
            }
        }
        return result;
    }
}
