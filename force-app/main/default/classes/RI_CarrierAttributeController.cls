/**
 * @description This class provides methods to filter and retrieve Carrier Attribute records.
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_CarrierAttributeController {
    // Processor map - declared at class level as per style guide
    private static final Map<Type, FilterProcessor> FILTER_PROCESSORS = new Map<Type, FilterProcessor>{
        StateFilterProcessor.class => new StateFilterProcessor(),
        LobFilterProcessor.class => new LobFilterProcessor(),
        SubLobFilterProcessor.class => new SubLobFilterProcessor(),
        DiscountsFilterProcessor.class => new DiscountsFilterProcessor(),
        TagsFilterProcessor.class => new TagsFilterProcessor(),
        StatusFilterProcessor.class => new StatusFilterProcessor(),
        RaterFilterProcessor.class => new RaterFilterProcessor(),
        AppetiteFilterProcessor.class => new AppetiteFilterProcessor(),
        DepartmentFilterProcessor.class => new DepartmentFilterProcessor()
    };

    /**
     * @description Map of query names to their corresponding queries
     */
    public static final Map<String, String> QUERY_MAP = new Map<String, String>{
        'baseQuery' => getBaseQuery(),
        'simpleQuery' => getSimpleQuery(),
        'enigmaQuery' => getEnigmaQuery()
    };

    /**
     * @description Method to prepare the common query that can be used over multiple filter methods
     * @return query string
     */
    private static String getBaseQuery() {
        return 'SELECT Carrier_Name__c, State__c, Appointed_LOBs__c, Sub_LOBs__c, Appointment_Status__c, Discounts__c ' +
            ', Tags__c, Rater_Available__c, Appointment_Fees__c, Rating__c, Accepting_Appointment_Status__c ' +
            ', Quoting_Portal_URL__c, Carrier__r.Carrier_Portal_URL__c, Commission_Percent__c, Promotions__c ' +
            ' FROM Carrier_Attribute__c ' +
            ' WHERE Carrier__c != \'\' AND Carrier__r.Agent_Visibility__c = true AND Source__c = \'Renegade\'';
    }

    /**
     * @description Method to prepare the simple query that can be used over multiple filter methods
     * @return query string
     */
    @AuraEnabled(cacheable=true)
    public static String getSimpleQuery() {
        return 'SELECT Carrier_Name__c, Quoting_Portal_URL__c , Carrier__r.Carrier_Portal_URL__c , Rating__c, Sub_LOBs__c' +
            ' FROM Carrier_Attribute__c ' +
            ' WHERE Carrier__c != \'\' AND Source__c = \'Renegade\'';
    }

    /**
     * @description Method to prepare the enigma query that can be used over multiple filter methods
     * @return query string
     */
    @AuraEnabled(cacheable=true)
    public static String getEnigmaQuery() {
        return 'SELECT Id, Carrier_Name__c, Quoting_Carrier_Code__c, Carrier__r.VRNA__Company_Logo_URL__c, ' +
                           'Quoting_Portal_URL__c, Carrier__r.Carrier_Portal_URL__c, Appointed_LOBs__c, State__c ' +
                           'FROM Carrier_Attribute__c ' +
                           'WHERE Carrier__c != \'\' AND Source__c = \'Renegade\'';
    }

    /**
     * @description Interface for filter processors
     */
    public interface FilterProcessor {
        /**
         * @description Applies the filter to the query
         * @param filter The filter to apply
         * @return The WHERE clause fragment for this filter
         */
        String applyFilter(RI_CarrierAttributeFilter filter);
    }

    /**
     * @description Processor for state filters
     */
    public class StateFilterProcessor implements FilterProcessor {
        /**
         * @description Applies state filter
         * @param filter The filter containing state criteria
         * @return WHERE clause for state filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            if (String.isBlank(filter.state) || filter.state == 'All') {
                return '';
            }

            if (filter.state.contains(' - ')) {
                return ' AND State__c LIKE \'%' + String.escapeSingleQuotes(filter.state) + '%\'';
            }
            return ' AND State__c = \'' + String.escapeSingleQuotes(filter.state) + '\'';
        }
    }

    /**
     * @description Processor for LOB filters
     */
    public class LobFilterProcessor implements FilterProcessor {
        /**
         * @description Applies LOB filter
         * @param filter The filter containing LOB criteria
         * @return WHERE clause for LOB filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            return simpleValueFilter('Appointed_LOBs__c', filter.lob);
        }
    }

    /**
     * @description Processor for sub-LOB filters
     */
    public class SubLobFilterProcessor implements FilterProcessor {
        /**
         * @description Applies sub-LOB filter
         * @param filter The filter containing sub-LOB criteria
         * @return WHERE clause for sub-LOB filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            return simpleValueFilter('Sub_LOBs__c', filter.subLob);
        }
    }

    /**
     * @description Processor for discounts filters
     */
    public class DiscountsFilterProcessor implements FilterProcessor {
        /**
         * @description Applies discounts filter
         * @param filter The filter containing discounts criteria
         * @return WHERE clause for discounts filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            if (filter.discounts == null || filter.discounts.isEmpty()) {
                return '';
            }
            return ' AND Discounts__c INCLUDES (' + joinQuotedStrings(filter.discounts) + ')';
        }
    }

    /**
     * @description Processor for tags filters
     */
    public class TagsFilterProcessor implements FilterProcessor {
        /**
         * @description Applies tags filter
         * @param filter The filter containing tags criteria
         * @return WHERE clause for tags filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            if (String.isBlank(filter.additionalQualifier)) {
                return '';
            }
            return buildLikeClause('Tags__c', filter.additionalQualifier.split(','));
        }
    }

    /**
     * @description Processor for status filters
     */
    public class StatusFilterProcessor implements FilterProcessor {
        /**
         * @description Applies status filter
         * @param filter The filter containing status criteria
         * @return WHERE clause for status filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            return simpleValueFilter('Appointment_Status__c', filter.appointmentStatus);
        }
    }

    /**
     * @description Processor for rater filters
     */
    public class RaterFilterProcessor implements FilterProcessor {
        /**
         * @description Applies rater filter
         * @param filter The filter containing rater criteria
         * @return WHERE clause for rater filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            if (String.isBlank(filter.raterAvailable) || filter.raterAvailable == 'All') {
                return '';
            }

            if (filter.raterAvailable == 'false') {
                return ' AND Rater_Available__c = false';
            }
            return ' AND Rater_Available__c = true';
        }
    }

    /**
     * @description Processor for department filters
     */
    public class DepartmentFilterProcessor implements FilterProcessor {
        /**
         * @description Applies department filter
         * @param filter The filter containing department criteria
         * @return WHERE clause for department filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            if (String.isBlank(filter.department) || filter.department == 'All') {
                return '';
            }
            return buildLikeClause('Tags__c', filter.department.split(','));
        }
    }

    /**
     * @description Processor for appetite filters
     */
    public class AppetiteFilterProcessor implements FilterProcessor {
        /**
         * @description Applies appetite filter
         * @param filter The filter containing appetite criteria
         * @return WHERE clause for appetite filter
         */
        public String applyFilter(RI_CarrierAttributeFilter filter) {
            if (filter.appetites == null || filter.appetites.isEmpty()) {
                return '';
            }
            return ' AND Rating__c IN (' + joinQuotedStrings(filter.appetites) + ')';
        }
    }

    /**
     * @description Helper method for simple value filters
     * @param fieldName The field to filter on
     * @param value The filter value
     * @return WHERE clause fragment
     */
    private static String simpleValueFilter(String fieldName, String value) {
        if (String.isBlank(value) || value == 'All') {
            return '';
        }
        return ' AND ' + fieldName + ' = \'' + String.escapeSingleQuotes(value) + '\'';
    }

    /**
     * @description Helper method to build LIKE clauses
     * @param fieldName The field to filter on
     * @param values The values to include in LIKE clauses
     * @return WHERE clause fragment
     */
    private static String buildLikeClause(String fieldName, List<String> values) {
        List<String> escapedValues = new List<String>();
        for (String val : values) {
            escapedValues.add(String.escapeSingleQuotes(val.trim()));
        }
        return ' AND (' +
            fieldName +
            ' LIKE \'%' +
            String.join(escapedValues, '%\' OR ' + fieldName + ' LIKE \'%') +
            '%\')';
    }

    /**
     * @description Helper method to join strings with quotes
     * @param values The values to join
     * @return Comma-separated quoted values
     */
    private static String joinQuotedStrings(List<String> values) {
        String result = '';
        for (String val : values) {
            result += '\'' + String.escapeSingleQuotes(val) + '\',';
        }
        return result.removeEnd(',');
    }

    /**
     * @description Builds all filter clauses
     * @param filter The filter criteria
     * @return Combined WHERE clause fragments
     */
    private static String getFilterClauses(RI_CarrierAttributeFilter filter) {
        if (filter == null) {
            return '';
        }

        String filterClauses = '';
        for (FilterProcessor processor : FILTER_PROCESSORS.values()) {
            filterClauses += processor.applyFilter(filter);
        }
        return filterClauses;
    }

    /**
     * @description Method to provide filtered objects from Carrier_Attribute__c
     * @param filter The filter criteria
     * @return List of filtered Carrier_Attribute__c records
     */
    @AuraEnabled
    public static List<Carrier_Attribute__c> getCarrierAttributes(RI_CarrierAttributeFilter filter) {
        if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
        }

        String query = getBaseQuery() + getFilterClauses(filter) + ' LIMIT 500';
        List<Carrier_Attribute__c> results = Database.query(query);
        return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
    }

    /**
     * @description Method to provide filtered objects from Carrier_Attribute__c with custom query
     * @param filter The filter criteria
     * @param query The base query to use
     * @return List of filtered Carrier_Attribute__c records
     */
    @AuraEnabled
    public static List<Carrier_Attribute__c> fetchCarrierAttributes(RI_CarrierAttributeFilter filter, String query) {
        if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
        }

        if (filter != null && String.isNotBlank(query)) {
            query += getFilterClauses(filter);
        }

        query += ' LIMIT 500';
        List<Carrier_Attribute__c> results = Database.query(query);
        return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
    }
}
