@SuppressWarnings('PMD.VariableNamingConventions, PMD.ExcessivePublicCount')
public class RI_QuoteRushDTO {
    /*public class LeadInfoDTO {
        public AutoPolicyDTO AutoPolicy { get; set; }
    }

    public class AutoPolicyDTO {
        public String AAAMember { get; set; }
        public String BodilyInjury { get; set; }
    }*/

    public class RequestDTO {
        public ClientDTO Client { get; set; }
    }

    public class ClientDTO {
        public String NameFirst { get; set; }
        public String NameLast { get; set; }
        public String EmailAddress { get; set; }
        public String PhoneNumber { get; set; }
        public String EntityType { get; set; }
        public String Gender { get; set; }
        public String Assigned { get; set; }
        public String Address { get; set; }
        public String City { get; set; }
        public String State { get; set; }
        public String Zip { get; set; }
        public String Country { get; set; }
    }

    public class ApiRequest {
        public String endpoint;
        public String method;
        public Map<String, String> headers = new Map<String, String>();
        public String body;

        public ApiRequest setEndpoint(String endpoint) {
            this.endpoint = endpoint;
            return this;
        }

        public ApiRequest setMethod(String method) {
            this.method = method;
            return this;
        }

        public ApiRequest setHeaders(Map<String, String> headers) {
            this.headers = (headers == null) ? new Map<String, String>() : headers;
            return this;
        }

        public ApiRequest setBody(String body) {
            this.body = body;
            return this;
        }
    }
}
