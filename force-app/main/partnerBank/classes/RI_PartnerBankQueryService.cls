/**
 * @description       : Service class for partner bank query operations
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 06-24-2025
 * @last modified by  : Sushant Babu Luitel
 **/
public with sharing class RI_PartnerBankQueryService {
    /**
     * @description Get partner bank records
     * @param params Filter parameters
     * @return List<Partner__c> List of partner bank records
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

    /**
     * @description Get LIKE filter for a string
     * @param filterValue String to filter
     * @return String LIKE filter
     */
    private static String getLikeFilter(String filterValue) {
        if (String.isBlank(filterValue)) {
            return '';
        }
        return '%' + filterValue + '%';
    }

    /**
     * @description Build the query for partner bank data
     * @param params Filter parameters
     * @return String Query string
     */
    private static String buildQuery(RI_PartnerBankFilterDTO params) {
        String selectClause =
            'SELECT Id, Name, Lead_Potential__c, Partner_Type__c, Partner_Full_Address__StateCode__s, ' +
            'Partner_Full_Address__City__s, Partner_Full_Address__PostalCode__s,Partner_Full_Address__CountryCode__s, Partner_Full_Address__Street__s, CreatedDate ' +
            'FROM Partner__c';

        String whereClause = buildWhereClause(params);
        String orderByClause = ' ORDER BY CreatedDate DESC';
        String limitClause = ' LIMIT ' + params.limitSize + ' OFFSET ' + params.offsetSize;

        return selectClause + whereClause + orderByClause + limitClause;
    }

    /**
     * @description Build the query for partner bank count
     * @param params Filter parameters
     * @return String Query string
     */
    private static String buildCountQuery(RI_PartnerBankFilterDTO params) {
        String selectClause = 'SELECT COUNT() FROM Partner__c';
        String whereClause = buildWhereClause(params);

        return selectClause + whereClause;
    }

    /**
     * @description Build WHERE clause with all filter conditions
     * @param params Filter parameters
     * @return String WHERE clause
     */
    private static String buildWhereClause(RI_PartnerBankFilterDTO params) {
        List<String> conditions = buildWhereConditions(params);

        // Add mandatory conditions
        conditions.add('Partner_Bank__c = true');
        conditions.add('Claim_Status__c = \'Unclaimed\'');

        return conditions.isEmpty() ? '' : ' WHERE ' + String.join(conditions, ' AND ');
    }

    /**
     * @description Build list of WHERE conditions based on filter parameters
     * @param params Filter parameters
     * @return List<String> List of WHERE conditions
     */
    private static List<String> buildWhereConditions(RI_PartnerBankFilterDTO params) {
        List<String> conditions = new List<String>();

        // Add list-based filter conditions
        addListFilterConditions(conditions, params);

        // Add address-based filter conditions
        addAddressFilterConditions(conditions, params);

        // Add search term condition
        addSearchTermCondition(conditions, params);

        return conditions;
    }

    /**
     * @description Add list-based filter conditions (Partner Type, Lead Potential)
     * @param conditions List to add conditions to
     * @param params Filter parameters
     */
    private static void addListFilterConditions(List<String> conditions, RI_PartnerBankFilterDTO params) {
        if (isNotEmpty(params.partnerTypeFilter)) {
            conditions.add('Partner_Type__c IN (' + stringListToSoqlList(params.partnerTypeFilter) + ')');
        }

        if (isNotEmpty(params.leadPotentialFilter)) {
            conditions.add('Lead_Potential__c IN (' + stringListToSoqlList(params.leadPotentialFilter) + ')');
        }
    }

    /**
     * @description Add address-based filter conditions (State, City, Zip)
     * @param conditions List to add conditions to
     * @param params Filter parameters
     */
    private static void addAddressFilterConditions(List<String> conditions, RI_PartnerBankFilterDTO params) {
        String stateFilter = getLikeFilter(params.stateFilter);
        String cityFilter = getLikeFilter(params.cityFilter);
        String zipFilter = getLikeFilter(params.zipCodeFilter);

        if (String.isNotBlank(stateFilter)) {
            conditions.add('Partner_Full_Address__StateCode__s LIKE \'' + escapeSingleQuotes(stateFilter) + '\'');
        }
        if (String.isNotBlank(cityFilter)) {
            conditions.add('Partner_Full_Address__City__s LIKE \'' + escapeSingleQuotes(cityFilter) + '\'');
        }
        if (String.isNotBlank(zipFilter)) {
            conditions.add('Partner_Full_Address__PostalCode__s LIKE \'' + escapeSingleQuotes(zipFilter) + '\'');
        }
    }

    /**
     * @description Add search term condition (searches in City and State)
     * @param conditions List to add conditions to
     * @param params Filter parameters
     */
    private static void addSearchTermCondition(List<String> conditions, RI_PartnerBankFilterDTO params) {
        String searchTerm = getLikeFilter(params.searchTerm);

        if (String.isNotBlank(searchTerm)) {
            String escapedTerm = escapeSingleQuotes(searchTerm);
            conditions.add(
                '(Partner_Full_Address__City__s LIKE \'' +
                    escapedTerm +
                    '\'' +
                    ' OR Partner_Full_Address__StateCode__s LIKE \'' +
                    escapedTerm +
                    '\')'
            );
        }
    }

    /**
     * @description Check if a list is not null and not empty
     * @param items List to check
     * @return Boolean True if list is not empty
     */
    private static Boolean isNotEmpty(List<String> items) {
        return items != null && !items.isEmpty();
    }

    /**
     * @description Escape single quotes in a string
     * @param input String to escape
     * @return String Escaped string
     */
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

    /**
     * @description Get the count of partner bank records
     * @param params Filter parameters
     * @return Integer Count of partner bank records
     */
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

    /**
     * @description Claim partners
     * @param partnerIds List of partner IDs
     * @param userId User ID
     */
    @AuraEnabled
    public static void claimPartners(List<String> partnerIds, String userId) {
        // Create instance of elevated privilege helper to run as admin
        RI_PartnerClaimHelper.claimPartnersAsAdmin(partnerIds, userId);
    }
}
