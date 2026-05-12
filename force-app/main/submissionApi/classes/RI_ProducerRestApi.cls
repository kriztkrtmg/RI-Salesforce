/**
 * @description READ-ONLY REST mirror for Producer.
 *
 *              GET /api/v2/producers              — list (?limit, ?offset, ?activeOnly=true)
 *              GET /api/v2/producers/{username}   — read single
 *
 *              Producer = User where VRNA__Producer__c = true.
 *              Externals key on Username; SF User Ids never appear in responses.
 *              Create/update/delete are intentionally not exposed — User
 *              license, profile, and role assignment must happen out-of-band.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
@RestResource(urlMapping='/api/v2/cap/producers/*')
global with sharing class RI_ProducerRestApi {
    private static final String BASE_PATH = '/api/v2/cap/producers';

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
            User u = RI_ProducerService.read(username);
            sendSuccess(RI_ResponseCode.OK, 'ok', toMap(RI_ProducerReadDTO.fromRecord(u)));
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Producer GET failure: ' + e.getMessage());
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

        Map<String, Object> result = RI_ProducerService.findAll(queryLimit, queryOffset, activeOnly);
        List<User> items = (List<User>) result.get('items');
        Map<String, Object> data = new Map<String, Object>();
        data.put('items', RI_ProducerReadDTO.fromRecords(items));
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

    private static Map<String, Object> toMap(Object dto) {
        return (Map<String, Object>) JSON.deserializeUntyped(JSON.serialize(dto));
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
