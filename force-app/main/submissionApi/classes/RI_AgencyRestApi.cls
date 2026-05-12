/**
 * @description REST mirror for Agency__c.
 *
 *              POST   /api/v2/agencies                          — create Agency
 *              GET    /api/v2/agencies                          — list (?limit, ?offset, ?agencyStatus, ?agencyType)
 *              GET    /api/v2/agencies/{externalAgencyId}       — read single
 *              PATCH  /api/v2/agencies/{externalAgencyId}       — partial update
 *              DELETE /api/v2/agencies/{externalAgencyId}       — soft delete (Agency_Status__c=Closed)
 *
 *              Externals key on External_Agency_Id__c. Salesforce Ids are not returned.
 *              Compound Address fields are not exposed (out of scope for this mirror).
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.ExcessivePublicCount')
@RestResource(urlMapping='/api/v2/cap/agencies/*')
global with sharing class RI_AgencyRestApi {
    private static final String BASE_PATH = '/api/v2/cap/agencies';

    @HttpPost
    global static void handlePost() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            if (String.isBlank(rawBody)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Request body is required');
                return;
            }
            RI_AgencyDTO dto = (RI_AgencyDTO) JSON.deserialize(rawBody, RI_AgencyDTO.class);
            Agency__c created = RI_AgencyService.create(dto);
            Map<String, Object> data = new Map<String, Object>{ 'externalAgencyId' => created.External_Agency_Id__c };
            sendSuccess(RI_ResponseCode.CREATED, 'Agency created', data);
        } catch (Exception e) {
            Logger.error('Agency POST failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    @HttpGet
    global static void handleGet() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String externalAgencyId = extractPathId(req.requestURI);
            if (String.isBlank(externalAgencyId)) {
                handleList(req);
                return;
            }
            Agency__c record = RI_AgencyService.read(externalAgencyId);
            sendSuccess(RI_ResponseCode.OK, 'ok', toMap(RI_AgencyReadDTO.fromRecord(record)));
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Agency GET failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    @HttpPatch
    global static void handlePatch() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String externalAgencyId = extractPathId(req.requestURI);
            if (String.isBlank(externalAgencyId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'externalAgencyId path parameter is required');
                return;
            }
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            RI_AgencyDTO dto = (RI_AgencyDTO) JSON.deserialize(rawBody, RI_AgencyDTO.class);
            Agency__c result = RI_AgencyService.patch(externalAgencyId, dto);
            Map<String, Object> data = new Map<String, Object>{
                'externalAgencyId' => result.External_Agency_Id__c,
                'updatedAt' => result.LastModifiedDate
            };
            sendSuccess(RI_ResponseCode.OK, 'Agency updated', data);
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Agency PATCH failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    @HttpDelete
    global static void handleDelete() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String externalAgencyId = extractPathId(req.requestURI);
            if (String.isBlank(externalAgencyId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'externalAgencyId path parameter is required');
                return;
            }
            Agency__c result = RI_AgencyService.softDelete(externalAgencyId);
            Map<String, Object> data = new Map<String, Object>{
                'externalAgencyId' => result.External_Agency_Id__c,
                'agencyStatus' => result.Agency_Status__c
            };
            sendSuccess(RI_ResponseCode.OK, 'Agency soft-deleted', data);
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Agency DELETE failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleList(RestRequest req) {
        Map<String, String> params = req.params == null ? new Map<String, String>() : req.params;
        Integer queryLimit = parseInt(params.get('limit'));
        Integer queryOffset = parseInt(params.get('offset'));
        Map<String, Object> result = RI_AgencyService.findAll(
            queryLimit,
            queryOffset,
            params.get('agencyStatus'),
            params.get('agencyType')
        );
        List<Agency__c> items = (List<Agency__c>) result.get('items');
        Map<String, Object> data = new Map<String, Object>();
        data.put('items', RI_AgencyReadDTO.fromRecords(items));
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
