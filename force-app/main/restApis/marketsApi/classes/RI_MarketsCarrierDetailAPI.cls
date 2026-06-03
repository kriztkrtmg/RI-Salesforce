/**
 * @description REST endpoint: GET /api/v1/markets/carriers/{carrierId}
 *
 * Returns one `Carrier` with its full source-scoped appetite footprint. When
 * `agentId` resolves to an Account, the carrier carries an `appointments[]`
 * array. Returns 404 when the carrier has no active appetites under the
 * requested source — source segregation is enforced at the detail endpoint
 * the same way it is at list/search.
 *
 * Path: /carriers/{id}
 * Query params:
 *   source   (required) — 'Renegade' | 'Agency Height'
 *   agentId  (optional) — external Id; matched against `Account.AH_User_Id__c`
 *
 * Routing note: this class uses the `/carriers/*` wildcard, so it would also
 * match `/carriers/search` if the more-specific search mapping ever stopped
 * winning. The defensive guard below rejects the literal segment `"search"`
 * with a 404 to keep the contract clean.
 */
@RestResource(urlMapping='/api/v1/markets/carriers/*')
global with sharing class RI_MarketsCarrierDetailAPI {
    /**
     * @description Handle GET on the detail endpoint. Extracts the trailing path segment as
     *              the carrier Id, validates query params, and delegates to
     *              `RI_MarketsCarrierService.getCarrier`. Writes the `{ code, message, data }`
     *              envelope; a null service result becomes a 404. Validation failures map
     *              to their carried HTTP code; anything else collapses to HTTP 500.
     */
    @HttpGet
    global static void doGet() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        try {
            Logger.info('GET /api/v1/markets/carriers/{id} received: uri=' + req.requestURI);
            String carrierIdParam = extractCarrierId(req.requestURI);
            if (carrierIdParam == 'search' || String.isBlank(carrierIdParam)) {
                Logger.warn('Carrier detail request missing/invalid carrier Id segment: ' + carrierIdParam);
                RI_ApiResponseEnvelope.error(RI_ApiErrorCode.NOT_FOUND, RI_ApiErrorCode.MSG_NOT_FOUND).writeTo(res);
                return;
            }

            String source = req.params.get('source');
            String agentId = req.params.get('agentId');
            Logger.info(
                'Carrier detail lookup: carrierId=' + carrierIdParam + ', source=' + source + ', agentId=' + agentId
            );

            RI_ApiRequestValidator.validateSource(source);
            RI_ApiRequestValidator.assertAuthorizedForSource(source);
            Id carrierId = RI_ApiRequestValidator.validateCarrierId(carrierIdParam);

            RI_MarketsCarrierDTO.Carrier carrier = RI_MarketsCarrierService.getCarrier(carrierId, source, agentId);

            if (carrier == null) {
                Logger.warn('Carrier not found for id=' + carrierId + ' under source=' + source + '; returning 404');
                RI_ApiResponseEnvelope.error(RI_ApiErrorCode.NOT_FOUND, 'Carrier not found').writeTo(res);
                return;
            }

            Logger.info('Carrier detail returning carrier id=' + carrier.id);
            RI_ApiResponseEnvelope.success(carrier).writeTo(res);
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            Logger.warn('Carrier detail request rejected [' + ve.httpCode + ']: ' + ve.getMessage());
            RI_ApiResponseEnvelope.error(ve.httpCode, ve.getMessage()).writeTo(res);
        } catch (Exception e) {
            Logger.error('Unexpected error retrieving carrier detail: ' + e.getMessage(), e);
            RI_ApiResponseEnvelope.error(RI_ApiErrorCode.SERVER_ERROR, RI_ApiErrorCode.MSG_SERVER_ERROR).writeTo(res);
        } finally {
            Logger.saveLog();
        }
    }

    private static String extractCarrierId(String uri) {
        if (String.isBlank(uri)) {
            return null;
        }
        String trimmed = uri.endsWith('/') ? uri.substring(0, uri.length() - 1) : uri;
        Integer lastSlash = trimmed.lastIndexOf('/');
        if (lastSlash < 0 || lastSlash == trimmed.length() - 1) {
            return null;
        }
        return trimmed.substring(lastSlash + 1);
    }
}
