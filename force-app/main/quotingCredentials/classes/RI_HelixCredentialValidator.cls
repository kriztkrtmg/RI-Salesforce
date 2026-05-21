/**
 * Shared pre-DML credential validator for helix `POST /credentials/validate`.
 *
 * Used by every SF credential-save surface (Rating Master modal, Carrier Login Management page,
 * future quoting flows) to gate persistence on a successful authentication against the carrier
 * portal. Takes primitives so it has no upstream payload-class coupling.
 */
public with sharing class RI_HelixCredentialValidator {

    @TestVisible
    private static final String NAMED_CRED = 'callout:Renegade_Helix';
    @TestVisible
    private static final String ENDPOINT_PATH = '/credentials/validate';
    @TestVisible
    private static final Integer TIMEOUT_MS = 60000;

    public class CredentialValidationException extends Exception {}

    public static void validate(String carrierCode, String carrierUrl, String username, String encryptedPassword) {
        Request body = new Request();
        body.carrier_code = carrierCode;
        body.carrier_url = carrierUrl;
        body.username = username;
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
            throw new CredentialValidationException(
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
            throw new CredentialValidationException(
                String.isNotBlank(detail) ? detail : 'Carrier portal unreachable. Please retry.'
            );
        }
        throw new CredentialValidationException(
            String.isNotBlank(detail) ? detail : ('Credential validation failed (HTTP ' + code + ').')
        );
    }

    private static void handleSuccessBody(String responseBody) {
        Response success;
        try {
            success = (Response) JSON.deserialize(responseBody, Response.class);
        } catch (Exception je) {
            throw new CredentialValidationException(
                'Validator returned an unrecognized response. Please retry.'
            );
        }
        if (success != null && success.authenticated == true) {
            return;
        }
        String reason = (success != null && String.isNotBlank(success.reason))
            ? success.reason
            : 'Invalid credentials.';
        throw new CredentialValidationException(reason);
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

    @SuppressWarnings('PMD.VariableNamingConventions')
    public class Request {
        public String carrier_code;
        public String carrier_url;
        public String username;
        public String password;
    }

    @SuppressWarnings('PMD.VariableNamingConventions')
    public class Response {
        public Boolean authenticated;
        public String carrier_code;
        public String method;
        public Integer duration_ms;
        public String reason;
    }

    public class ErrorResponse {
        public String title;
        public Integer status;
        public String detail;
        public String code;
    }
}
