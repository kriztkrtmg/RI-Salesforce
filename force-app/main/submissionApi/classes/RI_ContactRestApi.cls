/**
 * @description PATCH /api/v1/contacts/{legacyContactId} — partial Contact update.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
@RestResource(urlMapping='/api/v1/contacts/*')
global with sharing class RI_ContactRestApi {
    private static final String BASE_PATH = '/api/v1/contacts';

    @HttpPatch
    global static void handlePatch() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String legacyContactId = extractPathId(req.requestURI);
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            RI_ContactPatchDTO dto = (RI_ContactPatchDTO) JSON.deserialize(rawBody, RI_ContactPatchDTO.class);
            Contact result = RI_ContactPatchService.patch(legacyContactId, dto);
            Map<String, Object> data = new Map<String, Object>();
            data.put('contactId', result.Id);
            data.put('legacyContactId', legacyContactId);
            sendSuccess(RI_ResponseCode.OK, 'Contact updated', data);
        } catch (Exception e) {
            Logger.error('Contact PATCH failure: ' + e.getMessage());
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(e));
        } finally {
            Logger.saveLog();
        }
    }

    @TestVisible
    private static String extractPathId(String uri) {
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
        return String.isBlank(tail) ? null : tail;
    }

    private static void sendSuccess(RI_ResponseCode code, String message, Map<String, Object> data) {
        RI_SuccessResponse resp = new RI_SuccessResponse(code);
        resp.setMessage(message);
        resp.setData(data);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
