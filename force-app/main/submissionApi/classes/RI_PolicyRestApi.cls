/**
 * @description PATCH /api/v1/policies/{legacyPolicyId}                     — partial Policy update
 *              PATCH /api/v1/policies/{legacyPolicyId}/coverages           — upsert coverage list
 *              PATCH /api/v1/policies/{legacyPolicyId}/drivers             — upsert driver list
 *              PATCH /api/v1/policies/{legacyPolicyId}/vehicles            — upsert vehicle list
 */
@SuppressWarnings('PMD.AvoidGlobalModifier, PMD.CognitiveComplexity')
@RestResource(urlMapping='/api/v1/policies/*')
global with sharing class RI_PolicyRestApi {
    private static final String BASE_PATH = '/api/v1/policies';

    @HttpPatch
    global static void handlePatch() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            Route route = parseRoute(req.requestURI);
            if (route == null || String.isBlank(route.legacyPolicyId)) {
                sendError(RI_ResponseCode.BAD_REQUEST, 'legacyPolicyId is required in path');
                return;
            }
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            String normalized = RI_SubmissionRestApi.normalizeReservedKeys(rawBody);
            Map<String, Object> data;
            String message;
            switch on route.subResource {
                when 'coverages' {
                    RI_PolicyPatchDTO.CoverageCollection dto = (RI_PolicyPatchDTO.CoverageCollection)
                        JSON.deserialize(normalized, RI_PolicyPatchDTO.CoverageCollection.class);
                    List<RI_Coverage__c> saved = RI_PolicyPatchService.patchCoverages(route.legacyPolicyId, dto);
                    data = new Map<String, Object>{ 'coverageCount' => saved.size() };
                    message = 'Coverages upserted';
                }
                when 'drivers' {
                    RI_PolicyPatchDTO.DriverCollection dto = (RI_PolicyPatchDTO.DriverCollection)
                        JSON.deserialize(normalized, RI_PolicyPatchDTO.DriverCollection.class);
                    List<Driver__c> saved = RI_PolicyPatchService.patchDrivers(route.legacyPolicyId, dto);
                    data = new Map<String, Object>{ 'driverCount' => saved.size() };
                    message = 'Drivers upserted';
                }
                when 'vehicles' {
                    RI_PolicyPatchDTO.VehicleCollection dto = (RI_PolicyPatchDTO.VehicleCollection)
                        JSON.deserialize(normalized, RI_PolicyPatchDTO.VehicleCollection.class);
                    List<Vehicle__c> saved = RI_PolicyPatchService.patchVehicles(route.legacyPolicyId, dto);
                    data = new Map<String, Object>{ 'vehicleCount' => saved.size() };
                    message = 'Vehicles upserted';
                }
                when else {
                    RI_PolicyPatchDTO dto = (RI_PolicyPatchDTO) JSON.deserialize(normalized, RI_PolicyPatchDTO.class);
                    VRNA__Policy__c saved = RI_PolicyPatchService.patch(route.legacyPolicyId, dto);
                    data = new Map<String, Object>{
                        'policyId' => saved.Id,
                        'legacyPolicyId' => route.legacyPolicyId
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

    @TestVisible
    private class Route {
        public String legacyPolicyId;
        public String subResource;
    }

    @TestVisible
    private static Route parseRoute(String uri) {
        if (String.isBlank(uri)) {
            return null;
        }
        String tail = uri.substringAfter(BASE_PATH);
        if (tail.startsWith('/')) {
            tail = tail.substring(1);
        }
        if (tail.endsWith('/')) {
            tail = tail.substring(0, tail.length() - 1);
        }
        if (String.isBlank(tail)) {
            return null;
        }
        Route r = new Route();
        Integer slash = tail.indexOf('/');
        if (slash < 0) {
            r.legacyPolicyId = tail;
            r.subResource = null;
        } else {
            r.legacyPolicyId = tail.substring(0, slash);
            r.subResource = tail.substring(slash + 1).toLowerCase();
        }
        return r;
    }

    private static void sendError(RI_ResponseCode code, String message) {
        CalloutException e = new CalloutException(message);
        RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(code, new List<RI_ApiError>{ new RI_ApiError(e) }));
    }
}
