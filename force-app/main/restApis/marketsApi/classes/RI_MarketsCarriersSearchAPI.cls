/**
 * @description REST endpoint: POST /api/v1/markets/carriers/search
 *
 * Filtered carrier search. `CarrierSummary` shape — no appetites in the
 * response, no pagination. Body is a JSON `RI_MarketsSearchRequestDTO`.
 *
 * Required: source.
 * Optional filters: agentId, scope, searchText, state, lob[], naics, regulation, appointmentType, amBest[].
 *
 * Match semantics: a carrier matches when ≥1 active appetite (filtered by
 * `Source__c`) satisfies ALL supplied filters together. NAICS is the only
 * appetite-level filter evaluated in Apex — it decides carrier membership via
 * exact-match against `Carrier_Attribute__c.Eligible_NAICS__c`.
 *
 * Scope: 'available' (default) returns the full match set; 'mine' intersects it
 * with carriers the resolved agent holds an `Appointment__c` against. Under
 * 'mine', a blank or unresolved `agentId` is a 400 (not an empty result).
 */
@RestResource(urlMapping='/api/v1/markets/carriers/search')
global with sharing class RI_MarketsCarriersSearchAPI {
    /**
     * @description Handle POST on the search endpoint. Parses the JSON body, validates each
     *              supplied filter, delegates to `RI_MarketsCarrierService.searchCarriers`,
     *              and writes the `{ code, message, data }` envelope. Missing/malformed
     *              body, missing source, or invalid filter values all collapse to HTTP 400;
     *              unexpected errors collapse to HTTP 500.
     */
    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        try {
            Logger.info('POST /api/v1/markets/carriers/search received');
            RI_MarketsSearchRequestDTO body = parseBody(req);
            Logger.info(
                'Carrier search filters: source=' +
                    body.source +
                    ', scope=' +
                    body.scope +
                    ', agentId=' +
                    body.agentId +
                    ', state=' +
                    body.state +
                    ', lob=' +
                    body.lob +
                    ', naics=' +
                    body.naics +
                    ', regulation=' +
                    body.regulation +
                    ', appointmentType=' +
                    body.appointmentType +
                    ', amBest=' +
                    body.amBest +
                    ', searchText=' +
                    body.searchText
            );

            RI_ApiRequestValidator.validateSource(body.source);
            RI_ApiRequestValidator.assertAuthorizedForSource(body.source);
            body.scope = RI_ApiRequestValidator.validateScope(body.scope);
            body.searchText = RI_ApiRequestValidator.normalizeSearchText(body.searchText);
            RI_ApiRequestValidator.validateStateCode(body.state);
            RI_ApiRequestValidator.validateNaics(body.naics);
            RI_ApiRequestValidator.validateRegulation(body.regulation);
            RI_ApiRequestValidator.validateAppointmentType(body.appointmentType);

            RI_MarketsCarrierDTO.CarrierSearchResult data = RI_MarketsCarrierService.searchCarriers(body);

            Logger.info('Carrier search matched ' + data.carriers.size() + ' carrier(s)');
            RI_ApiResponseEnvelope.success(data).writeTo(res);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            Logger.warn('Carrier search request rejected [' + ve.httpCode + ']: ' + ve.getMessage());
            RI_ApiResponseEnvelope.error(ve.httpCode, ve.getMessage()).writeTo(res);
        } catch (Exception e) {
            Logger.error('Unexpected error searching carriers: ' + e.getMessage(), e);
            RI_ApiResponseEnvelope.error(RI_ApiErrorCode.SERVER_ERROR, RI_ApiErrorCode.MSG_SERVER_ERROR).writeTo(res);
        } finally {
            Logger.saveLog();
        }
    }

    private static RI_MarketsSearchRequestDTO parseBody(RestRequest req) {
        if (req.requestBody == null) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Request body is required'
            );
        }
        String raw = req.requestBody.toString();
        try {
            return RI_MarketsSearchRequestDTO.parse(raw);
        } catch (Exception e) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Malformed JSON request body'
            );
        }
    }
}
