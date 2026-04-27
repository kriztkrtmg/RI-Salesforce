/**
 * @description PATCH /api/v1/accounts/{legacyAccountId} — partial Account update.
 */
@SuppressWarnings('PMD.AvoidGlobalModifier')
@RestResource(urlMapping='/api/v1/accounts/*')
global with sharing class RI_AccountRestApi {
    private static final String BASE_PATH = '/api/v1/accounts';

    @HttpPatch
    global static void handlePatch() {
        RestRequest req = RestContext.request;
        RestContext.response.addHeader('Content-Type', 'application/json');
        try {
            String legacyAccountId = extractPathId(req.requestURI);
            String rawBody = req.requestBody == null ? '' : req.requestBody.toString();
            RI_AccountPatchDTO dto = (RI_AccountPatchDTO) JSON.deserialize(rawBody, RI_AccountPatchDTO.class);
            Account result = RI_AccountPatchService.patch(legacyAccountId, dto);
            Map<String, Object> data = new Map<String, Object>();
            data.put('accountId', result.Id);
            data.put('legacyAccountId', legacyAccountId);
            sendSuccess(RI_ResponseCode.OK, 'Account updated', data);
        } catch (Exception e) {
            Logger.error('Account PATCH failure: ' + e.getMessage());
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
