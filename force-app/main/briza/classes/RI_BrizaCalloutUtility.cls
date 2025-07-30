/**
 * @description Utility class for making HTTP callouts to the Briza API
 * @author Christopher Thokar
 *
 * This class provides a centralized way to make HTTP requests to Briza endpoints
 * with proper error handling and request formatting. It supports GET, POST, and PATCH
 * HTTP methods and automatically handles common request setup tasks.
 */
public class RI_BrizaCalloutUtility {
    /**
     * @description Makes a GET request to the specified Briza endpoint
     * @param endpoint The full URL endpoint to call
     * @param headers Map of HTTP headers to include in the request
     * @return HttpResponse The response from the API call
     * @throws AuraHandledException When the API returns a non-200 status code
     */
    public static HttpResponse doGet(String endpoint, Map<String, String> headers) {
        RI_BrizaDTO.ApiRequest apiRequest = new RI_BrizaDTO.ApiRequest()
            .setEndpoint(endpoint)
            .setMethod('GET')
            .setHeaders(headers);
        return makeRequest(apiRequest);
    }

    /**
     * @description Makes a POST request to the specified Briza endpoint with a request body
     * @param endpoint The full URL endpoint to call
     * @param headers Map of HTTP headers to include in the request
     * @param requestBody The JSON or string body to send with the POST request
     * @return HttpResponse The response from the API call
     * @throws AuraHandledException When the API returns a non-200 status code
     */
    public static HttpResponse doPost(String endpoint, Map<String, String> headers, String requestBody) {
        RI_BrizaDTO.ApiRequest apiRequest = new RI_BrizaDTO.ApiRequest()
            .setEndpoint(endpoint)
            .setMethod('POST')
            .setHeaders(headers)
            .setBody(requestBody);
        return makeRequest(apiRequest);
    }

    /**
     * @description Makes a PATCH request to the specified Briza endpoint with a request body
     * @param endpoint The full URL endpoint to call
     * @param headers Map of HTTP headers to include in the request
     * @param requestBody The JSON or string body to send with the PATCH request
     * @return HttpResponse The response from the API call
     * @throws AuraHandledException When the API returns a non-200 status code
     */
    public static HttpResponse doPatch(String endpoint, Map<String, String> headers, String requestBody) {
        RI_BrizaDTO.ApiRequest apiRequest = new RI_BrizaDTO.ApiRequest()
            .setEndpoint(endpoint)
            .setMethod('PATCH')
            .setHeaders(headers)
            .setBody(requestBody);
        return makeRequest(apiRequest);
    }

    /**
     * @description Makes a DELETE request to the specified Briza endpoint
     * @param endpoint The full URL endpoint to call
     * @param headers Map of HTTP headers to include in the request
     * @return HttpResponse The response from the API call
     * @throws AuraHandledException When the API returns a non-200 status code
     */
    public static HttpResponse doDelete(String endpoint, Map<String, String> headers) {
        RI_BrizaDTO.ApiRequest apiRequest = new RI_BrizaDTO.ApiRequest()
            .setEndpoint(endpoint)
            .setMethod('DELETE')
            .setHeaders(headers);
        return makeRequest(apiRequest);
    }

    /**
     * @description Core method that executes the HTTP request based on the ApiRequest configuration
     * @param apiRequest RI_BrizaDTO.ApiRequest object containing endpoint, method, headers, and body
     * @return HttpResponse The response from the API call
     * @throws AuraHandledException When the API returns a non-200 status code
     *
     * This method handles the common HTTP request setup including:
     * - Setting the endpoint URL
     * - Configuring the HTTP method
     * - Adding request headers
     * - Setting request body for POST/PATCH requests
     * - Executing the request and handling errors
     */
    public static HttpResponse makeRequest(RI_BrizaDTO.ApiRequest apiRequest) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(apiRequest.endpoint);
        req.setMethod(apiRequest.method);

        // Add headers if provided
        if (apiRequest.headers != null) {
            for (String key : apiRequest.headers.keySet()) {
                req.setHeader(key, apiRequest.headers.get(key));
            }
        }

        // Set body for POST and PATCH requests
        if (apiRequest.body != null && (apiRequest.method == 'POST' || apiRequest.method == 'PATCH')) {
            req.setBody(apiRequest.body);
        }

        // Execute the HTTP request
        Http http = new Http();
        HttpResponse response = http.send(req);

        // Check for successful response (200 status code)
        if (response.getStatusCode() != 200 && response.getStatusCode() != 201 && response.getStatusCode() != 204) {
            throw throwException(response.getBody());
        }

        return response;
    }

    /**
     * @description Creates and throws a formatted AuraHandledException with the provided message
     * @param message The error message or object to include in the exception
     * @return AuraHandledException The formatted exception (note: this method always throws, never returns)
     * @throws AuraHandledException Always throws this exception with the provided message
     *
     * This utility method standardizes error handling across all API callout methods
     * by creating properly formatted exceptions for Lightning Web Components.
     */
    public static AuraHandledException throwException(Object message) {
        AuraHandledException e = new AuraHandledException(message.toString());
        e.setMessage(message.toString());
        throw e;
    }
}
