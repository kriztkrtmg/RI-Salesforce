/**
 * @description READ-ONLY REST mirror for Sub-Producer.
 *
 *              GET /api/v2/sub-producers              — list (?limit, ?offset, ?externalAgencyId, ?activeOnly)
 *              GET /api/v2/sub-producers/{username}   — read all memberships for the user
 *
 *              Sub-Producer = Agency_Member__c whose User has an
 *              Employee_Record_Account__r.VRNA__Vendor_Type__c = 'Sub-Producer'.
 *              A user may belong to multiple agencies; the read endpoint returns
 *              one entry per membership.
 *              Externals key on Username; SF Ids never appear.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
@RestResource(urlMapping='/api/v2/cap/sub-producers/*')
global with sharing class RI_SubProducerRestApi {
    private static final String BASE_PATH = '/api/v2/cap/sub-producers';

    @HttpGet
    global static void handleGet() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String username = extractPathId(req.requestURI);
            if (String.isBlank(username)) {
                handleList(req);
                return;
            }
            List<Agency_Member__c> memberships = RI_SubProducerService.read(username);
            Map<String, Object> data = new Map<String, Object>();
            data.put('username', username);
            data.put('memberships', RI_SubProducerReadDTO.fromRecords(memberships));
            sendSuccess(RI_ResponseCode.OK, 'ok', data);
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Sub-Producer GET failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleList(RestRequest req) {
        Map<String, String> params = req.params == null ? new Map<String, String>() : req.params;
        Integer queryLimit = parseInt(params.get('limit'));
        Integer queryOffset = parseInt(params.get('offset'));
        Boolean activeOnly = 'true'.equalsIgnoreCase(params.get('activeOnly'));
        Map<String, Object> result = RI_SubProducerService.findAll(
            queryLimit,
            queryOffset,
            params.get('externalAgencyId'),
            activeOnly
        );
        List<Agency_Member__c> items = (List<Agency_Member__c>) result.get('items');
        Map<String, Object> data = new Map<String, Object>();
        data.put('items', RI_SubProducerReadDTO.fromRecords(items));
        data.put('totalCount', result.get('totalCount'));
        data.put('limit', result.get('queryLimit'));
        data.put('offset', result.get('queryOffset'));
        RestContext.response.addHeader('X-Total-Count', String.valueOf(result.get('totalCount')));
        sendSuccess(RI_ResponseCode.OK, 'ok', data);
    }

    @TestVisible
    private static String extractPathId(String uri) {
        String tail = RI_RestPathUtil.tailAfter(uri, BASE_PATH);
        return String.isBlank(tail) ? null : RI_RestPathUtil.decodePathSegment(tail);
    }

    private static Integer parseInt(String val) {
        if (String.isBlank(val)) {
            return null;
        }
        try {
            return Integer.valueOf(val);
        } catch (Exception e) {
            return null;
        }
    }

    private static void sendSuccess(RI_ResponseCode code, String message, Map<String, Object> data) {
        RI_SuccessResponse resp = new RI_SuccessResponse(code);
        resp.setMessage(message);
        resp.setData(data);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendError(RI_ResponseCode code, String message) {
        CalloutException e = new CalloutException(message);
        RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(code, new List<RI_ApiError>{ new RI_ApiError(e) }));
    }
}
