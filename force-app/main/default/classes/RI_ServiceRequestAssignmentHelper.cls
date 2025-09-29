/**
 * @description Helper class for managing service request assignment rules and configurations.
 *              Provides functionality to retrieve assignment information including priority,
 *              assignment type, and SLA hours based on service request type and sub-category.
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public class RI_ServiceRequestAssignmentHelper {
    /** The priority level for the service request (High, Medium, Low) */
    public String priority;

    /** The assignment type indicating who should handle the request (CSR, AM, Producer) */
    public String assignment;

    /** The Service Level Agreement hours for the service request */
    public Integer slaHours;

    /** Static map containing all assignment rules organized by request type and sub-category */
    private static Map<String, Map<String, RI_ServiceRequestAssignmentHelper>> rulesMap = new Map<String, Map<String, RI_ServiceRequestAssignmentHelper>>();

    /**
     * @description Constructor for creating assignment helper instances with priority, assignment, and SLA configuration.
     *
     * @param priority The priority level for the service request (High, Medium, Low)
     * @param assignment The assignment type (CSR, AM, Producer, null)
     * @param slaHours The SLA hours for the service request
     */
    public RI_ServiceRequestAssignmentHelper(String priority, String assignment, Integer slaHours) {
        this.priority = priority;
        this.assignment = assignment;
        this.slaHours = slaHours;
    }

    private static void addRule(
        String requestType,
        String subCategory,
        String priority,
        String assignment,
        Integer slaHours
    ) {
        if (!rulesMap.containsKey(requestType)) {
            rulesMap.put(requestType, new Map<String, RI_ServiceRequestAssignmentHelper>());
        }
        rulesMap.get(requestType)
            .put(subCategory, new RI_ServiceRequestAssignmentHelper(priority, assignment, slaHours));
    }

    /**
     * @description Retrieves assignment information for a given service request type and sub-category.
     *              This method searches the rules map for a matching request type and sub-category combination.
     *              If an exact match is not found, it falls back to the default assignment rule for the request type.
     *
     * @param requestType Service request associated with task
     * @param subCategory Subtype of the service request
     * @return RI_ServiceRequestAssignmentHelper object containing priority, assignment, and SLA hours
     */
    public static RI_ServiceRequestAssignmentHelper getAssignmentInfo(String requestType, String subCategory) {
        if (rulesMap.containsKey(requestType)) {
            Map<String, RI_ServiceRequestAssignmentHelper> subCategoryMap = rulesMap.get(requestType);
            if (subCategoryMap.containsKey(subCategory)) {
                return subCategoryMap.get(subCategory);
            } else if (subCategoryMap.containsKey(null)) {
                // If no specific sub-category match, return the default for the request type
                return subCategoryMap.get(null);
            }
        }
        return null; // No match found
    }

    /**
     * @description Initializes the assignment rules map with all service request types and subcategories.
     *              This method needs to be called before using the getAssignmentInfo method.
     *              It ensures that each service request type has a default assignment rule, even if no specific sub-category exists.
     */
    public static void initializeAssignmentRules() {
        addRule('Cancellation', 'Insured Request', 'High', 'AM', 24);
        addRule('Cancellation', 'Underwriting', 'High', 'AM', 24);
        addRule('Cancellation', 'Non-Pay', 'High', 'CSR', 6);
        addRule('Cancellation', 'AOR / BOR', 'High', 'AM', 24);
        addRule('Mortgagee Change', null, 'Medium', 'CSR', 24);
        addRule('Billing Inquiry', null, 'High', 'CSR', 6);
        addRule('Change Request', null, 'Medium', 'CSR', 24);
        addRule('Certificates', 'COI / POI', 'High', 'CSR', 6);
        addRule('Certificates', 'Auto ID Cards / Dec pages', 'High', 'CSR', 6);
        addRule('Carrier Underwriting Memos', null, 'High', 'CSR', 24);
        addRule('Policy Related Query', null, 'Low', 'CSR', 6);
        addRule('Renewal Query', null, 'Medium', 'AM', 48);
        addRule('Remarket Request', null, 'High', 'AM', 48);
        addRule('Claim', null, 'Medium', 'CSR', 24);
        addRule('Policy Payment Inquiry', null, 'Low', 'CSR', 6);
        addRule('Change Request', 'Update Address', 'High', 'CSR', 24);
        addRule('Change Request', 'Update Coverage / Deductible', 'High', 'CSR', 24);
        addRule('ID Cards / Proof of Insurance', null, 'High', 'CSR', 24);
        addRule('New Policy Inquiry', null, 'High', 'Producer', 24);
        addRule('General Inquiry', null, 'High', 'CSR', 24);
        addRule('Inspection Related', null, 'High', 'CSR', 24);
        addRule('Renewals Related', 'Request Renewal Quote', 'High', 'AM', 24);
        addRule('Renewals Related', 'Current Renewal Status', 'High', 'CSR', 24);
        addRule('Renewals Related', 'Changes to Renewal Terms', 'High', 'AM', 24);
        addRule('Renewals Related', 'Renewal Review', 'High', 'AM', 24);
        addRule('Add / Remove Vehicles', 'Add Vehicle', 'High', 'CSR', 24);
        addRule('Add / Remove Drivers', 'Add Driver', 'High', 'CSR', 24);
        addRule('Cancellation', 'Request to Reinstate', 'High', 'CSR', 24);
        addRule('Add / Remove Vehicles', 'Remove Vehicle', 'High', 'CSR', 24);
        addRule('Add / Remove Drivers', 'Remove Driver', 'High', 'CSR', 24);
        addRule('Beat the Premium', null, 'High', 'AM', 24);
        addRule('Scheduled a Call', null, 'High', null, null);
        addRule('Quote Accepted', null, 'High', 'Producer', 72);
    }
}
