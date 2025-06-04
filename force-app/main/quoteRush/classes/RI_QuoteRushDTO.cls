/**
 * @description Data Transfer Object (DTO) definitions for QuoteRush integration.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
@SuppressWarnings('PMD.VariableNamingConventions, PMD.ExcessivePublicCount')
public class RI_QuoteRushDTO {
    /*public class LeadInfoDTO {
        public AutoPolicyDTO AutoPolicy { get; set; }
    }

    public class AutoPolicyDTO {
        public String AAAMember { get; set; }
        public String BodilyInjury { get; set; }
    }*/

    /**
     * @description DTO for QuoteRush lead creation request.
     */
    public class RequestDTO {
        public ClientDTO Client { get; set; }
    }

    /**
     * @description DTO representing a client for QuoteRush API requests.
     */
    public class ClientDTO {
        /**
         * @description The first name of the client.
         */
        public String NameFirst { get; set; }
        /**
         * @description The last name of the client.
         */
        public String NameLast { get; set; }
        /**
         * @description The email address of the client.
         */
        public String EmailAddress { get; set; }
        /**
         * @description The phone number of the client.
         */
        public String PhoneNumber { get; set; }
        /**
         * @description The gender of the client.
         */
        public String Gender { get; set; }
        /**
         * @description The assigned user of the client.
         */
        public String Assigned { get; set; }
        /** 
         * @description The address of the client 
         */
        public String Address { get; set; }
        /**
         * @description The city of the client.
         */
        public String City { get; set; }
        /**
         * @description The state of the client.
         */
        public String State { get; set; }
        /**
         * @description The zip code of the client.
         */
        public String Zip { get; set; }
        /**
         * @description The country of the client.
         */
        public String Country { get; set; }
    }

    /**
     * @description DTO for encapsulating API request details for QuoteRush.
     */
    public class ApiRequest {
        public String endpoint;
        public String method;
        public Map<String, String> headers = new Map<String, String>();
        public String body;

        /**
         * @description Sets the endpoint for the API request.
         * @param endpoint The endpoint URL.
         * @return ApiRequest The current instance for chaining.
         */
        public ApiRequest setEndpoint(String endpoint) {
            this.endpoint = endpoint;
            return this;
        }

        /**
         * @description Sets the HTTP method for the API request.
         * @param method The HTTP method (e.g., 'POST', 'GET').
         * @return ApiRequest The current instance for chaining.
         */
        public ApiRequest setMethod(String method) {
            this.method = method;
            return this;
        }

        /**
         * @description Sets the headers for the API request.
         * @param headers The headers map.
         * @return ApiRequest The current instance for chaining.
         */
        public ApiRequest setHeaders(Map<String, String> headers) {
            this.headers = (headers == null) ? new Map<String, String>() : headers;
            return this;
        }

        /**
         * @description Sets the body for the API request.
         * @param body The request body as a JSON string.
         * @return ApiRequest The current instance for chaining.
         */
        public ApiRequest setBody(String body) {
            this.body = body;
            return this;
        }
    }
}
