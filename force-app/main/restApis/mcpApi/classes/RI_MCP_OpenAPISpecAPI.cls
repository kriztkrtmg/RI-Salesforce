/**
 * @description REST endpoint that serves the MCP OpenAPI specification from a static resource.
 */
@RESTResource(urlMapping='/api/v2/mcp/openapi')
global with sharing class RI_MCP_OpenAPISpecAPI {
    private static final String STATIC_RESOURCE_NAME = 'MCP_OpenAPI_Spec';

    /** @description Returns the OpenAPI spec JSON from the MCP_OpenAPI_Spec static resource. */
    @HttpGet
    global static void doGet() {
        try {
            List<StaticResource> resources = [
                SELECT Body
                FROM StaticResource
                WHERE Name = :STATIC_RESOURCE_NAME
                LIMIT 1
            ];

            if (resources.isEmpty()) {
                RestContext.response.statusCode = 404;
                RestContext.response.responseBody = Blob.valueOf(
                    '{"message":"OpenAPI spec not found","statusCode":404}'
                );
                return;
            }

            RestContext.response.statusCode = 200;
            RestContext.response.addHeader('Content-Type', 'text/yaml; charset=utf-8');
            RestContext.response.addHeader('Access-Control-Allow-Origin', '*');
            RestContext.response.responseBody = resources[0].Body;
        } catch (Exception ex) {
            RestContext.response.statusCode = 500;
            RestContext.response.responseBody = Blob.valueOf(
                '{"message":"' + ex.getMessage().escapeJava() + '","statusCode":500}'
            );
        }
    }
}
