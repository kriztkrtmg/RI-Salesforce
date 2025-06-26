/**
 * @description       : Service class for partner bank query operations
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 06-24-2025
 * @last modified by  : Sushant Babu Luitel
 **/
public with sharing class RI_PartnerBankQueryService {
    /**
     * @description Get unclaimed partner bank records
     * @return List<Partner__c> List of unclaimed partners
     */
    @AuraEnabled
    public static List<Partner__c> getPartnerBank(RI_PartnerBankFilterDTO params) {
        try {
            if (Schema.sObjectType.Partner__c.isAccessible()) {
                return Database.query(buildQuery(params));
            }
            return new List<Partner__c>();
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching partner bank data: ' + e.getMessage());
        }
    }

    private static String getLikeFilter(String filterValue) {
        if (String.isBlank(filterValue)) {
            return '';
        }
        return '%' + filterValue + '%';
    }

    private static String buildQuery(RI_PartnerBankFilterDTO params) {
        String searchTerm = getLikeFilter(params.searchTerm);
        String stateFilter = getLikeFilter(params.stateFilter);
        String cityFilter = getLikeFilter(params.cityFilter);
        String zipFilter = getLikeFilter(params.zipCodeFilter);

        // Start building the query
        String query =
            'SELECT Id, Name, Lead_Potential__c, Partner_Type__c, Partner_Full_Address__StateCode__s, ' +
            'Partner_Full_Address__City__s, Partner_Full_Address__PostalCode__s, CreatedDate ' +
            'FROM Partner__c';

        // List to accumulate WHERE conditions
        List<String> conditions = new List<String>();

        if (params.partnerTypeFilter != null && !params.partnerTypeFilter.isEmpty()) {
            conditions.add('Partner_Type__c IN (' + stringListToSoqlList(params.partnerTypeFilter) + ')');
        }

        if (params.leadPotentialFilter != null && !params.leadPotentialFilter.isEmpty()) {
            conditions.add('Lead_Potential__c IN (' + stringListToSoqlList(params.leadPotentialFilter) + ')');
        }

        if (String.isNotBlank(stateFilter)) {
            conditions.add('Partner_Full_Address__StateCode__s LIKE \'' + escapeSingleQuotes(stateFilter) + '\'');
        }
        if (String.isNotBlank(cityFilter)) {
            conditions.add('Partner_Full_Address__City__s LIKE \'' + escapeSingleQuotes(cityFilter) + '\'');
        }
        if (String.isNotBlank(zipFilter)) {
            conditions.add('Partner_Full_Address__PostalCode__s LIKE \'' + escapeSingleQuotes(zipFilter) + '\'');
        }
        if (String.isNotBlank(searchTerm)) {
            conditions.add('Name LIKE \'' + escapeSingleQuotes(searchTerm) + '\'');
        }

        // Add WHERE clause if there are any conditions
        if (!conditions.isEmpty()) {
            query += ' WHERE ' + String.join(conditions, ' AND ');
        }

        // Final query parts
        query += ' ORDER BY CreatedDate DESC';
        query += ' LIMIT ' + params.limitSize;
        query += ' OFFSET ' + params.offsetSize;

        return query;
    }

    private static String escapeSingleQuotes(String input) {
        return String.isBlank(input) ? '' : input.replaceAll('\'', '\\\'');
    }

    private static String stringListToSoqlList(List<String> items) {
        if (items == null || items.isEmpty()) {
            return '\'\'';
        }
        List<String> escaped = new List<String>();
        for (String item : items) {
            escaped.add('\'' + escapeSingleQuotes(item) + '\'');
        }
        return String.join(escaped, ',');
    }

    @AuraEnabled
    public static Integer getPartnerBankCount(RI_PartnerBankFilterDTO params) {
        try {
            if (Schema.sObjectType.Partner__c.isAccessible()) {
                return Database.countQuery(buildCountQuery(params));
            }
            return 0;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching partner bank data: ' + e.getMessage());
        }
    }

    private static String buildCountQuery(RI_PartnerBankFilterDTO params) {
        String searchTerm = getLikeFilter(params.searchTerm);
        String stateFilter = getLikeFilter(params.stateFilter);
        String cityFilter = getLikeFilter(params.cityFilter);
        String zipFilter = getLikeFilter(params.zipCodeFilter);

        // Start building the query
        String query = 'SELECT COUNT() ' + 'FROM Partner__c';

        // List to accumulate WHERE conditions
        List<String> conditions = new List<String>();

        if (params.partnerTypeFilter != null && !params.partnerTypeFilter.isEmpty()) {
            conditions.add('Partner_Type__c IN (' + stringListToSoqlList(params.partnerTypeFilter) + ')');
        }

        if (params.leadPotentialFilter != null && !params.leadPotentialFilter.isEmpty()) {
            conditions.add('Lead_Potential__c IN (' + stringListToSoqlList(params.leadPotentialFilter) + ')');
        }

        if (String.isNotBlank(stateFilter)) {
            conditions.add('Partner_Full_Address__StateCode__s LIKE \'' + escapeSingleQuotes(stateFilter) + '\'');
        }
        if (String.isNotBlank(cityFilter)) {
            conditions.add('Partner_Full_Address__City__s LIKE \'' + escapeSingleQuotes(cityFilter) + '\'');
        }
        if (String.isNotBlank(zipFilter)) {
            conditions.add('Partner_Full_Address__PostalCode__s LIKE \'' + escapeSingleQuotes(zipFilter) + '\'');
        }
        if (String.isNotBlank(searchTerm)) {
            conditions.add('Name LIKE \'' + escapeSingleQuotes(searchTerm) + '\'');
        }

        // Add WHERE clause if there are any conditions
        if (!conditions.isEmpty()) {
            query += ' WHERE ' + String.join(conditions, ' AND ');
        }

        return query;
    }
}
