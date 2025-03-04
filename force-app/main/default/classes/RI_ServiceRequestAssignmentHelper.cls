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

        private static Map<String, Map<String, RI_ServiceRequestAssignmentHelper>> rulesMap = new Map<String, Map<String, RI_ServiceRequestAssignmentHelper>>();

        private static void addRule(String requestType, String subCategory, String priority, String assignment, Integer slaHours) {
            if (!rulesMap.containsKey(requestType)) {
                rulesMap.put(requestType, new Map<String, RI_ServiceRequestAssignmentHelper>());
            }
            rulesMap.get(requestType).put(subCategory, new RI_ServiceRequestAssignmentHelper(priority, assignment, slaHours));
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
            addRule('Cancellation', 'Insured Request', 'High', 24);
            addRule('Cancellation', 'Underwriting', 'High', 24);
            addRule('Cancellation', 'Non-Pay', 'High', 6);
            addRule('Cancellation', 'AOR / BOR', 'High', 24);
            addRule('Mortgagee Change', null, 'Medium', 24);
            addRule('Billing Inquiry', null, 'High', 6);
            addRule('Change Request', null, 'Medium', 24);
            addRule('Certificates', 'COI / POI', 'High', 6);
            addRule('Certificates', 'Auto ID Cards / Dec pages', 'High', 6);
            addRule('Carrier Underwriting Memos', null, 'High', 24);
            addRule('Policy Related Query', null, 'Low', 6);
            addRule('Renewal Query', null, 'Medium', 48);
            addRule('Remarket Request', null, 'High', 48);
            addRule('Claim', null, 'Medium', 24);
            addRule('Policy Payment Inquiry', null, 'Low', 6);
        }
    }