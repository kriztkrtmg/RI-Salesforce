/**
 * Flexible HttpCalloutMock used by every ratingMaster test that needs HTTP.
 *
 * Routes responses by URL substring match — first match wins. Falls back to a
 * generic 200 OK with empty body if nothing matches. Supports multi-step flows
 * (Auth0 mint → service call → 401 retry → service call) by letting tests
 * register multiple routes and per-route status codes / bodies.
 *
 * Usage:
 *   RI_RMHttpMock mock = new RI_RMHttpMock()
 *       .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
 *       .route('/phoenix/api/v2/line-of-business/HOME/carriers', 200,
 *           RI_RMTestDataFactory.phoenixCarriersJson());
 *   Test.setMock(HttpCalloutMock.class, mock);
 */
@IsTest
public class RI_RMHttpMock implements HttpCalloutMock {
    public class Route {
        public String matcher;
        public Integer status;
        public String body;
        public Map<String, String> headers;
    }

    public List<Route> routes = new List<Route>();
    public List<HttpRequest> capturedRequests = new List<HttpRequest>();

    /** Default response when no route matches. */
    public Integer defaultStatus = 200;
    public String defaultBody = '{}';

    public RI_RMHttpMock route(String matcher, Integer status, String body) {
        Route r = new Route();
        r.matcher = matcher;
        r.status = status;
        r.body = body;
        r.headers = new Map<String, String>{ 'Content-Type' => 'application/json' };
        routes.add(r);
        return this;
    }

    public RI_RMHttpMock setDefault(Integer status, String body) {
        this.defaultStatus = status;
        this.defaultBody = body;
        return this;
    }

    public HttpResponse respond(HttpRequest req) {
        capturedRequests.add(req);
        String endpoint = req.getEndpoint() == null ? '' : req.getEndpoint();
        for (Route r : routes) {
            if (r.matcher != null && endpoint.contains(r.matcher)) {
                HttpResponse res = new HttpResponse();
                res.setStatusCode(r.status);
                res.setBody(r.body == null ? '' : r.body);
                if (r.headers != null) {
                    for (String k : r.headers.keySet()) {
                        res.setHeader(k, r.headers.get(k));
                    }
                }
                return res;
            }
        }
        HttpResponse fallback = new HttpResponse();
        fallback.setStatusCode(defaultStatus);
        fallback.setBody(defaultBody);
        fallback.setHeader('Content-Type', 'application/json');
        return fallback;
    }
}
