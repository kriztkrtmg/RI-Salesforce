/**
 * @description       : MCP REST endpoint for Document Item features. Routes GET and POST requests
 *                      to RI_DocumentItemController based on the URL path suffix.
 *                        GET  /api/v2/mcp/documents/items/{parentId}?parentType=Policy -> getDocumentItems
 *                        POST /api/v2/mcp/documents/request                            -> createDocumentItemsFromGenCodes
 *                        POST /api/v2/mcp/documents/update-status                      -> mark* actions
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/documents/*')
global with sharing class RI_MCP_DocumentAPI {
    private static final String BASE_PATH = '/api/v2/mcp/documents';
    private static final String RESOURCE_ITEMS = 'items';
    private static final String RESOURCE_REQUEST = 'request';
    private static final String RESOURCE_UPDATE_STATUS = 'update-status';

    private static final String ACTION_MARK_UPLOADED = 'mark_uploaded';
    private static final String ACTION_MARK_REQUESTED = 'mark_requested';
    private static final String ACTION_MARK_CANCELLED = 'mark_cancelled';
    private static final String ACTION_MARK_CANCELLED_WITH_REASON = 'mark_cancelled_with_reason';
    private static final String ACTION_MARK_ESIGN_REQUESTED = 'mark_esign_requested';
    private static final String ACTION_MARK_WAIVER_REQUESTED = 'mark_waiver_requested';

    private static final String DEFAULT_PARENT_TYPE = 'Policy';

    /** @description Request body for creating document items from gen-codes. */
    public class DocumentRequestBody {
        public String parentId;
        public String parentType;
        public Map<String, String> documentTypes;
        public String otherDocuments;
        public String source;
    }

    /** @description Request body for updating a document item status. */
    public class UpdateStatusBody {
        public String itemId;
        public String action;
        public String vdocsDocId;
        public String fileName;
        public String reason;
        public String eSignSubmissionId;
        public String waiverSubmissionId;
    }

    /**
     * @description Routes GET requests to the appropriate document retrieval method.
     *   GET /api/v2/mcp/documents/items/{parentId}?parentType=Policy -> getDocumentItems
     */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            Logger.info('MCP Document GET request URI: ' + requestUri);

            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();
            if (pathSuffix.startsWith('/')) {
                pathSuffix = pathSuffix.substring(1);
            }
            List<String> segments = pathSuffix.split('/');

            if (segments.isEmpty() || String.isBlank(segments[0])) {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Resource not specified.');
                return;
            }

            String resource = segments[0];

            if (RESOURCE_ITEMS.equals(resource)) {
                if (segments.size() < 2 || String.isBlank(segments[1])) {
                    sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'parentId is required.');
                    return;
                }
                handleGetItems(segments[1]);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown resource: ' + resource);
            }
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Document GET service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Document GET unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Routes POST requests to the appropriate document action method.
     *   POST /api/v2/mcp/documents/request       -> createDocumentItemsFromGenCodes
     *   POST /api/v2/mcp/documents/update-status -> mark* actions
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Document POST request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();
            if (pathSuffix.startsWith('/')) {
                pathSuffix = pathSuffix.substring(1);
            }
            List<String> segments = pathSuffix.split('/');
            String resource = segments.isEmpty() ? '' : segments[0];

            if (RESOURCE_REQUEST.equals(resource)) {
                handleCreateRequest(body);
            } else if (RESOURCE_UPDATE_STATUS.equals(resource)) {
                handleUpdateStatus(body);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown resource: ' + resource);
            }
        } catch (JSONException ex) {
            Logger.error('MCP Document POST JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Document POST service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Document POST unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleGetItems(String parentIdStr) {
        Id parentId;
        try {
            parentId = Id.valueOf(parentIdStr);
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid parentId: ' + parentIdStr);
            return;
        }

        String parentType = RestContext.request.params.get('parentType');
        if (String.isBlank(parentType)) {
            parentType = DEFAULT_PARENT_TYPE;
        }

        // Call service directly to avoid RI_ServiceException from @AuraEnabled wrapper
        List<Document_Item__c> items = RI_DocumentItemService.getDocumentItems(parentId, parentType);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(items);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCreateRequest(String body) {
        DocumentRequestBody req = (DocumentRequestBody) JSON.deserialize(body, DocumentRequestBody.class);

        if (req == null || String.isBlank(req.parentId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'parentId is required.');
            return;
        }

        Id parentId;
        try {
            parentId = Id.valueOf(req.parentId);
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid parentId: ' + req.parentId);
            return;
        }

        String parentType = String.isBlank(req.parentType) ? DEFAULT_PARENT_TYPE : req.parentType;

        List<Document_Item__c> createdItems = RI_DocumentItemController.createDocumentItemsFromGenCodes(
            parentId,
            parentType,
            req.documentTypes,
            req.otherDocuments
        );

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.CREATED);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(createdItems);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleUpdateStatus(String body) {
        UpdateStatusBody req = (UpdateStatusBody) JSON.deserialize(body, UpdateStatusBody.class);

        if (req == null || String.isBlank(req.itemId)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'itemId is required.');
            return;
        }
        if (String.isBlank(req.action)) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'action is required.');
            return;
        }

        Id itemId;
        try {
            itemId = Id.valueOf(req.itemId);
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid itemId: ' + req.itemId);
            return;
        }

        // Call RI_DocumentItemService directly to avoid RI_ServiceException from @AuraEnabled controller
        if (ACTION_MARK_UPLOADED.equals(req.action)) {
            Document_Item__c updated = RI_DocumentItemService.markAsUploaded(itemId, req.vdocsDocId, req.fileName);
            sendSuccessData(updated);
        } else if (ACTION_MARK_REQUESTED.equals(req.action)) {
            RI_DocumentItemService.markAsRequested(itemId);
            sendSuccessNoData();
        } else if (ACTION_MARK_CANCELLED.equals(req.action)) {
            RI_DocumentItemService.markAsCancelled(itemId);
            sendSuccessNoData();
        } else if (ACTION_MARK_CANCELLED_WITH_REASON.equals(req.action)) {
            RI_DocumentItemService.markAsCancelledWithReason(itemId, req.reason);
            sendSuccessNoData();
        } else if (ACTION_MARK_ESIGN_REQUESTED.equals(req.action)) {
            RI_DocumentItemService.markAsESignRequested(itemId, req.eSignSubmissionId);
            sendSuccessNoData();
        } else if (ACTION_MARK_WAIVER_REQUESTED.equals(req.action)) {
            RI_DocumentItemService.markAsWaiverRequested(itemId, req.waiverSubmissionId);
            sendSuccessNoData();
        } else {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Unknown action: ' + req.action);
        }
    }

    private static void sendSuccessData(Object data) {
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(data);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendSuccessNoData() {
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Document error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
