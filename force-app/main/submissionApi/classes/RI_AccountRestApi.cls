/**
 * @description REST mirror for Account.
 *
 *              POST   /api/v2/accounts                       — create Account (+ optional business block)
 *              GET    /api/v2/accounts                       — list (?limit, ?offset, ?accountType=individual|commercial)
 *              GET    /api/v2/accounts/{accountId}     — read single
 *              PATCH  /api/v2/accounts/{accountId}     — partial update (existing behavior)
 *              DELETE /api/v2/accounts/{accountId}     — soft delete (Customer_Status__c = Inactive)
 *
 *              External callers identify rows by Legacy_AccountId__c.
 *              Salesforce Ids are never returned in response bodies.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.ExcessivePublicCount')
@RestResource(urlMapping='/api/v2/cap/accounts/*')
global with sharing class RI_AccountRestApi {
    private static final String BASE_PATH = '/api/v2/cap/accounts';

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
            if (body == null || body.account == null) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'account block is required');
                return;
            }
            Account created = RI_AccountService.create(body.account, body.business);
            Map<String, Object> data = new Map<String, Object>{ 'accountId' => created.Legacy_AccountId__c };
            sendSuccess(RI_ResponseCode.CREATED, 'Account created', data);
        } catch (Exception e) {
            Logger.error('Account POST failure: ' + e.getMessage());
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
            String accountId = extractPathId(req.requestURI);
            if (String.isBlank(accountId)) {
                handleList(req);
                return;
            }
            Account record = RI_AccountService.read(accountId);
            sendSuccess(RI_ResponseCode.OK, 'ok', toMap(RI_AccountReadDTO.fromRecordWithContacts(record)));
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Account GET failure: ' + e.getMessage());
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
            String accountId = extractPathId(req.requestURI);
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            RI_AccountPatchDTO dto = (RI_AccountPatchDTO) JSON.deserialize(rawBody, RI_AccountPatchDTO.class);
            Account result = RI_AccountPatchService.patch(accountId, dto);
            Map<String, Object> data = new Map<String, Object>();
            data.put('accountId', accountId);
            data.put('updatedAt', result.LastModifiedDate);
            sendSuccess(RI_ResponseCode.OK, 'Account updated', data);
        } catch (Exception e) {
            Logger.error('Account PATCH failure: ' + e.getMessage());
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
            String accountId = extractPathId(req.requestURI);
            if (String.isBlank(accountId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'accountId path parameter is required');
                return;
            }
            Account result = RI_AccountService.softDelete(accountId);
            Map<String, Object> data = new Map<String, Object>{
                'accountId' => result.Legacy_AccountId__c,
                'softDeleted' => true
            };
            sendSuccess(RI_ResponseCode.OK, 'Account soft-deleted', data);
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Account DELETE failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleList(RestRequest req) {
        Map<String, String> params = req.params == null ? new Map<String, String>() : req.params;
        Integer queryLimit = parseInt(params.get('limit'));
        Integer queryOffset = parseInt(params.get('offset'));
        // accountType filter — individual | commercial (matches the spec's enum)
        String accountType = params.get('accountType');

        Map<String, Object> result = RI_AccountService.findAll(queryLimit, queryOffset, accountType);
        List<Account> items = (List<Account>) result.get('items');
        Map<String, Object> data = new Map<String, Object>();
        data.put('items', RI_AccountReadDTO.fromRecords(items));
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
        public RI_SubmissionDTO.AccountDTO account;
        public RI_SubmissionDTO.BusinessDTO business;
    }
}
