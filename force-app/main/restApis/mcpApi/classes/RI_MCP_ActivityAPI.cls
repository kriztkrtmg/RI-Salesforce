/**
 * @description REST endpoint exposing activity-timeline, notes, and task-creation capabilities
 *              for MCP callers. All mutations require appropriate sharing and CRUD on the
 *              underlying objects; the class inherits `with sharing` enforcement.
 *
 * GET routes (parse path after BASE_PATH, split on "/"):
 *   GET /api/v2/mcp/activities/timeline/{recordId}        → getActivities(recordId)
 *   GET /api/v2/mcp/activities/timeline/{policyId}/prior  → getPriorPolicyActivities(policyId)
 *   GET /api/v2/mcp/activities/notes/{recordId}           → getNotes(recordId)
 *
 * POST routes (route by first path segment after BASE_PATH):
 *   POST /api/v2/mcp/activities/tasks   → RI_MCPTaskService.createTask(body)
 *   POST /api/v2/mcp/activities/notes   → RI_NotesController.saveNoteRecord(body)
 *
 * @author MCP API
 * @group  MCP API
 */
@RESTResource(urlMapping='/api/v2/mcp/activities/*')
global with sharing class RI_MCP_ActivityAPI {
    private static final String BASE_PATH = '/api/v2/mcp/activities/';

    // ─────────────────────────────────────────────────────────────────────────
    // GET
    // ─────────────────────────────────────────────────────────────────────────

    /** @description Routes GET requests to activity timeline or notes retrieval. */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();

            if (String.isEmpty(pathSuffix)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Resource path is required.');
                return;
            }

            List<String> segments = pathSuffix.split('/');
            String resource = segments[0]; // "timeline" | "notes"
            String recordId = segments.size() > 1 ? segments[1] : null;
            String subOp = segments.size() > 2 ? segments[2] : null; // "prior"

            if (String.isEmpty(recordId)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Record ID is required.');
                return;
            }

            if ('timeline'.equals(resource)) {
                if ('prior'.equals(subOp)) {
                    handleGetPriorActivities(recordId);
                } else {
                    handleGetTimeline(recordId);
                }
            } else if ('notes'.equals(resource)) {
                handleGetNotes(recordId);
            } else {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Unsupported resource: ' + resource + '. Valid values: timeline, notes.'
                );
            }
        } catch (Exception ex) {
            Logger.error('RI_MCP_ActivityAPI.doGet error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST
    // ─────────────────────────────────────────────────────────────────────────

    /** @description Routes POST requests to task or note creation. */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();

            // Strip any trailing slash so "tasks/" and "tasks" both match
            if (pathSuffix.endsWith('/')) {
                pathSuffix = pathSuffix.removeEnd('/');
            }

            if (RestContext.request.requestBody == null) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            if ('tasks'.equals(pathSuffix)) {
                handleCreateTask();
            } else if ('notes'.equals(pathSuffix)) {
                handleCreateNote();
            } else {
                sendErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    'Unsupported POST path: ' +
                        pathSuffix +
                        '. Valid paths: /api/v2/mcp/activities/tasks, /api/v2/mcp/activities/notes.'
                );
            }
        } catch (Exception ex) {
            Logger.error('RI_MCP_ActivityAPI.doPost error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET handlers
    // ─────────────────────────────────────────────────────────────────────────

    private static void handleGetTimeline(String recordId) {
        List<RI_ActivityWrapper> activities;
        try {
            activities = RI_ActivityTimelineController.getActivities((Id) recordId);
        } catch (RI_ServiceException ahEx) {
            Logger.warn('RI_MCP_ActivityAPI.handleGetTimeline RI_ServiceException: ' + ahEx.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ahEx.getMessage());
            return;
        } catch (Exception ex) {
            Logger.warn(
                'RI_MCP_ActivityAPI.handleGetTimeline lookup failed for ID: ' + recordId + ' - ' + ex.getMessage()
            );
            sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'No timeline found for record ID: ' + recordId);
            return;
        }

        RI_SuccessResponse resp;
        if (activities == null || activities.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No activities found for record ID: ' + recordId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Activity timeline retrieved for record ID: ' + recordId);
            resp.setData(activities);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetPriorActivities(String policyId) {
        List<RI_ActivityWrapper> activities;
        try {
            activities = RI_ActivityTimelineController.getPriorPolicyActivities((Id) policyId);
        } catch (RI_ServiceException ahEx) {
            Logger.warn('RI_MCP_ActivityAPI.handleGetPriorActivities RI_ServiceException: ' + ahEx.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ahEx.getMessage());
            return;
        } catch (Exception ex) {
            Logger.warn(
                'RI_MCP_ActivityAPI.handleGetPriorActivities lookup failed for policy ID: ' +
                    policyId +
                    ' - ' +
                    ex.getMessage()
            );
            sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'No prior activities found for policy ID: ' + policyId);
            return;
        }

        RI_SuccessResponse resp;
        if (activities == null || activities.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No prior policy activities found for policy ID: ' + policyId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Prior policy activities retrieved for policy ID: ' + policyId);
            resp.setData(activities);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetNotes(String recordId) {
        List<RI_Notes__c> notes;
        try {
            notes = RI_NotesController.getNotes((Id) recordId);
        } catch (Exception ex) {
            Logger.warn(
                'RI_MCP_ActivityAPI.handleGetNotes lookup failed for ID: ' + recordId + ' - ' + ex.getMessage()
            );
            sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'No notes found for record ID: ' + recordId);
            return;
        }

        RI_SuccessResponse resp;
        if (notes == null || notes.isEmpty()) {
            resp = new RI_SuccessResponse(RI_ResponseCode.NOT_FOUND);
            resp.setMessage('No notes found for record ID: ' + recordId);
        } else {
            resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Notes retrieved for record ID: ' + recordId);
            resp.setData(notes);
        }
        RI_ApiResponseHelper.setResponse(resp);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // POST handlers
    // ─────────────────────────────────────────────────────────────────────────

    private static void handleCreateTask() {
        RI_MCPTaskService.TaskRequest taskReq;
        try {
            taskReq = (RI_MCPTaskService.TaskRequest) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_MCPTaskService.TaskRequest.class
            );
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
            return;
        }

        Task createdTask;
        try {
            createdTask = RI_MCPTaskService.createTask(taskReq);
        } catch (IllegalArgumentException iaEx) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, iaEx.getMessage());
            return;
        }

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Task created successfully.');
        resp.setData(createdTask);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleCreateNote() {
        Map<String, Object> params;
        try {
            params = (Map<String, Object>) JSON.deserializeUntyped(RestContext.request.requestBody.toString());
        } catch (Exception ex) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
            return;
        }

        if (!params.containsKey('parentId') || String.isEmpty((String) params.get('parentId'))) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'parentId is required.');
            return;
        }
        if (!params.containsKey('title') || String.isEmpty((String) params.get('title'))) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'title is required.');
            return;
        }
        if (!params.containsKey('content') || String.isEmpty((String) params.get('content'))) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'content is required.');
            return;
        }

        // saveNoteRecord expects parentId as an Id type inside the map
        params.put('parentId', (Id) (String) params.get('parentId'));

        RI_Notes__c savedNote;
        try {
            // Call internal method directly to avoid AuraHandledException from @AuraEnabled wrapper
            savedNote = RI_NotesController.saveNoteRecordInternal(params);
        } catch (RI_ServiceException ahEx) {
            Logger.warn('RI_MCP_ActivityAPI.handleCreateNote RI_ServiceException: ' + ahEx.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ahEx.getMessage());
            return;
        }

        if (savedNote == null) {
            sendErrorResponse(
                RI_ResponseCode.BAD_REQUEST,
                'Note could not be saved. Check parentId and field permissions.'
            );
            return;
        }

        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('Note created successfully.');
        resp.setData(savedNote);
        RI_ApiResponseHelper.setResponse(resp);
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Shared error helper
    // ─────────────────────────────────────────────────────────────────────────

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('RI_MCP_ActivityAPI error: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
