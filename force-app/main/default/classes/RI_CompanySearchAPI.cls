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

            RI_CompanySearchDTOs.FilterRequest filters = (RI_CompanySearchDTOs.FilterRequest) JSON.deserialize(
                requestBody,
                RI_CompanySearchDTOs.FilterRequest.class
            );

            // Find matching carrier accounts
            Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);

            if (carrierIds.isEmpty()) {
                RI_CompanySearchDTOs.PaginatedCompanySearchResponse emptyResponse = new RI_CompanySearchDTOs.PaginatedCompanySearchResponse();
                emptyResponse.pagination.offset = getOffset(filters);
                emptyResponse.pagination.pageSize = getPageSize(filters);
                emptyResponse.pagination.total = 0;
                emptyResponse.pagination.hasMore = false;
                createSuccessResponse(emptyResponse);
                return;
            }

            // Fetch all carrier attributes for the found carriers
            List<Carrier_Attribute__c> allAttributes = RI_CompanySearchQueryBuilder.fetchAllCarrierAttributes(
                carrierIds
            );

            // Transform records to response format
            List<RI_CompanySearchDTOs.CompanySearchResponse> allCompanies = RI_CompanySearchTransformer.transformRecords(
                allAttributes
            );

            // Apply pagination
            RI_CompanySearchDTOs.PaginatedCompanySearchResponse paginatedResponse = applyPagination(
                allCompanies,
                filters
            );

            createSuccessResponse(paginatedResponse);
        } catch (Exception e) {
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

    /**
     * @description Applies pagination to the company list
     * @param allCompanies List of all companies
     * @param filters Filter request containing pagination parameters
     * @return PaginatedCompanySearchResponse Paginated response with metadata
     */
    private static RI_CompanySearchDTOs.PaginatedCompanySearchResponse applyPagination(
        List<RI_CompanySearchDTOs.CompanySearchResponse> allCompanies,
        RI_CompanySearchDTOs.FilterRequest filters
    ) {
        RI_CompanySearchDTOs.PaginatedCompanySearchResponse response = new RI_CompanySearchDTOs.PaginatedCompanySearchResponse();

        Integer total = allCompanies.size();
        Integer offset = getOffset(filters);
        Integer pageSize = getPageSize(filters);

        if (offset < 0) {
            offset = 0;
        }

        if (pageSize <= 0) {
            pageSize = 6;
        }

        Integer endIndex = offset + pageSize;
        Boolean hasMore = endIndex < total;

        if (offset >= total) {
            response.data = new List<RI_CompanySearchDTOs.CompanySearchResponse>();
        } else {
            Integer actualEndIndex = Math.min(endIndex, total);
            response.data = new List<RI_CompanySearchDTOs.CompanySearchResponse>();

            for (Integer i = offset; i < actualEndIndex; i++) {
                response.data.add(allCompanies[i]);
            }
        }

        response.pagination.offset = offset;
        response.pagination.pageSize = pageSize;
        response.pagination.total = total;
        response.pagination.hasMore = hasMore;

        return response;
    }

    /**
     * @description Gets the offset value from filters, defaulting to 0
     * @param filters Filter request
     * @return Integer Offset value
     */
    private static Integer getOffset(RI_CompanySearchDTOs.FilterRequest filters) {
        return filters.offset != null ? filters.offset : 0;
    }

    /**
     * @description Gets the page size value from filters, defaulting to 6
     * @param filters Filter request
     * @return Integer Page size value
     */
    private static Integer getPageSize(RI_CompanySearchDTOs.FilterRequest filters) {
        return filters.pageSize != null && filters.pageSize > 0 ? filters.pageSize : 6;
    }
}
