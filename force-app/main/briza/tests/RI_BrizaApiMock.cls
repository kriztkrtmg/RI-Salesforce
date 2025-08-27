/**
 * @description Mock class for Briza API responses used in unit testing
 * @author Christopher Thokar
 *
 * This class provides mock HTTP responses for various Briza API endpoints to enable
 * comprehensive unit testing without making actual HTTP callouts. It includes mock
 * responses for business class codes, underwriters, products, credentials, quotes,
 * applications, and more.
 *
 * Usage:
 * Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
 */
@isTest
public class RI_BrizaApiMock {
    /** @description Mock response for business class codes endpoint - returns minimal data structure */
    public static String businessClassCodes = '{"data": [{},{}]}';

    /** @description Mock response for list underwriters endpoint - returns sample Employers, Markel and Travelers data */
    public static String listUnderwriters =
        '{' +
        '"data": [' +
        '{' +
        '"logoUrl": "https://logo/employers.png",' +
        '"id": "employers-id-001",' +
        '"name": "Employers",' +
        '"slug": "employers"' +
        '},' +
        '{' +
        '"logoUrl": "https://logo/markel.png",' +
        '"id": "markel-id-001",' +
        '"name": "Markel",' +
        '"slug": "markel"' +
        '},' +
        '{' +
        '"logoUrl": "https://logo/travelers.png",' +
        '"id": "travelers-id-001",' +
        '"name": "Travelers",' +
        '"slug": "travelers"' +
        '}' +
        ']' +
        '}';

    /** @description Mock response for list products endpoint - returns General Liability products for Employers, Markel and Travelers */
    public static String listProducts =
        '{' +
        '"data": [' +
        '{' +
        '"productTypeSlug": "gl",' +
        '"productTypeName": "General Liability",' +
        '"underwriterSlug": "employers",' +
        '"underwriterName": "Employers",' +
        '"id": "gl-employers-id-001",' +
        '"productTypeId": "gl-product-001",' +
        '"underwriterId": "employers-id-001",' +
        '"learnMoreUrl": "https://test.employers.com/gl"' +
        '},' +
        '{' +
        '"productTypeSlug": "gl",' +
        '"productTypeName": "General Liability",' +
        '"underwriterSlug": "markel",' +
        '"underwriterName": "Markel",' +
        '"id": "gl-markel-id-001",' +
        '"productTypeId": "gl-product-001",' +
        '"underwriterId": "markel-id-001",' +
        '"learnMoreUrl": "https://test.markel.com/gl"' +
        '},' +
        '{' +
        '"productTypeSlug": "gl",' +
        '"productTypeName": "General Liability",' +
        '"underwriterSlug": "travelers",' +
        '"underwriterName": "Travelers",' +
        '"id": "gl-travelers-id-001",' +
        '"productTypeId": "gl-product-001",' +
        '"underwriterId": "travelers-id-001",' +
        '"learnMoreUrl": "https://test.travelers.com/gl"' +
        '}' +
        ']' +
        '}';

    /** @description Mock response for list credentials endpoint - returns sample credentials for Employers, Markel and Travelers */
    public static String listCredentials =
        '{' +
        '"data": [' +
        '{' +
        '"id": "credential-id-001",' +
        '"brokerageId": "brokerage-id-001",' +
        '"underwriterId": "employers-id-001",' +
        '"credentials": {' +
        '"agencyCode": "test",' +
        '"customerNumber": "test"' +
        '}' +
        '},' +
        '{' +
        '"id": "credential-id-002",' +
        '"brokerageId": "brokerage-id-001",' +
        '"underwriterId": "markel-id-001",' +
        '"credentials": {' +
        '"portalUsername": "test",' +
        '"agencyId": "test",' +
        '"apiKey": "test"' +
        '}' +
        '},' +
        '{' +
        '"id": "credential-id-003",' +
        '"brokerageId": "brokerage-id-001",' +
        '"underwriterId": "travelers-id-001",' +
        '"credentials": {' +
        '"producerCode": "test"' +
        '}' +
        '}' +
        ']' +
        '}';

