/**
 * Remote credential validator for Rating Master.
 *
 * Sits between RI_RMCredentialHelper.validatePayload (local field checks) and the DML in
 * RI_RMCredentialService. POSTs the encrypted credential to helix `POST /credentials/validate`
 * via the `Renegade_Helix` Named Credential. Throws
 * RI_RMCredentialHelper.CredentialValidationException on any non-authenticated outcome so the
 * caller can stop before persisting.
 */
public with sharing class RI_RMCredentialValidator {

    @TestVisible
    private static final String NAMED_CRED = 'callout:Renegade_Helix';
    @TestVisible
    private static final String ENDPOINT_PATH = '/credentials/validate';
    @TestVisible
    private static final Integer TIMEOUT_MS = 60000;

    public static void validate(RI_RMCredentialPayload payload, String encryptedPassword) {
        Request body = new Request();
        body.carrier_code = payload.carrierCode;
        body.username = payload.username;
        body.password = encryptedPassword;

        HttpRequest req = new HttpRequest();
        req.setEndpoint(NAMED_CRED + ENDPOINT_PATH);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Accept', 'application/json');
        req.setBody(JSON.serialize(body, true));
        req.setTimeout(TIMEOUT_MS);

        HttpResponse res;
        try {
            res = new Http().send(req);
        } catch (System.CalloutException ce) {
            throw new RI_RMCredentialHelper.CredentialValidationException(
                'Could not reach the credential validator. Please try again.'
            );
        }

        Integer code = res.getStatusCode();
        String responseBody = res.getBody();

        if (code == 200) {
            handleSuccessBody(responseBody);
            return;
        }

        String detail = parseProblemDetail(responseBody);
        if (code >= 500) {
            throw new RI_RMCredentialHelper.CredentialValidationException(
                String.isNotBlank(detail) ? detail : 'Carrier portal unreachable. Please retry.'
            );
        }
        throw new RI_RMCredentialHelper.CredentialValidationException(
            String.isNotBlank(detail) ? detail : ('Credential validation failed (HTTP ' + code + ').')
        );
    }

    private static void handleSuccessBody(String responseBody) {
        Response success;
        try {
            success = (Response) JSON.deserialize(responseBody, Response.class);
        } catch (Exception je) {
            throw new RI_RMCredentialHelper.CredentialValidationException(
                'Validator returned an unrecognized response. Please retry.'
            );
        }
        if (success != null && success.authenticated == true) {
            return;
        }
        String reason = (success != null && String.isNotBlank(success.reason))
            ? success.reason
            : 'Invalid credentials.';
        throw new RI_RMCredentialHelper.CredentialValidationException(reason);
    }

    private static String parseProblemDetail(String responseBody) {
        if (String.isBlank(responseBody)) {
            return null;
        }
        try {
            ErrorResponse err = (ErrorResponse) JSON.deserialize(responseBody, ErrorResponse.class);
            if (err != null && String.isNotBlank(err.detail)) {
                return err.detail;
            }
            if (err != null && String.isNotBlank(err.title)) {
                return err.title;
            }
        } catch (Exception ignored) {
            // Body wasn't the expected envelope; fall through to caller default.
        }
        return null;
    }

    // Helix CredentialValidationRequest body. Field names mirror the Pydantic model.
    @SuppressWarnings('PMD.VariableNamingConventions')
    public class Request {
        public String carrier_code;
        public String username;
        public String password;
    }

    // Helix CredentialValidationResponse — unknown fields tolerated by JSON.deserialize.
    @SuppressWarnings('PMD.VariableNamingConventions')
    public class Response {
        public Boolean authenticated;
        public String carrier_code;
        public String method;
        public Integer duration_ms;
        public String reason;
    }

    // RFC 7807 problem+json envelope — only the fields we surface.
    public class ErrorResponse {
        public String title;
        public Integer status;
        public String detail;
        public String code;
    }
}
