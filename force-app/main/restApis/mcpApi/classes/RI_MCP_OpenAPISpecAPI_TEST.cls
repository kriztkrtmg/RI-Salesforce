@isTest
@SuppressWarnings('PMD.MethodNamingConventions')
private class RI_MCP_OpenAPISpecAPI_TEST {
    @isTest
    static void testGetOpenAPISpec_returnsYaml() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/api/v2/mcp/openapi';
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        RI_MCP_OpenAPISpecAPI.doGet();
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode, 'Should return 200 for valid spec');
        System.assertNotEquals(null, RestContext.response.responseBody, 'Response body should not be null');
        String body = RestContext.response.responseBody.toString();
        System.assertEquals(true, body.contains('openapi'), 'Response should contain OpenAPI spec content');
    }
}