    /** @description Mock response for coverage and acknowledgement endpoints - returns minimal layout and questions structure */
    public static String coverageAndAcknowledgement = '{"layout":[{}],"questions":[{},{}]}';

    /** @description Mock response for list quotes endpoint - returns sample quotes from Employers, Markel and Travelers with pricing */
    public static String listQuotes =
        '{' +
        '"data": [' +
        '{' +
        '"id": "quote-id-001",' +
        '"productId": "gl-employers-id-001",' +
        '"policyPremium": null,' +
        '"monthsOfCoverage": null,' +
        '"status": "failed",' +
        '"externalQuoteUrl": "https://employers.com/application/quote-id-001",' +
        '"failures": [' +
        '{' +
        '"reason": "Test error reason",' +
        '"responsible": "brokerage"' +
        '}' +
        ']' +
        '},' +
        '{' +
        '"id": "quote-id-002",' +
        '"productId": "gl-markel-id-001",' +
        '"policyPremium": "1500",' +
        '"monthsOfCoverage": 12,' +
        '"status": "quoted",' +
        '"externalQuoteUrl": "https://markel.com/application/quote-id-001",' +
        '"failures": []' +
        '},' +
        '{' +
        '"id": "quote-id-003",' +
        '"productId": "gl-travelers-id-001",' +
        '"policyPremium": "2000",' +
        '"monthsOfCoverage": 12,' +
        '"status": "quoted",' +
        '"externalQuoteUrl": "https://travelers.com/application/quote-id-002",' +
        '"failures": []' +
        '}' +
        ']' +
        '}';

    /** @description Mock response for application endpoints - returns completed application with sample business name */
    public static String applicationResponse =
        '{' +
        '"id": "application-id-001",' +
        '"questionnaire": {' +
        '"layout": [],' +
        '"questions": []' +
        '},' +
        '"answers": {' +
        '"BusinessName": "Application Test"' +
        '},' +
        '"status": "completed"' +
        '}';

    /** @description Mock response for create quote endpoint - returns array of created quotes */
    public static String createQuote =
        '[' +
        '{' +
        '"id": "quote-id-001",' +
        '"productId": "gl-employers-id-001",' +
        '"policyPremium": null,' +
        '"monthsOfCoverage": null,' +
        '"status": "failed",' +
        '"carrierName": "employers",' +
        '"externalQuoteUrl": "https://employers.com/application/quote-id-001",' +
        '"failures": [{' +
        '"reason": "Test error reason",' +
        '"responsible": "brokerage"' +
        '}]' +
        '},' +
        '{' +
        '"id": "quote-id-002",' +
        '"productId": "gl-markel-id-001",' +
        '"policyPremium": "1500",' +
        '"monthsOfCoverage": 12,' +
        '"status": "quoted",' +
        '"carrierName": "markel",' +
        '"externalQuoteUrl": "https://markel.com/application/quote-id-001",' +
        '"failures": []' +
        '},' +
        '{' +
        '"id": "quote-id-003",' +
        '"productId": "gl-travelers-id-001",' +
        '"policyPremium": "2000",' +
        '"monthsOfCoverage": 12,' +
        '"status": "quoted",' +
        '"carrierName": "travelers",' +
        '"externalQuoteUrl": "https://travelers.com/application/quote-id-002",' +
        '"failures": []' +
        '}' +
        ']';

    /** @description Mock response for create credential endpoint - returns created credential with ID and brokerage ID */
    public static String createCredential =
        '{' +
        '"id": "credential-id-001",' +
        '"brokerageId": "brokerage-id-001"' +
        '}';

    /** @description Mock response for create brokerage endpoint - returns created brokerage ID */
    public static String createBrokerage = '{"id": "brokerage-id-001"}';

