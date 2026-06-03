/**
 * @description REST endpoint: POST /api/v1/markets/appointment-requests
 *
 * Creates a carrier appointment request for an external partner (Agency Height
 * first, Renegade portals next). Inserts a `Request__c`; the existing
 * AfterInsert trigger spawns the companion `Appointment__c`; the service then
 * registers a `Callback__c` for appointment.status_changed.
 *
 * Mirrors `RI_MarketsCarriersSearchAPI`: parse body → authorize → validate →
 * service → envelope. Status mapping:
 *   - fresh create        → 201 Created
 *   - idempotent replay   → 200 OK (same key + same body)
 *   - validation failures → the ValidationException's carried httpCode
 *     (400 shape, 403 source, 404 agent/carrier, 409 conflict, 422 business)
 *   - anything else       → 500 Server Error
 *
 * `with sharing` — the integration user's access governs all DML/SOQL.
 */
@RestResource(urlMapping='/api/v1/markets/appointment-requests')
global with sharing class RI_AppointmentRequestAPI {
    /**
     * @description Handle POST on the appointment-requests endpoint. Parses the JSON body,
     *              authorizes the source, validates the body, delegates to
     *              `RI_AppointmentRequestService.createAppointmentRequest`, and writes the
     *              `{ code, message, data }` envelope. A fresh create returns 201; an
     *              idempotent replay returns 200. ValidationExceptions forward their carried
     *              HTTP code; unexpected errors collapse to 500.
     */
    @HttpPost
    global static void doPost() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        try {
            Logger.info('POST /api/v1/markets/appointment-requests received');
            String rawBody = readBody(req);
            RI_AppointmentRequestCreateDTO body = parseBody(rawBody);
            Logger.info(
                'Appointment request parsed: source=' +
                    body.source +
                    ', agentId=' +
                    body.agentId +
                    ', carrierId=' +
                    body.carrierId +
                    ', externalRequestId=' +
                    body.externalRequestId
            );

            RI_ApiRequestValidator.assertAuthorizedForSource(body.source);
            RI_AppointmentRequestValidator.validate(body);

            RI_AppointmentRequestService.CreateResult result = RI_AppointmentRequestService.createAppointmentRequest(
                body,
                rawBody
            );

            if (result.isReplay) {
                Logger.info('Appointment request idempotent replay; returning 200 for id: ' + result.data.id);
                RI_ApiResponseEnvelope.success(result.data).writeTo(res);
            } else {
                Logger.info('Appointment request created; returning 201 for id: ' + result.data.id);
                RI_ApiResponseEnvelope.created(result.data).writeTo(res);
            }
        } catch (RI_ApiRequestValidator.ValidationException ve) {
            Logger.warn('Appointment request rejected [' + ve.httpCode + ']: ' + ve.getMessage());
            RI_ApiResponseEnvelope.error(ve.httpCode, ve.getMessage()).writeTo(res);
        } catch (Exception e) {
            Logger.error('Unexpected error creating appointment request: ' + e.getMessage(), e);
            RI_ApiResponseEnvelope.error(RI_ApiErrorCode.SERVER_ERROR, RI_ApiErrorCode.MSG_SERVER_ERROR).writeTo(res);
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Read the raw request body, throwing a 400 ValidationException when absent.
     * @param req  The REST request.
     * @return     Raw body text.
     * @throws RI_ApiRequestValidator.ValidationException  400 when the body is missing.
     */
    private static String readBody(RestRequest req) {
        if (req.requestBody == null) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Request body is required'
            );
        }
        return req.requestBody.toString();
    }

    /**
     * @description Parse the raw body into a create DTO, mapping malformed JSON to a 400.
     * @param rawBody  Raw request body text.
     * @return         Parsed DTO.
     * @throws RI_ApiRequestValidator.ValidationException  400 when the body is not valid JSON.
     */
    private static RI_AppointmentRequestCreateDTO parseBody(String rawBody) {
        try {
            return RI_AppointmentRequestCreateDTO.parse(rawBody);
        } catch (Exception e) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'Malformed JSON request body'
            );
        }
    }
}
