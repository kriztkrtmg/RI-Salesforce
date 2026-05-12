/**
 * @description REST endpoint exposing a User's effective roles/permissions.
 *
 *              GET /api/v2/users/{username}/permissions
 *                  ?objects=Account,Contact,...   (optional override of curated default set)
 *                  ?includeFls=true               (optional, default false)
 *
 *              GET /api/v2/users/{username}/permissions/check
 *                  ?object=Account
 *                  &action=read|create|edit|delete|viewAll|modifyAll
 *
 *              The CALLER (the Apex running user processing the REST request)
 *              must hold the RNG_Read_User_Permissions custom permission;
 *              otherwise the response is 403 Forbidden. {username} is the
 *              SUBJECT of the query, not the caller.
 *
 *              Salesforce Ids (User, Profile, PermissionSet, Role) are never
 *              exposed in responses — only DeveloperNames/Names round-trip.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
@RestResource(urlMapping='/api/v2/cap/users/*')
global with sharing class RI_UserPermissionsRestApi {
    private static final String BASE_PATH = '/api/v2/cap/users';
    private static final String SEGMENT_PERMISSIONS = 'permissions';
    private static final String SEGMENT_CHECK = 'check';

    @HttpGet
    global static void handleGet() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            Route route = parseRoute(req.requestURI);
            if (route == null || String.isBlank(route.username) || !SEGMENT_PERMISSIONS.equals(route.resource)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Path must match /api/v2/users/{username}/permissions[/check]');
                return;
            }
            Map<String, String> params = req.params == null ? new Map<String, String>() : req.params;
            if (SEGMENT_CHECK.equals(route.subResource)) {
                handleCheck(route.username, params);
                return;
            }
            if (String.isNotBlank(route.subResource)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'Unknown sub-resource: ' + route.subResource);
                return;
            }
            handleSnapshot(route.username, params);
        } catch (RI_ForbiddenException e) {
            sendError(RI_ResponseCode.FORBIDDEN, e.getMessage());
        } catch (RI_ConflictException e) {
            sendError(RI_ResponseCode.NOT_FOUND, e.getMessage());
        } catch (Exception e) {
            Logger.error('User permissions GET failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleSnapshot(String username, Map<String, String> params) {
        Set<String> objectFilter = parseObjectsParam(params.get('objects'));
        Boolean includeFls = 'true'.equalsIgnoreCase(params.get('includeFls'));
        RI_UserPermissionsDTO dto = RI_UserPermissionsService.snapshot(username, objectFilter, includeFls);
        sendSuccess(RI_ResponseCode.OK, 'ok', toApiMap(dto));
    }

    private static void handleCheck(String username, Map<String, String> params) {
        String objectName = params.get('object');
        String action = params.get('action');
        Boolean allowed = RI_UserPermissionsService.check(username, objectName, action);
        Map<String, Object> data = new Map<String, Object>{
            'username' => username,
            'object' => objectName,
            'action' => action,
            'allowed' => allowed
        };
        sendSuccess(RI_ResponseCode.OK, 'ok', data);
    }

    private static Set<String> parseObjectsParam(String csv) {
        if (String.isBlank(csv)) {
            return null;
        }
        Set<String> out = new Set<String>();
        for (String s : csv.split(',')) {
            String trimmed = s.trim();
            if (String.isNotBlank(trimmed)) {
                out.add(trimmed);
            }
        }
        return out;
    }

    /**
     * @description Serializes the DTO and rewrites Apex-reserved field
     *              suffixes so consumers receive the JSON keys they expect:
     *              `create_x` → `create`, `delete_x` → `delete`.
     */
    @TestVisible
    private static Map<String, Object> toApiMap(RI_UserPermissionsDTO dto) {
        // Apex identifiers are case-insensitive: a local named `json` would shadow
        // System.JSON, so we use `payload` here. The 2-arg form suppresses null
        // fields so optional sections (e.g. fieldPermissions) are omitted from the
        // response unless the caller explicitly opts in.
        String payload = JSON.serialize(dto, true);
        // Suffixes only appear inside ObjectPerm objects; safe to globally rewrite the JSON
        // because no real field name in this DTO ends in `_x`.
        payload = payload.replace('"create_x"', '"create"').replace('"delete_x"', '"delete"');
        Object parsed = JSON.deserializeUntyped(payload);
        return (Map<String, Object>) parsed;
    }

    @TestVisible
    private class Route {
        public String username;
        public String resource;
        public String subResource;
    }

    /**
     * @description Parses /api/v2/users/{username}/permissions[/check].
     *              {username} is URL-decoded; trailing slashes are tolerated.
     */
    @TestVisible
    private static Route parseRoute(String uri) {
        String tail = RI_RestPathUtil.tailAfter(uri, BASE_PATH);
        if (String.isBlank(tail)) {
            return null;
        }
        List<String> segments = tail.split('/');
        Route r = new Route();
        // Username is the only segment that can contain user-supplied special
        // characters (e.g. "+" or "%40"). Decode it; the resource/sub-resource
        // segments are fixed keywords and don't need decoding.
        r.username = RI_RestPathUtil.decodePathSegment(segments[0]);
        r.resource = segments.size() > 1 ? segments[1].toLowerCase() : null;
        r.subResource = segments.size() > 2 ? segments[2].toLowerCase() : null;
        return r;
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