    /** @description Mock response for patch credential endpoint - returns empty credentials object */
    public static String patchCredential = '"credentials": {}';

    /** @description Mock response for patch quote endpoint - returns empty object */
    public static String patchQuote = '{}';

    /**
     * @description Unified HTTP mock implementation that handles all Briza API endpoints
     *
     * This mock class routes different HTTP methods and endpoints to appropriate mock responses.
     * It supports GET, POST, PATCH, and DELETE operations for various Briza API endpoints
     * including underwriters, products, credentials, quotes, applications, and more.
     *
     * Usage in test methods:
     * Test.setMock(HttpCalloutMock.class, new RI_BrizaApiMock.UnifiedHttpMock());
     */
    public class UnifiedHttpMock implements HttpCalloutMock {
        /**
         * @description Main entry point for HTTP mock responses
         * @param req The HttpRequest being mocked
         * @return HttpResponse The appropriate mock response based on request method
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json; charset=utf-8');

            if (req.getMethod() == 'DELETE') {
                return res;
            } else if (req.getMethod() == 'PATCH') {
                return patchMethod(req, res);
            } else if (req.getMethod() == 'POST') {
                return postMethod(req, res);
            } else {
                return getMethod(req, res);
            }
        }

        /**
         * @description Handles GET method requests and routes to appropriate mock responses
         * @param req The HttpRequest being processed
         * @param res The HttpResponse to populate with mock data
         * @return HttpResponse The populated response with appropriate mock data
         */
        private HttpResponse getMethod(HttpRequest req, HttpResponse res) {
            if (req.getEndpoint().contains('business-classes')) {
                res.setBody(businessClassCodes);
            } else if (req.getEndpoint().contains('underwriters')) {
                res.setBody(listUnderwriters);
            } else if (req.getEndpoint().contains('products')) {
                res.setBody(listProducts);
            } else if (req.getEndpoint().contains('brokerages') && req.getEndpoint().contains('credentials')) {
                res.setBody(listCredentials);
            } else if (req.getEndpoint().contains('coverages') || req.getEndpoint().contains('acknowledgements')) {
                res.setBody(coverageAndAcknowledgement);
            } else if (req.getEndpoint().contains('quotes/?applicationId=')) {
                res.setBody(listQuotes);
            } else {
                res.setBody(applicationResponse);
            }
            return res;
        }

        /**
         * @description Handles POST method requests and routes to appropriate mock responses
         * @param req The HttpRequest being processed
         * @param res The HttpResponse to populate with mock data
         * @return HttpResponse The populated response with appropriate mock data
         */
        private HttpResponse postMethod(HttpRequest req, HttpResponse res) {
            if (req.getEndpoint().contains('quotes')) {
                res.setBody(createQuote);
            } else if (req.getEndpoint().contains('pre-applications')) {
                res.setBody(applicationResponse);
            } else if (req.getEndpoint().contains('brokerages') && req.getEndpoint().contains('credentials')) {
                res.setBody(createCredential);
            } else if (req.getEndpoint().contains('brokerages') && !req.getEndpoint().contains('credentials')) {
                res.setBody(createBrokerage);
            } else {
                res.setBody(applicationResponse);
            }
            return res;
        }

        /**
         * @description Handles PATCH method requests and routes to appropriate mock responses
         * @param req The HttpRequest being processed
         * @param res The HttpResponse to populate with mock data
         * @return HttpResponse The populated response with appropriate mock data
         */
        private HttpResponse patchMethod(HttpRequest req, HttpResponse res) {
            if (req.getEndpoint().contains('brokerages') && req.getEndpoint().contains('credentials')) {
                res.setBody(patchCredential);
            } else if (req.getEndpoint().contains('pre-applications')) {
                res.setBody(applicationResponse);
            } else if (req.getEndpoint().contains('quotes')) {
                res.setBody(patchQuote);
            } else {
                res.setBody(applicationResponse);
            }
            return res;
        }
    }
}
