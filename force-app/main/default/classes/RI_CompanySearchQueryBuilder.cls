/**
 * @description Query builder utility for Company Search API.
 * This class handles all SOQL query construction logic to reduce complexity in the main API class.
 *
 * @author Sandeep Sigdel
 * @Created 2025-09-25
 * @version 1.0
 */
public with sharing class RI_CompanySearchQueryBuilder {
    /**
     * @description Finds matching Carrier Account IDs based on the specific business logic
     * @param filters The search criteria
     * @return Set<String> Set of Carrier Account IDs that match the criteria
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static Set<String> findMatchingCarrierAccounts(RI_CompanySearchDTOs.FilterRequest filters) {
        Set<String> carrierIds = new Set<String>();

        if (!hasSearchFilters(filters)) {
            String soql = 'SELECT Carrier__c FROM Carrier_Attribute__c WHERE Source__c = \'Renegade\' LIMIT 1000';
            List<Carrier_Attribute__c> allAttributes = Database.query(soql);

            for (Carrier_Attribute__c attr : allAttributes) {
                carrierIds.add(attr.Carrier__c);
            }

            return carrierIds;
        }

        // Build the WHERE clause based on the specific business logic
        String whereClause = buildWhereClause(filters);

        if (String.isBlank(whereClause)) {
            return carrierIds;
        }

        // Build the SOQL string to get Carrier IDs (using Set to ensure uniqueness).
        // Source__c='Renegade' gates the Renegade catalog; Agency Height rows must not leak into this search.
        String soql = 'SELECT Carrier__c FROM Carrier_Attribute__c WHERE Source__c = \'Renegade\' AND (' + whereClause + ') LIMIT 1000';

        List<Carrier_Attribute__c> matchingAttributes = Database.query(soql);

        for (Carrier_Attribute__c attr : matchingAttributes) {
            carrierIds.add(attr.Carrier__c);
        }

        return carrierIds;
    }

    /**
     * @description Checks if any search filters are provided (excluding pagination parameters)
     * @param filters The search criteria
     * @return Boolean True if any search filters are present, false otherwise
     */
    private static Boolean hasSearchFilters(RI_CompanySearchDTOs.FilterRequest filters) {
        return String.isNotBlank(filters.insuranceLine) ||
            String.isNotBlank(filters.state) ||
            String.isNotBlank(filters.policyType) ||
            String.isNotBlank(filters.query) ||
            String.isNotBlank(filters.search);
    }

    /**
     * @description Builds the WHERE clause based on the specific business logic
     * @param filters The search criteria
     * @return String The WHERE clause
     */
    private static String buildWhereClause(RI_CompanySearchDTOs.FilterRequest filters) {
        List<String> conditions = new List<String>();

        // Check if user has selected LOB (Line of Business) filters
        Boolean hasLobFilters = String.isNotBlank(filters.insuranceLine) || String.isNotBlank(filters.policyType);

        if (hasLobFilters) {
            conditions.add(buildLobCondition(filters));
        }

        if (String.isNotBlank(filters.query)) {
            conditions.add(buildQueryCondition(filters));
        }

        if (String.isNotBlank(filters.search)) {
            conditions.add(buildSearchCondition(filters));
        }

        // If no specific conditions but we have a state, just filter by state
        if (conditions.isEmpty() && String.isNotBlank(filters.state)) {
            String state = String.escapeSingleQuotes(filters.state);
            conditions.add('State__c = \'' + state + '\'');
        }

        // Combine conditions with OR as per the business logic
        return String.join(conditions, ' OR ');
    }

    /**
     * @description Builds LOB filter condition
     * @param filters The search criteria
     * @return String The LOB condition
     */
    private static String buildLobCondition(RI_CompanySearchDTOs.FilterRequest filters) {
        List<String> lobConditions = new List<String>();

        if (String.isNotBlank(filters.policyType)) {
            String policyType = String.escapeSingleQuotes(filters.policyType);
            lobConditions.add('Appointed_LOBs__c LIKE \'%' + policyType + '%\'');
        }

        if (String.isNotBlank(filters.state)) {
            String state = String.escapeSingleQuotes(filters.state);
            lobConditions.add('State__c = \'' + state + '\'');
        }

        return lobConditions.isEmpty() ? '' : '(' + String.join(lobConditions, ' AND ') + ')';
    }

    /**
     * @description Builds query search condition
     * @param filters The search criteria
     * @return String The query condition
     */
    private static String buildQueryCondition(RI_CompanySearchDTOs.FilterRequest filters) {
        String query = String.escapeSingleQuotes(filters.query);

        String queryCondition =
            '(Carrier__r.Name LIKE \'%' +
            query +
            '%\' ' +
            'OR Carrier__r.Carrier_Short_Name__c LIKE \'%' +
            query +
            '%\' ' +
            'OR Appointed_LOBs__c LIKE \'%' +
            query +
            '%\' ' +
            'OR Sub_LOBs__c LIKE \'%' +
            query +
            '%\' ' +
            'OR Tags__c LIKE \'%' +
            query +
            '%\')';

        if (String.isNotBlank(filters.state)) {
            String state = String.escapeSingleQuotes(filters.state);
            return '(' + queryCondition + ' AND State__c = \'' + state + '\')';
        } else {
            return '(' + queryCondition + ')';
        }
    }

    /**
     * @description Builds search condition for carrier name or LOB
     * @param filters The search criteria
     * @return String The search condition
     */
    private static String buildSearchCondition(RI_CompanySearchDTOs.FilterRequest filters) {
        String searchTerm = String.escapeSingleQuotes(filters.search);

        String searchCondition =
            '(Carrier__r.Name LIKE \'%' +
            searchTerm +
            '%\' ' +
            'OR Carrier__r.Carrier_Short_Name__c LIKE \'%' +
            searchTerm +
            '%\' ' +
            'OR Appointed_LOBs__c LIKE \'%' +
            searchTerm +
            '%\' ' +
            'OR Sub_LOBs__c LIKE \'%' +
            searchTerm +
            '%\')';

        if (String.isNotBlank(filters.state)) {
            String state = String.escapeSingleQuotes(filters.state);
            return '(' + searchCondition + ' AND State__c = \'' + state + '\')';
        } else {
            return '(' + searchCondition + ')';
        }
    }

    /**
     * @description Fetches ALL Carrier Attributes for the given carrier account IDs
     * @param carrierIds Set of Carrier Account IDs
     * @return List<Carrier_Attribute__c> All carrier attribute records for the carriers
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static List<Carrier_Attribute__c> fetchAllCarrierAttributes(Set<String> carrierIds) {
        if (carrierIds.isEmpty()) {
            return new List<Carrier_Attribute__c>();
        }

        // Build SOQL for Carrier Attributes - get ALL Renegade-source attributes for the found carriers
        String carrierIdList = String.join(new List<String>(carrierIds), '\',\'');
        String whereClause = 'WHERE Carrier__c IN (\'' + carrierIdList + '\') AND Source__c = \'Renegade\'';

        // Build the SOQL string
        String soql =
            'SELECT ' +
            'Id,' +
            'Carrier__c,' +
            'Carrier__r.Name,' +
            'Carrier__r.Carrier_Short_Name__c,' +
            'Carrier__r.Carrier_Portal_URL__c,' +
            'Carrier__r.VRNA__Company_Logo_URL__c,' +
            'Carrier__r.Mailing_Address__c,' +
            'Carrier__r.Mailing_Address_Overnight__c,' +
            'Carrier__r.VRNA__NAIC__c,' +
            'Carrier__r.NAIC_Group_Code__c,' +
            'Carrier__r.VRNA__Issuing_Carrier__c,' +
            'Carrier__r.VRNA__Billing_Company__c,' +
            'Carrier__r.VRNA__MGA_Broker_Checkbox__c,' +
            'Carrier__r.AMBest_Rating__c,' +
            'Carrier__r.Demotech_Rating__c,' +
            'Carrier__r.Internal_Contact_Detail__c,' +
            'Carrier__r.Commission_Percentage__c,' +
            'Carrier__r.Appointment_Requirements__c,' +
            'Carrier__r.Appointment_Timeline__c,' +
            'Carrier__r.Quote_TAT__c,' +
            'Carrier__r.Service__c,' +
            'Carrier__r.Claims__c,' +
            'Carrier__r.Underwriting__c,' +
            'Carrier__r.Fax,' +
            'Appointed_LOBs__c,' +
            'Sub_LOBs__c,' +
            'State__c,' +
            'Rating__c,' +
            'Tags__c,' +
            'Promotions__c,' +
            'Appointment_Status__c,' +
            'Accepting_Appointment__c,' +
            'Appointment_Fees__c,' +
            'Rater_Available__c,' +
            'Discounts__c,' +
            'Commission_Percent__c ' +
            'FROM Carrier_Attribute__c ' +
            whereClause;

        return Database.query(soql);
    }
}
