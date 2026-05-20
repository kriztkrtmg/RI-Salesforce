/**
 * @description Catch-all REST resource at `/api/*` whose only purpose is to return
 *              a normalized 403 JSON envelope for any path that does not resolve
 *              to a more-specific `@RestResource` class. Salesforce routes
 *              most-specific URL pattern first, so legitimate CAP / MCP / Wholesale
 *              routes still hit their real classes. Unmapped paths fall through to
 *              this class and return a clean RI_ApiResponse-shaped 403 instead of
 *              the platform-default `[{errorCode, message}]` shape.
 *
 *              The integration user must have access to this class via the
 *              CAP permset; without it, Salesforce returns the platform-default
 *              "no class access" message and the normalization is lost.
 */
@RestResource(urlMapping='/api/*')
global with sharing class RI_BlockedRestApi {
    @HttpGet
    global static void doGet() {
        reject();
    }

    @HttpPost
    global static void doPost() {
        reject();
    }

    @HttpPut
    global static void doPut() {
        reject();
    }

    @HttpPatch
    global static void doPatch() {
        reject();
    }

    @HttpDelete
    global static void doDelete() {
        reject();
    }

    private static void reject() {
        RestContext.response.statusCode = 403;
        RestContext.response.addHeader('Content-Type', 'application/json');
        RestContext.response.responseBody = Blob.valueOf(
            JSON.serialize(
                new Map<String, Object>{
                    'statusCode' => 403,
                    'message' => 'FORBIDDEN',
                    'errors' => new List<Object>{
                        new Map<String, Object>{
                            'code' => 'FORBIDDEN',
                            'message' => 'You do not have permission to access this resource.'
                        }
                    }
                }
            )
        );
    }
}
