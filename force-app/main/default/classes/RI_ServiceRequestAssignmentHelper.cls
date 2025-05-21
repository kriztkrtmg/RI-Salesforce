@SuppressWarnings('PMD.ExcessiveParameterList')
public class RI_ServiceRequestAssignmentHelper {
	public String priority;
	public String assignment;
	public Integer slaHours;

	public RI_ServiceRequestAssignmentHelper(String priority, String assignment, Integer slaHours) {
		this.priority = priority;
		this.assignment = assignment;
		this.slaHours = slaHours;
	}
	public String priority;
	public String assignment;
	public Integer slaHours;

	public RI_ServiceRequestAssignmentHelper(String priority, String assignment, Integer slaHours) {
		this.priority = priority;
		this.assignment = assignment;
		this.slaHours = slaHours;
	}

	private static Map<String, Map<String, RI_ServiceRequestAssignmentHelper>> rulesMap = new Map<String, Map<String, RI_ServiceRequestAssignmentHelper>>();
	private static Map<String, Map<String, RI_ServiceRequestAssignmentHelper>> rulesMap = new Map<String, Map<String, RI_ServiceRequestAssignmentHelper>>();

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
		addRule('New Policy Inquiry', null, 'High', 'AM', 48);
		addRule('Beat the Premium', null, 'High', 'AM', 48);
	}
}
