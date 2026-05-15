/**
 * Shared HttpCalloutMock for helix `POST /credentials/validate` integration tests.
 * Lets every test class register a canned response (success, auth-failed, 4xx, 5xx, bad-JSON)
 * or simulate a callout exception, without duplicating mock classes per surface.
 *
 * Usage:
 *   Test.setMock(HttpCalloutMock.class, RI_HelixCalloutMock.success());
 */
@IsTest
public class RI_HelixCalloutMock implements HttpCalloutMock {

    public Integer statusCode;
    public String body;
    public Boolean throwCalloutException = false;

    public static RI_HelixCalloutMock success() {
        return build(
            200,
            '{"authenticated": true, "carrier_code": "TEST", "method": "replay", "duration_ms": 250}'
        );
    }

    public static RI_HelixCalloutMock authFailed(String reason) {
        String safe = String.isBlank(reason) ? 'Invalid credentials' : reason;
        return build(
            200,
            '{"authenticated": false, "carrier_code": "TEST", "reason": "' + safe + '"}'
        );
    }

    public static RI_HelixCalloutMock badRequest(String detail) {
        String safe = String.isBlank(detail) ? 'Invalid password' : detail;
        return build(
            400,
            '{"title": "Invalid password", "status": 400, "detail": "' + safe + '", "code": "BAD_REQUEST"}'
        );
    }

    public static RI_HelixCalloutMock unknownCarrier() {
        return build(
            422,
            '{"title": "Unknown carrier", "status": 422, "detail": "carrier_code not configured", "code": "UNKNOWN_CARRIER"}'
        );
    }

    public static RI_HelixCalloutMock serverError() {
        return build(
            503,
            '{"title": "Carrier portal unreachable", "status": 503, "detail": "portal timeout", "code": "PORTAL_UNREACHABLE"}'
        );
    }

    public static RI_HelixCalloutMock badJson() {
        return build(200, 'not-json');
    }

    public static RI_HelixCalloutMock calloutException() {
        RI_HelixCalloutMock m = build(0, '');
        m.throwCalloutException = true;
        return m;
    }

    private static RI_HelixCalloutMock build(Integer code, String body) {
        RI_HelixCalloutMock m = new RI_HelixCalloutMock();
        m.statusCode = code;
        m.body = body;
        return m;
    }

    public HttpResponse respond(HttpRequest request) {
        if (this.throwCalloutException) {
            throw new CalloutException('simulated callout failure');
        }
        HttpResponse res = new HttpResponse();
        res.setStatusCode(this.statusCode);
        res.setHeader('Content-Type', 'application/json');
        res.setBody(this.body == null ? '' : this.body);
        return res;
    }
}
