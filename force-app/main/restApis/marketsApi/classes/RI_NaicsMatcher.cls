/**
 * @description NAICS filter helper for the Markets REST API.
 *
 * `Carrier_Attribute__c.Eligible_NAICS__c` is a LongTextArea storing comma-
 * separated NAICS codes — SOQL cannot reliably substring-filter on long-text,
 * so matching runs in Apex. The match is EXACT (per AHP-55 v5.0.0); empty
 * `Eligible_NAICS__c` when a NAICS filter is active is treated as "code not
 * present" and discards the appetite (overriding the legacy "empty = all"
 * semantic).
 */
public with sharing class RI_NaicsMatcher {
    /**
     * @description Exact-match a single NAICS code against a CSV string of codes.
     * @param eligibleNaicsCsv  Raw `Carrier_Attribute__c.Eligible_NAICS__c` value.
     * @param requestedCode     Single NAICS code from the search request
     *                          (assumed already validated to 3–6 digits).
     * @return true if requestedCode is null/blank (no filter active), or if the
     *         CSV contains the code exactly after trimming. False otherwise —
     *         including when the CSV is blank.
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

    /**
     * @description Parse a CSV NAICS value into a deduplicated, trimmed list. Insertion order is preserved.
     * @param eligibleNaicsCsv  Raw `Carrier_Attribute__c.Eligible_NAICS__c` value.
     * @return  Empty list when the input is null/blank; otherwise the parsed codes
     *          with whitespace trimmed and duplicates removed.
     */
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
