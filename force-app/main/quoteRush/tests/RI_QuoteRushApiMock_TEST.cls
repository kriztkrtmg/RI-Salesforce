/**
 * @description Mock test class for QuoteRush API callouts
 *
 * This class provides mock HTTP responses for testing QuoteRush API integrations.
 * It contains various mock implementations to simulate different API response scenarios
 * including successful responses, invalid responses, and error conditions.
 */
@IsTest
public class RI_QuoteRushApiMock_TEST {
    // Mock response strings for different test scenarios

    /** @description Successful lead creation response from QuoteRush API */
    public static String createLeadResponseMock = 'Success - Lead #99999 for Test Account added to QuoteRUSH.';

    /** @description Invalid lead creation response from QuoteRush API */
    public static String createLeadResponseMockInvalid = 'Invalid - Lead abcde for Test Account.';

    /** @description Invalid status response for testing error handling */
    public static String responseMockInvalidStatus = 'Invalid response mock status';

    /**
     * @description Mock JSON response containing lead information details
     * Used for testing the retrieval of lead information from QuoteRush API
     */
    public static String leadInfoResponseMock =
        '{' +
        '"AutoPolicy": {' +
        '"AAAMember": "2",' +
        '"BodilyInjury": "10/20",' +
        '"CombatTheft": false,' +
        '"CurrentAnnualPremium": "1000",' +
        '"CurrentCarrier": "American Family",' +
        '"CurrentExpirationDate": "05/30/2025",' +
        '"CurrentPolicyID": null,' +
        '"CurrentPolicyTerm": "6 Month"},' +
        '"Client": {' +
        '"Address": "14174 Islamorada Drive",' +
        '"Gender": "Male",' +
        '"Industry": "Information Technology",' +
        '"DateOfBirth": "05/29/1995",' +
        '"PhoneNumber": "6115297866"},' +
        '"HO": {' +
        '"PolicyEffectiveDate": "10/26/2025",' +
        '"PurchaseDate": "12/10/2000",' +
        '"PurchasePrice": "243000",' +
        '"Stories": "2.5"}' +
        '}';

    /**
     * @description Mock HTTP response for successful lead creation in QuoteRush
     *
     * This mock simulates a successful API call to create a lead in QuoteRush,
     * returning HTTP 200 status with a success message containing the lead ID.
     */
    public class CreateLeadHttpMock implements HttpCalloutMock {
        /**
         * @description Responds with a successful lead creation mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with success message and 200 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(createLeadResponseMock);
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @description Mock HTTP response for invalid lead creation attempt in QuoteRush
     *
     * This mock simulates an API call that returns a successful HTTP status
     * but with an invalid/error message in the response body.
     */
    public class CreateLeadHttpMockInvalid implements HttpCalloutMock {
        /**
         * @description Responds with an invalid lead creation mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with invalid message and 200 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(createLeadResponseMockInvalid);
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @description Mock HTTP response for API error scenarios
     *
     * This mock simulates an API call that fails with an HTTP error status,
     * useful for testing error handling in the application.
     */
    public class CreateLeadHttpMockInvalidStatus implements HttpCalloutMock {
        /**
         * @description Responds with an error status mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with error message and 404 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(responseMockInvalidStatus);
            res.setStatusCode(404);
            return res;
        }
    }

    /**
     * @description Mock HTTP response for retrieving lead information from QuoteRush
     *
     * This mock simulates a successful API call to retrieve detailed lead information
     * including auto policy, client details, and home owner information.
     */
    public class GetLeadInfoHttpMock implements HttpCalloutMock {
        /**
         * @description Responds with lead information mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with JSON lead data and 200 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(leadInfoResponseMock);
            return res;
        }
    }
}
