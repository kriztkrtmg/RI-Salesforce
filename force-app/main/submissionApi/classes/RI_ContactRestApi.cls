/**
 * @description REST mirror for Contact.
 *
 *              POST   /api/v2/contacts                        — create Contact under accountId
 *              GET    /api/v2/contacts                        — list (?limit, ?offset, ?accountId, ?role)
 *              GET    /api/v2/contacts/{contactId}      — read single
 *              PATCH  /api/v2/contacts/{contactId}      — partial update (existing behavior)
 *              DELETE /api/v2/contacts/{contactId}      — soft delete (recycle bin)
 *
 *              Identity fields (`contactId`, `accountId`) carry the
 *              Salesforce Id on responses. Inbound `contactId` / `accountId`
 *              accept either the SF Id (15/18-char) or the legacy external
 *              key.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.ExcessivePublicCount')
@RestResource(urlMapping='/api/v2/cap/contacts/*')
global with sharing class RI_ContactRestApi {
    private static final String BASE_PATH = '/api/v2/cap/contacts';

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
            CreateRequest body = (CreateRequest) JSON.deserialize(rawBody, CreateRequest.class);
            if (body == null || body.contact == null) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'contact block is required');
                return;
            }
            Contact created = RI_ContactService.create(body.accountId, body.contact);
            Map<String, Object> data = new Map<String, Object>{
                'contactId' => created.Id,
                'accountId' => created.AccountId
            };
            sendSuccess(RI_ResponseCode.CREATED, 'Contact created', data);
        } catch (Exception e) {
            Logger.error('Contact POST failure: ' + e.getMessage());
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
            String contactId = extractPathId(req.requestURI);
            if (String.isBlank(contactId)) {
                handleList(req);
                return;
            }
            Contact record = RI_ContactService.read(contactId);
            sendSuccess(RI_ResponseCode.OK, 'ok', toMap(RI_ContactReadDTO.fromRecord(record)));
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Contact GET failure: ' + e.getMessage());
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
            String contactId = extractPathId(req.requestURI);
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            RI_ContactPatchDTO dto = (RI_ContactPatchDTO) JSON.deserialize(rawBody, RI_ContactPatchDTO.class);
            Contact result = RI_ContactPatchService.patch(contactId, dto);
            Map<String, Object> data = new Map<String, Object>{
                'contactId' => contactId,
                'updatedAt' => result.LastModifiedDate
            };
            sendSuccess(RI_ResponseCode.OK, 'Contact updated', data);
        } catch (Exception e) {
            Logger.error('Contact PATCH failure: ' + e.getMessage());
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
            String contactId = extractPathId(req.requestURI);
            if (String.isBlank(contactId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'contactId path parameter is required');
                return;
            }
            RI_ContactService.softDelete(contactId);
            Map<String, Object> data = new Map<String, Object>{ 'contactId' => contactId };
            sendSuccess(RI_ResponseCode.OK, 'Contact soft-deleted', data);
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Contact DELETE failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleList(RestRequest req) {
        Map<String, String> params = req.params == null ? new Map<String, String>() : req.params;
        Integer queryLimit = parseInt(params.get('limit'));
        Integer queryOffset = parseInt(params.get('offset'));
        Map<String, Object> result = RI_ContactService.findAll(
            queryLimit,
            queryOffset,
            params.get('accountId'),
            params.get('role')
        );
        List<Contact> items = (List<Contact>) result.get('items');
        Map<String, Object> data = new Map<String, Object>();
        data.put('items', RI_ContactReadDTO.fromRecords(items));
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

    public class CreateRequest {
        public String accountId;
        public RI_CapDTO.ContactDTO contact;
    }
}
