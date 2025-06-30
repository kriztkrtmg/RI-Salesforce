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
            'Partner_Full_Address__City__s, Partner_Full_Address__PostalCode__s,Partner_Full_Address__CountryCode__s, Partner_Full_Address__Street__s, CreatedDate ' +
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
            conditions.add(
                'Partner_Full_Address__City__s LIKE \'' +
                    escapeSingleQuotes(searchTerm) +
                    '\'' +
                    ' OR Partner_Full_Address__StateCode__s LIKE \'' +
                    escapeSingleQuotes(searchTerm) +
                    '\''
            );
        }

        conditions.add('Partner_Bank__c = true');
        conditions.add('Claim_Status__c = \'Unclaimed\'');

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

        conditions.add('Partner_Bank__c = true');
        conditions.add('Claim_Status__c = \'Unclaimed\'');

        // Add WHERE clause if there are any conditions
        if (!conditions.isEmpty()) {
            query += ' WHERE ' + String.join(conditions, ' AND ');
        }

        return query;
    }

    /**
     * @description Create a new partner record
     * @param partnerData Map containing partner field values
     * @return String Partner Id if successful, error message if failed
     */
    @AuraEnabled
    public static String createPartner(Map<String, Object> partnerData) {
        try {
            if (!Schema.sObjectType.Partner__c.isCreateable()) {
                throw new AuraHandledException('You do not have permission to create Partner records');
            }

            Partner__c newPartner = new Partner__c();

            // Set required and common fields
            if (partnerData.containsKey('Name') && partnerData.get('Name') != null) {
                newPartner.Name = (String) partnerData.get('Name');
            }

            if (partnerData.containsKey('Email__c') && partnerData.get('Email__c') != null) {
                newPartner.Email__c = (String) partnerData.get('Email__c');
            }

            if (partnerData.containsKey('Phone__c') && partnerData.get('Phone__c') != null) {
                newPartner.Phone__c = (String) partnerData.get('Phone__c');
            }

            if (partnerData.containsKey('Partner_Type__c') && partnerData.get('Partner_Type__c') != null) {
                newPartner.Partner_Type__c = (String) partnerData.get('Partner_Type__c');
            }

            if (partnerData.containsKey('Company__c') && partnerData.get('Company__c') != null) {
                newPartner.Company__c = (String) partnerData.get('Company__c');
            }

            if (partnerData.containsKey('Job_Title__c') && partnerData.get('Job_Title__c') != null) {
                newPartner.Job_Title__c = (String) partnerData.get('Job_Title__c');
            }

            if (partnerData.containsKey('Stage__c') && partnerData.get('Stage__c') != null) {
                newPartner.Stage__c = (String) partnerData.get('Stage__c');
            }

            if (partnerData.containsKey('Partner_Notes__c') && partnerData.get('Partner_Notes__c') != null) {
                newPartner.Partner_Notes__c = (String) partnerData.get('Partner_Notes__c');
            }

            if (partnerData.containsKey('Partner_Source__c') && partnerData.get('Partner_Source__c') != null) {
                newPartner.Partner_Source__c = (String) partnerData.get('Partner_Source__c');
            }

            if (
                partnerData.containsKey('Partner_Profile_Link__c') && partnerData.get('Partner_Profile_Link__c') != null
            ) {
                newPartner.Partner_Profile_Link__c = (String) partnerData.get('Partner_Profile_Link__c');
            }

            if (partnerData.containsKey('Next_Followup_Date__c') && partnerData.get('Next_Followup_Date__c') != null) {
                String dateString = (String) partnerData.get('Next_Followup_Date__c');
                if (String.isNotBlank(dateString)) {
                    newPartner.Next_Followup_Date__c = Date.valueOf(dateString);
                }
            }

            // Handle address fields
            if (partnerData.containsKey('street') && partnerData.get('street') != null) {
                newPartner.Partner_Full_Address__Street__s = (String) partnerData.get('street');
            }

            if (partnerData.containsKey('city') && partnerData.get('city') != null) {
                newPartner.Partner_Full_Address__City__s = (String) partnerData.get('city');
            }

            if (partnerData.containsKey('state') && partnerData.get('state') != null) {
                newPartner.Partner_Full_Address__StateCode__s = (String) partnerData.get('state');
            }

            if (partnerData.containsKey('postalCode') && partnerData.get('postalCode') != null) {
                newPartner.Partner_Full_Address__PostalCode__s = (String) partnerData.get('postalCode');
            }

            if (partnerData.containsKey('country') && partnerData.get('country') != null) {
                newPartner.Partner_Full_Address__CountryCode__s = (String) partnerData.get('country');
            }

            newPartner.Partner_Bank__c = true;
            newPartner.Claim_Status__c = 'Unclaimed';
            newPartner.Creation_Source__c = 'Partner Bank';
            insert newPartner;
            return newPartner.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating partner: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Integer getClaimedPartnersCount(String userId) {
        if (!Schema.sObjectType.Partner__c.isAccessible()) {
            return 0;
        }
        try {
            return [
                SELECT COUNT()
                FROM Partner__c
                WHERE OwnerId = :userId AND Claim_Status__c = 'Claimed' AND Partner_Bank__c = TRUE
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching claimed partners count: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void claimPartners(List<String> partnerIds, String userId) {
        if (!Schema.sObjectType.Partner__c.isUpdateable()) {
            return;
        }

        try {
            List<Partner__c> partnersToUpdate = [
                SELECT Id, Claim_Status__c, OwnerId, Last_Claimed_Date__c
                FROM Partner__c
                WHERE Id IN :partnerIds
            ];
            for (Partner__c partner : partnersToUpdate) {
                partner.Claim_Status__c = 'Claimed';
                partner.OwnerId = userId;
                partner.Last_Claimed_Date__c = System.today();
            }
            update partnersToUpdate;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming partners: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void unClaimPartners(List<String> partnerIds) {
        if (!Schema.sObjectType.Partner__c.isUpdateable()) {
            return;
        }

        try {
            List<Partner__c> partnersToUpdate = [
                SELECT Id, Claim_Status__c, OwnerId, Stage__c
                FROM Partner__c
                WHERE Id IN :partnerIds
            ];
            for (Partner__c partner : partnersToUpdate) {
                partner.Claim_Status__c = 'Unclaimed';
                partner.OwnerId = null;
                partner.Stage__c = 'Nurturing';
            }
            update partnersToUpdate;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming partners: ' + e.getMessage());
        }
    }
}
