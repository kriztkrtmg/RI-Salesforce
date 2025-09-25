/**
 * @description REST API class for searching companies with filtering capabilities.
 * This class provides a POST endpoint that allows clients to search for companies
 * based on various filter criteria including insurance line, state, policy type, and text search.
 * The API returns carrier attribute records that match the specified search criteria.
 * 
 * @author Sandeep Sigdel
 * @Created 2025-09-25
 * @version 1.0
 * 
 * @example
 * POST /services/apexrest/public/api/v1/search/companies/
 * Content-Type: application/json
 * 
 * {
 *   "insuranceLine": "Property",
 *   "state": "CA",
 *   "policyType": "Homeowners",
 *   "query": "State Farm",
 *   "source": "web"
 * }
 */
@RestResource(urlMapping='/public/api/v1/search/companies/*')
global with sharing class RI_CompanySearchAPI {
    
    /**
     * @description Searches companies based on provided filter criteria.
     * This method processes a POST request with filter parameters and returns matching
     * company records as JSON. The method supports filtering by insurance line,
     * state, policy type, and text search across multiple company fields.
     */
    @HttpPost
    global static void searchCompanies() {
        try {
            // Parse request body
            String requestBody = RestContext.request.requestBody.toString();
            System.debug(LoggingLevel.DEBUG, 'Request Body: ' + requestBody);
            
            RI_CompanySearchDTOs.FilterRequest filters = (RI_CompanySearchDTOs.FilterRequest) JSON.deserialize(requestBody, RI_CompanySearchDTOs.FilterRequest.class);
            
            // Find matching carrier accounts
            Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
            System.debug(LoggingLevel.DEBUG, 'Found ' + carrierIds.size() + ' matching carrier accounts');
            
            if (carrierIds.isEmpty()) {
                createSuccessResponse(new List<RI_CompanySearchDTOs.CompanySearchResponse>());
                return;
            }
            
            // Fetch all carrier attributes for the found carriers
            List<Carrier_Attribute__c> allAttributes = RI_CompanySearchQueryBuilder.fetchAllCarrierAttributes(carrierIds);
            System.debug(LoggingLevel.DEBUG, 'Fetched ' + allAttributes.size() + ' carrier attribute records');
            
            // Transform records to response format
            List<RI_CompanySearchDTOs.CompanySearchResponse> companies = RI_CompanySearchTransformer.transformRecords(allAttributes);
            System.debug(LoggingLevel.DEBUG, 'Transformed to ' + companies.size() + ' company responses');
            
            createSuccessResponse(companies);
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Error in searchCompanies: ' + e.getMessage());
            System.debug(LoggingLevel.ERROR, 'Stack trace: ' + e.getStackTraceString());
            createErrorResponse('An error occurred: ' + e.getMessage());
        }
    }
    
    
    /**
     * @description Creates a successful REST response
     * @param data The data to return
     */
    private static void createSuccessResponse(Object data) {
        RestContext.response.statusCode = 200;
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(data));
    }
    
    /**
     * @description Creates an error REST response
     * @param errorMessage The error message
     */
    private static void createErrorResponse(String errorMessage) {
        Map<String, String> errorResponse = new Map<String, String>{
            'message' => 'Please check your request parameters and try again.',
            'error' => errorMessage
        };
        
        RestContext.response.statusCode = 400;
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(errorResponse));
    }
}