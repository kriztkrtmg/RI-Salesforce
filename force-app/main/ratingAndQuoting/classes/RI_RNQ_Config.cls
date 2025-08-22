/**
 * @description       : Configuration class for the Rating and Quoting (RNQ) integration system.
 *                      Contains constants, mappings, and configuration values used across the RNQ module.
 * @author            : Christopher
 * @group             : Rating and Quoting
 * @last modified on  : 20-08-2025
 * @version           : 1.0
 * 
 * This class provides centralized configuration for:
 * - Phoenix API endpoints and parameters
 * - Integration type definitions
 * - Policy type to Line of Business (LOB) mappings
 * - LOB to Policy type reverse mappings
 * - Appointment status mappings for carrier appointment workflows
 * 
 * @example
 * // Get the LOB code for a policy type
 * String lobCode = RI_RNQ_Config.POLICY_TYPE_LOB_MAPPING.get('Homeowners'); // Returns 'HOME'
 * 
 * // Get the policy type for an LOB code
 * String policyType = RI_RNQ_Config.LOB_POLICY_TYPE_MAPPING.get('HOME'); // Returns 'Homeowners'
 * 
 * // Check if an integration type is supported
 * Boolean isSupported = RI_RNQ_Config.INTEGRATION_TYPES.contains('EZLYNX'); // Returns true
 */
public class RI_RNQ_Config {

    /**
     * @description Phoenix API endpoint template for line of business carriers.
     *              Uses {0} placeholder for line of business parameter.
     * @example '/phoenix/api/v2/line-of-business/HOME/carriers'
     */
    public static final String PHOENIX_LOB_URL = '/phoenix/api/v2/line-of-business/{0}/carriers';

    /**
     * @description Query parameter for state or province code in Phoenix API calls.
     *              Appended to API URLs to filter results by geographic location.
     * @example '?stateOrProvinceCode=GA'
     */
    public static final String STATE_PARAMS = '?stateOrProvinceCode=';

    /**
     * @description List of supported integration types for the RNQ system.
     *              Defines the available integration methods for carrier connectivity.
     * @values
     * - 'EZLYNX': Integration through EZLynx platform
     * - 'DIRECT': Direct integration with carrier APIs
     */
    public static final List<String> INTEGRATION_TYPES = new List<String>{ 'EZLYNX', 'DIRECT' };

    /**
     * @description Mapping from Salesforce Policy Type picklist values to Line of Business (LOB) codes.
     *              Used when sending data to external systems that require LOB codes.
     * @example
     * 'Homeowners' => 'HOME'
     * 'Personal Auto' => 'AUTO'
     * 'Flood' => 'FLOOD'
     * 
     * @see LOB_POLICY_TYPE_MAPPING for reverse mapping
     */
    public static final Map<String, String> POLICY_TYPE_LOB_MAPPING = new Map<String, String>{
        'Homeowners' => 'HOME',
        'Personal Auto' => 'AUTO',
        'Flood' => 'FLOOD'
    };

    /**
     * @description Reverse mapping from Line of Business (LOB) codes to Salesforce Policy Type picklist values.
     *              Used when receiving data from external systems that provide LOB codes.
     * @example
     * 'HOME' => 'Homeowners'
     * 'AUTO' => 'Personal Auto'
     * 'FLOOD' => 'Flood'
     * 
     * @see POLICY_TYPE_LOB_MAPPING for forward mapping
     */
    public static final Map<String, String> LOB_POLICY_TYPE_MAPPING = new Map<String, String>{
        'HOME' => 'Homeowners',
        'AUTO' => 'Personal Auto',
        'FLOOD' => 'Flood'
    };

    /**
     * @description Mapping from detailed appointment statuses to simplified workflow categories.
     *              Groups complex status values into actionable workflow states for business processes.
     * 
     * @categories
     * - 'Appointed': Successfully completed appointments
     * - 'In Progress': Active or pending appointment processes
     * - 'Request Now': Requires immediate attention or action
     * 
     * @example
     * 'Completed; Appointed' => 'Appointed'
     * 'Applied' => 'In Progress'
     * 'Rejected' => 'Request Now'
     */
    public static final Map<String, String> APPOINTMENT_STATUS_MAPPING = new Map<String, String>{
        
        // Appointed - Successfully completed appointments
        'Completed; Appointed' => 'Appointed',
        'Completed; Just in Time Appointment' => 'Appointed',
        'Completed; Login Only Sent' => 'Appointed',

        // In Progress - Active or pending appointment processes
        'Applied' => 'In Progress',
        'Followed Up' => 'In Progress',
        'Initiated' => 'In Progress',
        'Not Started' => 'In Progress',
        
        // Request Now - Requires immediate attention or action
        'Applied for Termination' => 'Request Now',
        'Completed; Terminated' => 'Request Now',
        'Disregarded Request' => 'Request Now',
        'Internal Error Received While Applying' => 'Request Now',
        'No Response' => 'Request Now',
        'Not Applied' => 'Request Now',
        'Rejected' => 'Request Now',
        'Suspended' => 'Request Now'
    };
}
