/**
 * @description REST endpoint: GET /api/v1/markets/carriers
 *
 * Paginated carrier directory. `CarrierSummary` shape — no appetites in the
 * response. When `agentId` resolves to a Salesforce Account, each carrier card
 * carries an `appointments[]` array.
 *
 * Query params:
 *   source   (required) — 'Renegade' | 'Agency Height'
 *   scope    (optional) — 'available' (default) | 'mine'. With 'mine', the
 *                         list is restricted to carriers where the resolved
 *                         agent has ≥1 `Appointment__c` row.
 *   agentId  (optional) — external Id; matched against `Account.AH_User_Id__c`.
 *                         Required-in-practice for scope=mine; when blank or
 *                         unresolved under scope=mine, an empty page (total=0)
 *                         is returned.
 *   searchText (optional) — free-text filter; returns only carriers whose Name
 *                         or Tags contain the term (case-insensitive contains).
 *   offset   (optional) — default 0
 *   size     (optional) — default 25, max 100
 */
@RestResource(urlMapping='/api/v1/markets/carriers')
global with sharing class RI_MarketsCarriersListAPI {
    /**
     * @description Handle GET on the list endpoint. Validates the query params, delegates to
     *              `RI_MarketsCarrierService.listCarriers`, and writes the `{ code, message, data }`
     *              envelope to the REST response. Validation failures map to their carried HTTP
     *              code; anything else collapses to HTTP 500.
     */
    @HttpGet
    global static void doGet() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        try {
            String source = req.params.get('source');
            String scopeParam = req.params.get('scope');
            String agentId = req.params.get('agentId');
            String searchTextParam = req.params.get('searchText');
            String offsetParam = req.params.get('offset');
            String sizeParam = req.params.get('size');
            Logger.info(
                'GET /api/v1/markets/carriers received: source=' +
                    source +
                    ', scope=' +
                    scopeParam +
                    ', agentId=' +
                    agentId +
                    ', searchText=' +
                    searchTextParam +
                    ', offset=' +
                    offsetParam +
                    ', size=' +
                    sizeParam
            );

            RI_ApiRequestValidator.validateSource(source);
            RI_ApiRequestValidator.assertAuthorizedForSource(source);
            String scope = RI_ApiRequestValidator.validateScope(scopeParam);
            String searchText = RI_ApiRequestValidator.normalizeSearchText(searchTextParam);

            RI_PageRequest page = RI_PageRequest.parse(offsetParam, sizeParam);

            RI_MarketsCarrierDTO.CarrierListPage data = RI_MarketsCarrierService.listCarriers(
                source,
                agentId,
                scope,
                searchText,
                page
            );

            Logger.info(
                'Carrier list returning ' +
                    data.pageInfo.count +
                    ' of ' +
                    data.pageInfo.total +
                    ' carrier(s); hasMore=' +
                    data.pageInfo.hasMore
            );
            RI_ApiResponseEnvelope.success(data).writeTo(res);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            Logger.warn('Carrier list request rejected [' + ve.httpCode + ']: ' + ve.getMessage());
            RI_ApiResponseEnvelope.error(ve.httpCode, ve.getMessage()).writeTo(res);
        } catch (Exception e) {
            Logger.error('Unexpected error listing carriers: ' + e.getMessage(), e);
            RI_ApiResponseEnvelope.error(RI_ApiErrorCode.SERVER_ERROR, RI_ApiErrorCode.MSG_SERVER_ERROR).writeTo(res);
        } finally {
            Logger.saveLog();
        }
    }
}
