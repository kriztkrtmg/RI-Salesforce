/**
 * @description POST /api/v1/markets/carriers/search request body.
 *
 * `source` is the only required field. All other fields are optional filters.
 * No offset/size — the search endpoint returns all matches in one response
 * (per AHP-55 v5.0.0).
 *
 * Carrier-match filters (state, lob, regulation, appointmentType, amBest) are
 * evaluated conjunctively against appetite rows or carrier-level fields. `naics`
 * is the appetite-level exception — it decides carrier inclusion via exact
 * match on `Carrier_Attribute__c.Eligible_NAICS__c` in Apex (`RI_NaicsMatcher`).
 *
 * `searchText` is a free-text filter on carrier Name OR Tags (case-insensitive
 * contains). When supplied, only carriers whose name or tags contain the term
 * are returned. Applied on top of all other filters.
 *
 * `scope` mirrors the list endpoint: 'available' (default) returns every
 * matching carrier; 'mine' additionally intersects the match set with carriers
 * the resolved agent holds an `Appointment__c` against. Unlike the list
 * endpoint, search treats `scope=mine` with a blank/unresolved `agentId` as a
 * 400 (agentId is otherwise pure enrichment here) rather than an empty result.
 */
public with sharing class RI_MarketsSearchRequestDTO {
    public String source;
    public String agentId;
    public String scope;
    public String searchText;
    public String state;
    public List<String> lob;
    public String naics;
    public String regulation;
    public String appointmentType;
    public List<String> amBest;

    /**
     * @description Deserialize a raw JSON body into a search request DTO.
     *              Blank/null body returns an empty DTO so the endpoint can apply
     *              its required-field validation and surface a consistent 400.
     * @param body  Raw request body text.
     * @return      Populated DTO; never null.
     * @throws System.JSONException  When the body is non-blank and not valid JSON
     *                               or does not match the DTO shape. Endpoints catch
     *                               this and translate it into HTTP 400.
     */
    public static RI_MarketsSearchRequestDTO parse(String body) {
        if (String.isBlank(body)) {
            Logger.debug('Carrier search body is blank; returning empty DTO');
            return new RI_MarketsSearchRequestDTO();
        }
        Logger.debug('Parsing carrier search body (' + body.length() + ' chars)');
        return (RI_MarketsSearchRequestDTO) JSON.deserialize(body, RI_MarketsSearchRequestDTO.class);
    }
}
