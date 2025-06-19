/**
 * @description Mock class for testing RI_SynergyHttpService
 * @author Binod
 * @last modified on 03-19-2024
 */
@isTest
public class RI_SynergyHttpServiceMock_TEST implements HttpCalloutMock {
    private Integer statusCode;
    private String status;
    private String body;
    private Map<String, String> responseHeaders;
    private Map<String, String> urlResponses;

    /**
     * @description Constructor for RI_SynergyHttpServiceMock_TEST
     * @param statusCode The status code.
     * @param status The status.
     * @param body The body.
     * @param responseHeaders The response headers.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public RI_SynergyHttpServiceMock_TEST(
        Integer statusCode,
        String status,
        String body,
        Map<String, String> responseHeaders
    ) {
        this.statusCode = statusCode;
        this.status = status;
        this.body = body;
        this.responseHeaders = responseHeaders;
    }

    /**
     * @description Constructor for RI_SynergyHttpServiceMock_TEST
     * @param statusCode The status code.
     * @param status The status.
     * @param urlResponses The URL responses.
     */
    public RI_SynergyHttpServiceMock_TEST(Integer statusCode, String status, Map<String, String> urlResponses) {
        this.statusCode = statusCode;
        this.status = status;
        this.urlResponses = urlResponses;
    }

    /**
     * @description Responds to the HTTP request.
     * @param req The HTTP request.
     * @return The HTTP response.
     */
    public HTTPResponse respond(HTTPRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setStatus(status);

        // If we have URL-specific responses, use those
        if (urlResponses != null && urlResponses.containsKey(req.getEndpoint())) {
            res.setBody(urlResponses.get(req.getEndpoint()));
        } else {
            res.setBody(body);
        }

        if (responseHeaders != null) {
            for (String key : responseHeaders.keySet()) {
                res.setHeader(key, responseHeaders.get(key));
            }
        }

        return res;
    }
}
