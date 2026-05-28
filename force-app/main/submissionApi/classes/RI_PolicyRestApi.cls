/**
 * @description REST mirror for VRNA__Policy__c.
 *
 *              POST   /api/v2/policies                                   — create policy under accountId
 *              GET    /api/v2/policies                                   — list (?limit, ?offset, ?accountId, ?status, ?lineOfBusiness)
 *              GET    /api/v2/policies/{policyId}                  — read single
 *              GET    /api/v2/policies/{policyId}/quotes           — list Proposed_Carrier__c (read-only)
 *              GET    /api/v2/policies/{policyId}/documents        — list Document_Item__c (read-only)
 *              GET    /api/v2/policies/{policyId}/changes          — list VRNA__Change_Request_Endorsement__c (read-only)
 *              PATCH  /api/v2/policies/{policyId}                  — partial update
 *              PATCH  /api/v2/policies/{policyId}/coverages        — upsert coverage list
 *              PATCH  /api/v2/policies/{policyId}/drivers          — upsert driver list
 *              PATCH  /api/v2/policies/{policyId}/vehicles         — upsert vehicle list
 *              DELETE /api/v2/policies/{policyId}                  — soft delete (VRNA__Status__c=Cancelled)
 *
 *              Identity fields (`policyId`, `accountId`) carry the
 *              Salesforce Id on responses. Inbound `policyId` / `accountId`
 *              accept either the SF Id (15/18-char) or the legacy external
 *              key; the service resolves either form internally.
 */
