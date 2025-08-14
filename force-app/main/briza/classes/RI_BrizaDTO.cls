/**
 * @description Data Transfer Objects (DTOs) for Briza API integration
 * @author Christopher Thokar
 *
 * This class contains all the DTO structures used for communication with the Briza API.
 * It includes request/response objects for various Briza operations including quotes,
 * applications, products, business classes, and address handling.
 */
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_BrizaDTO {
    /**
     * @description Main response DTO from Briza API containing application and quote data
     * Used for comprehensive responses that include both application details and quote information
     */
    public class ResponseDTO {
        @AuraEnabled
        public String processType;

        @AuraEnabled
        public ApplicationDTO application;

        @AuraEnabled
        public QuoteResponseDTO quotes;

        @AuraEnabled
        public Map<String, Object> policyHeader;
    }

    /**
     * @description DTO representing a Briza application with questionnaire and answers
     * Contains the application ID, questionnaire structure, and user-provided answers
     */
    public class ApplicationDTO {
        @AuraEnabled
        public String id;

        @AuraEnabled
        public QuestionnaireDTO questionnaire;

        @AuraEnabled
        public Map<String, Object> answers;
    }

    /**
     * @description DTO representing the questionnaire structure from Briza
     * Contains the layout configuration and questions for dynamic form rendering
     */
    public class QuestionnaireDTO {
        @AuraEnabled
        public List<Object> layout;

        @AuraEnabled
        public List<Object> questions;
    }

    /**
     * @description Response DTO containing a list of business class options
     * Used when retrieving business classification codes from Briza
     */
    public class BusinessClassResponseDTO {
        @AuraEnabled
        public List<BusinessClassDTO> data;
    }

    /**
     * @description DTO representing a single business class/classification
     * Contains the business class code, title, and hierarchical ancestor information
     */
    public class BusinessClassDTO {
        @AuraEnabled
        public String code;
        @AuraEnabled
        public String title;
        @AuraEnabled
        public List<String> ancestorTitles;
    }

    /**
     * @description Response DTO containing quote data and policy information
     * Wraps the list of quotes with associated policy ID
     */
    public class QuoteResponseDTO {
        @AuraEnabled
        public List<QuoteDTO> data;

        @AuraEnabled
        public String policyId;
    }

    /**
     * @description DTO representing a single insurance quote from Briza
     * Contains all relevant quote information including pricing, coverage, and status
     */
    public class QuoteDTO {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String productId;
        @AuraEnabled
        public String policyPremium;
        @AuraEnabled
        public Integer monthsOfCoverage;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public String carrierName;
        @AuraEnabled
        public List<FailureDto> failures;
        @AuraEnabled
        public String externalQuoteUrl;
    }

    /**
     * @description DTO representing quote failures or errors
     * Contains information about why a quote failed and who is responsible for the failure
     */
    public class FailureDto {
        @AuraEnabled
        public String reason;
        @AuraEnabled
        public String responsible;
    }

    /**
     * @description Response DTO containing a list of available insurance products
     * Used when retrieving product catalog from Briza
     */
    public class ProductResponseDTO {
        @AuraEnabled
        public List<ProductDTO> data;
    }

    /**
     * @description DTO representing a single insurance product
     * Contains product identification, type, underwriter information, and reference URLs
     */
    public class ProductDTO {
        public String productTypeSlug;
        public String productTypeName;
        public String underwriterSlug;
        public String underwriterName;
        public String id;
        public String productTypeId;
        public String underwriterId;
        public String learnMoreUrl;
    }

    /**
     * @description DTO representing a standardized address structure
     * Used for collecting and transmitting address information to Briza API
     */
    public class AddressDTO {
        @AuraEnabled
        public String street;
        @AuraEnabled
        public String secondary;
        @AuraEnabled
        public String city;
        @AuraEnabled
        public String region;
        @AuraEnabled
        public String postalCode;
        @AuraEnabled
        public String county;
        @AuraEnabled
        public String country;
    }

    /**
     * @description Response DTO containing a list of underwriters
     * Used when retrieving underwriters from Briza
     */
    public class UnderwriterResponseDTO {
        @AuraEnabled
        public List<UnderwriterDTO> data;
    }

    /**
     * @description DTO representing a single underwriter
     * Contains the underwriter's ID, name, slug, and logo URL
     */
    public class UnderwriterDTO {
        @AuraEnabled
        public String logoUrl;
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String slug;
    }

    /**
     * @description Response DTO containing a list of credentials
     * Used when retrieving credentials from Briza
     */
    public class CredentialResponseDTO {
        @AuraEnabled
        public List<CredentialDTO> data;
    }

    /**
     * @description DTO representing a single credential
     * Contains the credential's ID, brokerage ID, underwriter ID, and credentials
     */
    public class CredentialDTO {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String brokerageId;
        @AuraEnabled
        public String underwriterId;
        @AuraEnabled
        public Map<String, String> credentials;
    }

    /**
     * @description DTO representing a single credential wrapper
     * Contains the credential's ID, brokerage ID, carrier ID, carrier name, carrier logo URL, carrier slug, and credentials
     */
    public class CredentialWrapperDTO {
        @AuraEnabled
        public String carrierId;
        @AuraEnabled
        public String carrierName;
        @AuraEnabled
        public String carrierLogoUrl;
        @AuraEnabled
        public String carrierSlug;
        @AuraEnabled
        public String credentialId;
        @AuraEnabled
        public String brokerageId;
        @AuraEnabled
        public Boolean isCredentialAvailable;
        @AuraEnabled
        public Map<String, String> credentials;
    }

    /**
     * @description Utility class for building HTTP API requests
     * Provides a fluent interface for constructing API calls to Briza services
     *
     * Example usage:
     * ApiRequest request = new ApiRequest()
     *     .setEndpoint('https://api.briza.com/quotes')
     *     .setMethod('POST')
     *     .setHeaders(headerMap)
     *     .setBody(jsonBody);
     */
    public class ApiRequest {
        public String endpoint;
        public String method;
        public Map<String, String> headers = new Map<String, String>();
        public String body;

        /**
         * @description Sets the API endpoint URL
         * @param endpoint The full URL for the API call
         * @return ApiRequest instance for method chaining
         */
        public ApiRequest setEndpoint(String endpoint) {
            this.endpoint = endpoint;
            return this;
        }

        /**
         * @description Sets the HTTP method for the request
         * @param method HTTP method (GET, POST, PUT, DELETE, etc.)
         * @return ApiRequest instance for method chaining
         */
        public ApiRequest setMethod(String method) {
            this.method = method;
            return this;
        }

        /**
         * @description Sets the HTTP headers for the request
         * @param headers Map of header names to values
         * @return ApiRequest instance for method chaining
         */
        public ApiRequest setHeaders(Map<String, String> headers) {
            this.headers = (headers == null) ? new Map<String, String>() : headers;
            return this;
        }

        /**
         * @description Sets the request body content
         * @param body JSON or other formatted string content for the request body
         * @return ApiRequest instance for method chaining
         */
        public ApiRequest setBody(String body) {
            this.body = body;
            return this;
        }
    }
}
