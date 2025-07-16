/**
 * @description Utility class for Rating and Quoting (RNQ) operations
 * @author Salesforce Development Team
 * @date 2024
 */
public with sharing class RI_RNQUtils {
    /**
     * @description Adds a WHERE clause for state code filtering to the provided clauses list
     * @param stateCode The state code to filter by (e.g., 'CA', 'NY')
     * @param clauses List of WHERE clauses to append to
     */
    public static void addClauseForStateCode(String stateCode, List<String> clauses) {
        if (String.isNotBlank(stateCode)) {
            clauses.add('State__c = \'' + String.escapeSingleQuotes(stateCode) + '\'');
        }
    }

    /**
     * @description Adds a WHERE clause for policy type filtering to the provided clauses list
     * @param policyType The policy type to filter by
     * @param clauses List of WHERE clauses to append to
     */
    public static void addClauseForPolicyType(String policyType, List<String> clauses) {
        if (String.isNotBlank(policyType)) {
            clauses.add('Appointed_LOBs__c = \'' + String.escapeSingleQuotes(policyType) + '\'');
        }
    }

    /**
     * @description Adds a WHERE clause for policy department filtering using LIKE operator
     * @param policyDepartment The policy department to filter by (partial match supported)
     * @param clauses List of WHERE clauses to append to
     */
    public static void addClauseForPolicyDepartment(String policyDepartment, List<String> clauses) {
        if (String.isNotBlank(policyDepartment)) {
            clauses.add('Additional_Qualifier_c__c LIKE \'%' + String.escapeSingleQuotes(policyDepartment) + '%\'');
        }
    }

    /**
     * @description Adds a WHERE clause for rater availability filtering
     * @param raterAvailable Boolean indicating if rater should be available (true) or not (false)
     * @param clauses List of WHERE clauses to append to
     */
    public static void addClauseForRaterAvailability(Boolean raterAvailable, List<String> clauses) {
        if (raterAvailable != null) {
            clauses.add('Rater_Available__c = ' + String.valueOf(raterAvailable));
        }
    }

    /**
     * @description Adds a WHERE clause for carrier codes filtering using IN operator
     * @param carrierCodes List of carrier codes to filter by
     * @param clauses List of WHERE clauses to append to
     */
    public static void addClauseForCarrierCodes(List<String> carrierCodes, List<String> clauses) {
        if (carrierCodes != null && !carrierCodes.isEmpty()) {
            List<String> escapedCodes = new List<String>();
            for (String code : carrierCodes) {
                escapedCodes.add('\'' + String.escapeSingleQuotes(code) + '\'');
            }
            clauses.add('Quoting_Carrier_Code__c IN (' + String.join(escapedCodes, ',') + ')');
        }
    }

    /**
     * @description Constructs property key from account shipping details
     * @param account Account record with shipping details
     * @return Property key string
     */
    public static String constructPropertyKey(Account account) {
        // Build propertyKey with null-safe string concatenation
        String street = account.ShippingStreet != null ? account.ShippingStreet : '';
        String postal = account.ShippingPostalCode != null ? account.ShippingPostalCode : '';
        String state = account.ShippingStateCode != null ? account.ShippingStateCode : '';
        // generating propertyKey value to match with formula field Unique_Key__c
        return (street + postal + state).replace(' ', '');
    }

    /**
     * @description Builds WHERE clause conditions based on filter criteria
     * @param filter DTO containing filter criteria to convert to SOQL conditions
     * @return String containing the WHERE clause conditions joined with AND
     */
    // Appends Filter clauses in SOQL query string
    public static String getFilterClauses(RI_RNQ_CarrierAttributeDto filter) {
        List<String> clauses = new List<String>();

        addClauseForStateCode(filter.stateCode, clauses);
        addClauseForPolicyType(filter.policyType, clauses);
        addClauseForCarrierCodes(filter.carrierCodes, clauses);
        addClauseForPolicyDepartment(filter.policyDepartment, clauses);
        addClauseForRaterAvailability(filter.raterAvailable, clauses);

        return String.join(clauses, ' AND ');
    }

    /**
     * @description Retrives permission set Id from the permission set name
     * @param permissionSetName - Name of the permission set
     * @return Id of the permission set
     */
    public static Id getPermissionSetId(String permissionSetName) {
        try {
            if (!Schema.sObjectType.PermissionSet.isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Permission Set records');
            }
            return [SELECT Id FROM PermissionSet WHERE Name = :permissionSetName LIMIT 1].Id;
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Retrives permission set assignment from the assignee Id and permission set Id
     * @param assigneeId - Id of the assignee
     * @param permissionSetId - Id of the permission set
     * @return List of permission set assignments
     */
    public static List<PermissionSetAssignment> getPermissionSetAssignment(Id assigneeId, Id permissionSetId) {
        if (assigneeId == null || permissionSetId == null) {
            return new List<PermissionSetAssignment>();
        }
        if (!Schema.sObjectType.PermissionSetAssignment.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Permission Set Assignment records');
        }
        return [
            SELECT Id
            FROM PermissionSetAssignment
            WHERE AssigneeId = :assigneeId AND PermissionSetId = :permissionSetId
            LIMIT 1
        ];
    }

    /**
     * @description Gets carrier attributes for the given carrier codes and filters
     * @param carriers List of RI_CarrierWrapper objects to extract carrier codes from
     * @return List of Carrier_Attribute__c records matching the filter criteria
     */
    public static List<String> extractCarrierCodes(List<RI_CarrierWrapper> carriers) {
        List<String> carrierCodes = new List<String>();
        for (RI_CarrierWrapper carrier : carriers) {
            carrierCodes.add(carrier.carrierCode);
        }
        return carrierCodes;
    }
}
