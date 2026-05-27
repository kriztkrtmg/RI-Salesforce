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

    /**
     * @description Inverse of persist — reads the attribute rows for the
     *              given Underwriting_Disclosure__c and returns a key/value
     *              map. Values are surfaced as the strings persisted on
     *              Attribute_Value__c; consumers parse them per the known
     *              semantics of each key. The same shape POST accepted is
     *              returned in the GET response.
     * @param disclosureId The Underwriting_Disclosure__c Id (typically from
     *                     Submission__c.Underwriting__c). Null returns null.
     * @return Map<String, String> of attribute key → value, or null when the
     *         disclosureId is blank / no attribute rows exist.
     */
    public static Map<String, String> load(Id disclosureId) {
        if (disclosureId == null) {
            return null;
        }
        List<Underwriting_Attribute__c> rows = [
            SELECT Attribute_Key__c, Attribute_Value__c
            FROM Underwriting_Attribute__c
            WHERE Underwriting_Disclosure__c = :disclosureId
        ];
        if (rows.isEmpty()) {
            return null;
        }
        Map<String, String> out = new Map<String, String>();
        for (Underwriting_Attribute__c row : rows) {
            if (String.isNotBlank(row.Attribute_Key__c)) {
                out.put(row.Attribute_Key__c, row.Attribute_Value__c);
            }
        }
        return out;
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