@SuppressWarnings(
    'PMD.AvoidGlobalModifier, PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.ExcessivePublicCount'
)
@RestResource(urlMapping='/api/v2/cap/policies/*')
global with sharing class RI_PolicyRestApi {
    private static final String BASE_PATH = '/api/v2/cap/policies';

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
            String normalized = RI_CapRestApi.normalizeReservedKeys(rawBody);
            // Lookup-backed identity fields accept either bare strings or
            // objects on the wire; pre-normalize so the DTO sees a consistent
            // object form.
            normalized = RI_CapPolicyDTO.normalizeLookupRefs(normalized);
            CreateRequest body = (CreateRequest) JSON.deserialize(normalized, CreateRequest.class);
            if (body == null || body.policy == null) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'policy block is required');
                return;
            }
            VRNA__Policy__c created = RI_PolicyApiService.create(body.accountId, body.policy);
            Map<String, Object> data = new Map<String, Object>{
                'policyId' => created.Id,
                'accountId' => created.VRNA__Account__c
            };
            sendSuccess(RI_ResponseCode.CREATED, 'Policy created', data);
        } catch (Exception e) {
            Logger.error('Policy POST failure: ' + e.getMessage());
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
            Route route = parseRoute(req.requestURI);
            if (route == null || String.isBlank(route.policyId)) {
                handleList(req);
                return;
            }
            if (String.isNotBlank(route.subResource)) {
                handleGetSubResource(route);
                return;
            }
            VRNA__Policy__c record = RI_PolicyApiService.read(route.policyId);
            sendSuccess(RI_ResponseCode.OK, 'ok', toMap(RI_PolicyReadDTO.fromRecord(record)));
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Policy GET failure: ' + e.getMessage());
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
            Route route = parseRoute(req.requestURI);
            if (route == null || String.isBlank(route.policyId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'policyId is required in path');
                return;
            }
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            String normalized = RI_CapRestApi.normalizeReservedKeys(rawBody);
            Map<String, Object> data;
            String message;
            switch on route.subResource {
                when 'coverages' {
                    RI_PolicyPatchDTO.CoverageCollection dto = (RI_PolicyPatchDTO.CoverageCollection) JSON.deserialize(
                        normalized,
                        RI_PolicyPatchDTO.CoverageCollection.class
                    );
                    List<RI_Coverage__c> saved = RI_PolicyPatchService.patchCoverages(route.policyId, dto);
                    data = new Map<String, Object>{ 'coverageCount' => saved.size() };
                    message = 'Coverages upserted';
                }
                when 'drivers' {
                    RI_PolicyPatchDTO.DriverCollection dto = (RI_PolicyPatchDTO.DriverCollection) JSON.deserialize(
                        normalized,
                        RI_PolicyPatchDTO.DriverCollection.class
                    );
                    List<Driver__c> saved = RI_PolicyPatchService.patchDrivers(route.policyId, dto);
                    data = new Map<String, Object>{ 'driverCount' => saved.size() };
                    message = 'Drivers upserted';
                }
                when 'vehicles' {
                    RI_PolicyPatchDTO.VehicleCollection dto = (RI_PolicyPatchDTO.VehicleCollection) JSON.deserialize(
                        normalized,
                        RI_PolicyPatchDTO.VehicleCollection.class
                    );
                    List<Vehicle__c> saved = RI_PolicyPatchService.patchVehicles(route.policyId, dto);
                    data = new Map<String, Object>{ 'vehicleCount' => saved.size() };
                    message = 'Vehicles upserted';
                }
                when else {
                    RI_PolicyPatchDTO dto = (RI_PolicyPatchDTO) JSON.deserialize(normalized, RI_PolicyPatchDTO.class);
                    VRNA__Policy__c saved = RI_PolicyPatchService.patch(route.policyId, dto);
                    data = new Map<String, Object>{
                        'policyId' => route.policyId,
                        'updatedAt' => saved.LastModifiedDate
                    };
                    message = 'Policy updated';
                }
            }
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage(message);
            resp.setData(data);
            RI_ApiResponseHelper.setResponse(resp);
        } catch (Exception e) {
            Logger.error('Policy PATCH failure: ' + e.getMessage());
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
            Route route = parseRoute(req.requestURI);
            if (route == null || String.isBlank(route.policyId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'policyId is required in path');
                return;
            }
            if (String.isNotBlank(route.subResource)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'DELETE sub-resource not supported');
                return;
            }
            VRNA__Policy__c result = RI_PolicyApiService.softDelete(route.policyId);
            Map<String, Object> data = new Map<String, Object>{
                'policyId' => result.Id,
                'status' => result.VRNA__Status__c
            };
            sendSuccess(RI_ResponseCode.OK, 'Policy soft-deleted', data);
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('Policy DELETE failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleGetSubResource(Route route) {
        switch on route.subResource {
            when 'quotes' {
                List<RI_PolicyRelatedDTO.QuoteRef> items = RI_PolicyRelatedService.readQuotes(route.policyId);
                Map<String, Object> data = new Map<String, Object>{ 'items' => items, 'totalCount' => items.size() };
                sendSuccess(RI_ResponseCode.OK, 'ok', data);
            }
            when 'documents' {
                List<RI_PolicyRelatedDTO.DocumentRef> items = RI_PolicyRelatedService.readDocuments(route.policyId);
                Map<String, Object> data = new Map<String, Object>{ 'items' => items, 'totalCount' => items.size() };
                sendSuccess(RI_ResponseCode.OK, 'ok', data);
            }
            when 'changes' {
                List<RI_PolicyRelatedDTO.ChangeRef> items = RI_PolicyRelatedService.readChanges(route.policyId);
                Map<String, Object> data = new Map<String, Object>{ 'items' => items, 'totalCount' => items.size() };
                sendSuccess(RI_ResponseCode.OK, 'ok', data);
            }
            when else {
                sendError(RI_ResponseCode.BAD_REQUEST, 'GET sub-resource not supported: ' + route.subResource);
            }
        }
    }

    private static void handleList(RestRequest req) {
        Map<String, String> params = req.params == null ? new Map<String, String>() : req.params;
        Integer queryLimit = parseInt(params.get('limit'));
        Integer queryOffset = parseInt(params.get('offset'));
        Map<String, Object> result = RI_PolicyApiService.findAll(
            queryLimit,
            queryOffset,
            params.get('accountId'),
            params.get('status'),
            params.get('lineOfBusiness'),
            parseBool(params.get('isActive'))
        );
        List<VRNA__Policy__c> items = (List<VRNA__Policy__c>) result.get('items');
        Map<String, Object> data = new Map<String, Object>();
        data.put('items', RI_PolicyReadDTO.fromRecords(items));
        data.put('totalCount', result.get('totalCount'));
        data.put('limit', result.get('queryLimit'));
        data.put('offset', result.get('queryOffset'));
        RestContext.response.addHeader('X-Total-Count', String.valueOf(result.get('totalCount')));
        sendSuccess(RI_ResponseCode.OK, 'ok', data);
    }

    @TestVisible
    private class Route {
        public String policyId;
        public String subResource;
    }

    @TestVisible
    private static Route parseRoute(String uri) {
        String tail = RI_RestPathUtil.tailAfter(uri, BASE_PATH);
        if (String.isBlank(tail)) {
            return null;
        }
        Route r = new Route();
        Integer slash = tail.indexOf('/');
        if (slash < 0) {
            r.policyId = RI_RestPathUtil.decodePathSegment(tail);
            r.subResource = null;
        } else {
            r.policyId = RI_RestPathUtil.decodePathSegment(tail.substring(0, slash));
            // Sub-resource is a fixed keyword (coverages|drivers|vehicles), no decode needed.
            r.subResource = tail.substring(slash + 1).toLowerCase();
        }
        return r;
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

    /**
     * @description Tri-state boolean parse for query strings:
     *              - blank/null → null (no filter)
     *              - "true"/"1" → true
     *              - "false"/"0" → false
     *              - anything else → null (forgiving, same as missing)
     */
    private static Boolean parseBool(String val) {
        if (String.isBlank(val)) {
            return null;
        }
        String v = val.trim().toLowerCase();
        if (v == 'true' || v == '1') {
            return true;
        }
        if (v == 'false' || v == '0') {
            return false;
        }
        return null;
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
        public RI_CapPolicyDTO.PolicyDTO policy;
    }
}
