/**
 * @description Configuration class for Briza API integration
 * @author Christopher Thokar
 */
public class RI_BrizaConfig {
    /**
     * @description Maps Salesforce policy types to Briza API policy type codes
     * Used to translate between internal policy type names and the codes expected by Briza API
     */
    public static final Map<String, String> POLICY_TYPE_MAPPING = new Map<String, String>{
        'Business Owners' => 'bop',
        'General Liability' => 'gl',
        'Worker\'s Compensation' => 'wc',
        'Miscellaneous Professional Liability' => 'eo',
        'Commercial Cyber And Privacy Liability' => 'cyber'
    };

    /**
     * @description Generates HTTP headers required for Briza API authentication
     * @param apiKey The API key for Briza service authentication
     * @return Map<String, String> HTTP headers containing Content-Type and Authorization
     */
    public static Map<String, String> getHeaders(String apiKey) {
        return new Map<String, String>{ 'Content-Type' => 'application/json', 'Authorization' => 'ApiKey ' + apiKey };
    }
}
