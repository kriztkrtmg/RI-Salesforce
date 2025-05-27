@IsTest
public class RI_QuoteRush_ApiMock {
    
    public static String createLeadResponseMock = 'Success - Lead #99999 for Test Account added to QuoteRUSH.';
    public static String createLeadResponseMockInvalid = 'Invalid - Lead abcde for Test Account.';
    public static String responseMockInvalidStatus = 'Invalid response mock status';
    
    public class CreateLeadHttpMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(createLeadResponseMock);
            res.setStatusCode(200);
            return res;
        }
    }
    
    public class CreateLeadHttpMockInvalid implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(createLeadResponseMockInvalid);
            res.setStatusCode(200);
            return res;
        }
    }
    
    public class CreateLeadHttpMockInvalidStatus implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(responseMockInvalidStatus);
            res.setStatusCode(404);
            return res;
        }
    }

}