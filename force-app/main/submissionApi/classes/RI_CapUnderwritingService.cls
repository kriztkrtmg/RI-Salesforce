/**
 * @description Persists the envelope's `underwriting` block as Underwriting
 *              records. Lenient — any key/value pair becomes one
 *              Underwriting_Attribute__c row with the value serialized as text.
 *
 *              Booleans → 'true' / 'false'
 *              Numbers / Dates → their JSON string representation
 *              Strings → verbatim
 *              null → '' (empty string)
 *
 *              Returns the Id of the Underwriting_Disclosure__c anchor so the
 *              caller can write Submission__c.Underwriting__c.
 *
 *              If the underwriting block is absent or empty, returns null and
 *              creates no records.
 */
public with sharing class RI_CapUnderwritingService {
    /**
     * @description Creates one Underwriting_Disclosure__c plus one
     *              Underwriting_Attribute__c per key in the input map.
     * @param underwriting Caller-supplied map (typically RI_CapDTO.underwriting)
     * @param accountId Salesforce Id of the matched/created Account
     * @return The new Underwriting_Disclosure__c.Id, or null if no records created
     */
    public static Id persist(Map<String, Object> underwriting, Id accountId) {
        if (underwriting == null || underwriting.isEmpty()) {
            return null;
        }
        Underwriting_Disclosure__c disclosure = new Underwriting_Disclosure__c();
        disclosure.Account__c = accountId;
        Database.insert(disclosure, true);

        List<Underwriting_Attribute__c> attrs = new List<Underwriting_Attribute__c>();
        for (String key : underwriting.keySet()) {
            if (String.isBlank(key)) {
                continue;
            }
            Underwriting_Attribute__c attr = new Underwriting_Attribute__c();
            attr.Underwriting_Disclosure__c = disclosure.Id;
            attr.Attribute_Key__c = truncate(key, 80);
            attr.Attribute_Value__c = truncate(stringify(underwriting.get(key)), 255);
            attrs.add(attr);
        }
        if (!attrs.isEmpty()) {
            Database.insert(attrs, true);
        }
        return disclosure.Id;
    }

    @TestVisible
    private static String stringify(Object v) {
        if (v == null) {
            return '';
        }
        if (v instanceof String) {
            return (String) v;
        }
        if (v instanceof Boolean) {
            return ((Boolean) v) ? 'true' : 'false';
        }
        // Numbers, Dates, nested Maps/Lists — let JSON.serialize handle them
        return JSON.serialize(v);
    }

    private static String truncate(String s, Integer maxLen) {
        if (s == null) {
            return null;
        }
        return s.length() > maxLen ? s.substring(0, maxLen) : s;
    }
}
