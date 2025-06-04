/**
 * @description This class provides methods to filter and retrieve Carrier Attribute records.
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_CarrierAttributeController {
    /**
     * @description Method to prepare the common query that can be used over multiple filter methods
     * @return query string
     */
    private static String getBaseQuery() {
        return 'SELECT Carrier_Name__c, State__c, Appointed_LOBs__c, Sub_LOBs__c, Renegade_Appointment__c, Discounts__c ' +
            ', Additional_Qualifier__c, Rater_Available__c, Appointment_Fees__c, Rating__c, Accepting_Appointments__c, Commission_Percent__c ' +
            ', Quoting_Portal_URL__c, Carrier__r.Carrier_Portal_URL__c  ' +
            ' FROM Carrier_Attribute__c ' +
            ' WHERE Carrier__c != \'\'';
    }

    /**
     * @description Method to prepare the simple query that can be used over multiple filter methods
     * @return query string
     */
    @AuraEnabled(cacheable=true)
    public static String getSimpleQuery() {
        return 'SELECT Carrier_Name__c, Quoting_Portal_URL__c , Carrier__r.Carrier_Portal_URL__c , Rating__c, Sub_LOBs__c' +
            ' FROM Carrier_Attribute__c ' +
            ' WHERE Carrier__c != \'\'';
    }

    /**
     * @description Method to provide query filter for state
     * @param state
     * @return string
     */
    public static String getStateFilter(String state) {
        if (state != null && state != '' && state != 'All' && !state.contains(' - ')) {
            return ' AND State__c = \'' + String.escapeSingleQuotes(state) + '\'';
        } else if (state.contains(' - ')) {
            return ' AND State__c LIKE \'%' + String.escapeSingleQuotes(state) + '%\'';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for LOB
     * @param lob
     * @return string
     */
    public static String getLobFilter(String lob) {
        if (lob != null && lob != '' && lob != 'All') {
            return ' AND Appointed_LOBs__c = \'' + String.escapeSingleQuotes(lob) + '\'';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for sub LOB
     * @param subLob
     * @return string
     */
    public static String getSubLobFilter(String subLob) {
        if (subLob != null && subLob != '' && subLob != 'All') {
            return ' AND Sub_LOBs__c = \'' + String.escapeSingleQuotes(subLob) + '\'';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for discounts
     * @param discounts
     * @return string
     */
    public static String getDiscountsFilter(List<String> discounts) {
        if (discounts != null && !discounts.isEmpty()) {
            String includeClause = '';
            for (String discount : discounts) {
                includeClause += '\'' + discount + '\',';
            }
            includeClause = includeClause.substring(0, includeClause.length() - 1);
            return ' AND Discounts__c INCLUDES (' + includeClause + ')';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for tags
     * @param tags
     * @return string
     */
    public static String getTagsFilter(String tags) {
        if (String.isNotBlank(tags)) {
            List<String> qualifiers = tags.split(',');
            List<String> escapedQualifiers = new List<String>();
            for (String qualifier : qualifiers) {
                escapedQualifiers.add(String.escapeSingleQuotes(qualifier.trim()));
            }
            return ' AND (Additional_Qualifier__c LIKE \'%' +
                String.join(escapedQualifiers, '%\' OR Additional_Qualifier__c LIKE \'%') +
                '%\')';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for Additional_Qualifier_c__c
     * @param tags
     * @return string
     */
    public static String getadditionalQualifierTagsFilter(String tags) {
        if (String.isNotBlank(tags)) {
            List<String> qualifiers = tags.split(',');
            List<String> escapedQualifiers = new List<String>();
            for (String qualifier : qualifiers) {
                escapedQualifiers.add(String.escapeSingleQuotes(qualifier.trim()));
            }
            return ' AND (Additional_Qualifier_c__c LIKE \'%' +
                String.join(escapedQualifiers, '%\' OR Additional_Qualifier_c__c LIKE \'%') +
                '%\')';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for appointment Status
     * @param appointmentStatus
     * @return string
     */
    public static String getStatusFilter(String appointmentStatus) {
        if (appointmentStatus != null && appointmentStatus != '' && appointmentStatus != 'All') {
            return ' AND Renegade_Appointment__c = \'' + String.escapeSingleQuotes(appointmentStatus) + '\'';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for rater availability
     * @param raterAvailable
     * @return string
     */
    public static String getRaterFilter(String raterAvailable) {
        if (raterAvailable != null && raterAvailable != '' && raterAvailable != 'All' && raterAvailable != 'false') {
            return ' AND Rater_Available__c = true';
        } else if (raterAvailable == 'false') {
            return ' AND Rater_Available__c = false';
        }
        return '';
    }

    /**
     * @description Method to provide query filter for appetites
     * @param appetites List of appetite values to filter by
     * @return string Filter clause for the query
     */
    public static String getAppetiteFilter(List<String> appetites) {
        if (appetites != null && !appetites.isEmpty()) {
            String includeClause = '';
            for (String appetite : appetites) {
                includeClause += '\'' + appetite + '\',';
            }
            includeClause = includeClause.substring(0, includeClause.length() - 1);
            return ' AND Rating__c IN (' + includeClause + ')';
        }
        return '';
    }

    /**
     * @description Method to provide filtered objects from Carrier_Attribute__c
     * @param filter
     * @return query result
     */
    @AuraEnabled
    public static List<Carrier_Attribute__c> getCarrierAttributes(RI_CarrierAttributeFilter filter) {
        if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
        }
        String query = getBaseQuery();
        if (filter != null) {
            query = query + getFilterClauses(filter);
        }
        query = query + ' LIMIT 500';
        List<Carrier_Attribute__c> results = Database.query(query);
        return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
    }

    /**
     * @description Method to provide filtered objects from Carrier_Attribute__c
     * @param filter filter parameters
     * @param query base query
     * @return query result
     */
    @AuraEnabled
    public static List<Carrier_Attribute__c> fetchCarrierAttributes(RI_CarrierAttributeFilter filter, String query) {
        if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
        }
        if (filter != null && String.isNotBlank(query)) {
            query = query + getFilterClauses(filter);
        }
        query = query + ' LIMIT 500';
        List<Carrier_Attribute__c> results = Database.query(query);
        return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
    }

    private static String getFilterClauses(RI_CarrierAttributeFilter filter) {
        String filterClauses = '';
        filterClauses += getStateFilter(filter.state);
        filterClauses += getLobFilter(filter.lob);
        filterClauses += getSubLobFilter(filter.subLob);
        filterClauses += getDiscountsFilter(filter.discounts);
        filterClauses += getTagsFilter(filter.additionalQualifier);
        filterClauses += getStatusFilter(filter.appointmentStatus);
        filterClauses += getAppetiteFilter(filter.appetites);
        filterClauses += getRaterFilter(filter.raterAvailable);
        //Handling for Department filter in the tags
        if (filter.department != null && String.isNotBlank(filter.department) && filter.department != 'All') {
            filterClauses += getadditionalQualifierTagsFilter(filter.department);
        }
        return filterClauses;
    }
}
