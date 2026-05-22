/**
 * POST /api/v1/markets/carriers/search request body.
 *
 * source is the only required field. All other fields are optional filters.
 * No offset/size — the search endpoint returns all matches in one response
 * (per AHP-55 v5.0.0).
 *
 * Carrier-match filters (state, lob, regulation, appointmentType, amBest) are
 * evaluated conjunctively against appetite rows or carrier-level fields. naics
 * is the appetite-level exception — it decides carrier inclusion via exact
 * match on Carrier_Attribute__c.Eligible_NAICS__c.
 */
public with sharing class RI_MarketsSearchRequestDTO {
    public String source;
    public String agentId;
    public String state;
    public List<String> lob;
    public String naics;
    public String regulation;
    public String appointmentType;
    public List<String> amBest;

    public static RI_MarketsSearchRequestDTO parse(String body) {
        if (String.isBlank(body)) {
            return new RI_MarketsSearchRequestDTO();
        }
        return (RI_MarketsSearchRequestDTO) JSON.deserialize(body, RI_MarketsSearchRequestDTO.class);
    }
}
