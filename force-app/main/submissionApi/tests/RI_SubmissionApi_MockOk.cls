/**
 * @description Shared HttpCalloutMock returning 200/{} for webhook-callout tests
 *              across the Submission API test suite.
 */
@IsTest
public class RI_SubmissionApi_MockOk implements HttpCalloutMock {
    public HttpResponse respond(HttpRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(200);
        res.setHeader('Content-Type', 'application/json');
        res.setBody('{}');
        return res;
    }
}
