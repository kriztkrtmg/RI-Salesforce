/**
 * @description Smoke tests for RI_BlockedRestApi. Each HTTP verb returns 403
 *              with the normalized JSON envelope.
 */
@IsTest
private class RI_BlockedRestApi_TEST {
    @IsTest
    static void allVerbsReturnNormalizedForbidden() {
        // Test.startTest()/Test.stopTest() must be called exactly once per test
        // method, so hoist them outside the loop. Calling them inside threw
        // System.FinalException: "Testing already started" on the second
        // iteration (POST), failing the test.
        Test.startTest();
        for (String verb : new List<String>{ 'GET', 'POST', 'PUT', 'PATCH', 'DELETE' }) {
            RestRequest req = new RestRequest();
            req.requestUri = '/services/apexrest/api/v2/unmapped/path';
            req.httpMethod = verb;
            RestResponse res = new RestResponse();
            RestContext.request = req;
            RestContext.response = res;

            switch on verb {
                when 'GET' {
                    RI_BlockedRestApi.doGet();
                }
                when 'POST' {
                    RI_BlockedRestApi.doPost();
                }
                when 'PUT' {
                    RI_BlockedRestApi.doPut();
                }
                when 'PATCH' {
                    RI_BlockedRestApi.doPatch();
                }
                when 'DELETE' {
                    RI_BlockedRestApi.doDelete();
                }
            }

            System.assertEquals(403, res.statusCode, verb + ' should return 403');
            String body = res.responseBody.toString();
            System.assert(body.contains('FORBIDDEN'), verb + ' body should contain FORBIDDEN');
            System.assert(body.contains('"statusCode":403'), verb + ' body should carry envelope statusCode');
        }
        Test.stopTest();
    }
}
