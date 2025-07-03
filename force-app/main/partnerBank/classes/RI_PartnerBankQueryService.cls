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
                '(Partner_Full_Address__City__s LIKE \'' +
                    escapeSingleQuotes(searchTerm) +
                    '\'' +
                    ' OR Partner_Full_Address__StateCode__s LIKE \'' +
                    escapeSingleQuotes(searchTerm) +
                    '\')'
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
     * @description Build the query for partner bank count
     * @param params Filter parameters
     * @return String Query string
     */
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
            conditions.add(
                '(Partner_Full_Address__City__s LIKE \'' +
                    escapeSingleQuotes(searchTerm) +
                    '\'' +
                    ' OR Partner_Full_Address__StateCode__s LIKE \'' +
                    escapeSingleQuotes(searchTerm) +
                    '\')'
            );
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

            // Set fields from partnerData map
            setBasicFields(newPartner, partnerData);
            setAddressFields(newPartner, partnerData);

            // Set default fields
            newPartner.Partner_Bank__c = true;
            newPartner.Claim_Status__c = 'Unclaimed';
            newPartner.Creation_Source__c = 'Partner Bank';

            insert newPartner;
            return newPartner.Id;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating partner: ' + e.getMessage());
        }
    }

    private static void setBasicFields(Partner__c partner, Map<String, Object> data) {
        Map<String, String> stringFields = new Map<String, String>{
            'Name' => 'Name',
            'Email__c' => 'Email__c',
            'Phone__c' => 'Phone__c',
            'Partner_Type__c' => 'Partner_Type__c',
            'Job_Title__c' => 'Job_Title__c',
            'Stage__c' => 'Stage__c',
            'Partner_Notes__c' => 'Partner_Notes__c',
            'Source__c' => 'Source__c',
            'Partner_Profile_Link__c' => 'Partner_Profile_Link__c'
        };

        for (String key : stringFields.keySet()) {
            if (data.containsKey(key) && data.get(key) != null) {
                partner.put(stringFields.get(key), (String) data.get(key));
            }
        }

        // Handle date field separately
        if (data.containsKey('Next_Followup_Date__c') && data.get('Next_Followup_Date__c') != null) {
            String dateString = (String) data.get('Next_Followup_Date__c');
            if (String.isNotBlank(dateString)) {
                partner.Next_Followup_Date__c = Date.valueOf(dateString);
            }
        }
    }

    private static void setAddressFields(Partner__c partner, Map<String, Object> data) {
        Map<String, String> addressFields = new Map<String, String>{
            'street' => 'Partner_Full_Address__Street__s',
            'city' => 'Partner_Full_Address__City__s',
            'state' => 'Partner_Full_Address__StateCode__s',
            'postalCode' => 'Partner_Full_Address__PostalCode__s',
            'country' => 'Partner_Full_Address__CountryCode__s'
        };

        for (String key : addressFields.keySet()) {
            if (data.containsKey(key) && data.get(key) != null) {
                partner.put(addressFields.get(key), (String) data.get(key));
            }
        }
    }

    /**
     * @description Get the count of claimed partners
     * @param userId User ID
     * @return Integer Count of claimed partners
     */
    @AuraEnabled
    public static Integer getClaimedPartnersCount(String userId) {
        if (!Schema.sObjectType.Partner__c.isAccessible()) {
            return 0;
        }
        try {
            return [
                SELECT COUNT()
                FROM Partner__c
                WHERE
                    OwnerId = :userId
                    AND Claim_Status__c = 'Claimed'
                    AND Partner_Bank__c = TRUE
                    AND Stage__c != 'Dropped'
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching claimed partners count: ' + e.getMessage());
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
        PartnerClaimHelper helper = new PartnerClaimHelper();
        helper.claimPartnersAsAdmin(partnerIds, userId);
    }

    /**
     * @description Inner class to handle operations that require elevated privileges
     * This class runs without sharing to bypass user's sharing rules and permissions
     */
    public without sharing class PartnerClaimHelper {
        /**
         * @description Claim partners with System Administrator privileges
         * @param partnerIds List of partner IDs
         * @param userId Actual user ID (not admin) to assign as owner
         */
        public void claimPartnersAsAdmin(List<String> partnerIds, String userId) {
            if (!Schema.sObjectType.Partner__c.isUpdateable()) {
                return;
            }

            try {
                // This query runs with elevated privileges, bypassing sharing rules
                List<Partner__c> partnersToUpdate = [
                    SELECT Id, Claim_Status__c, OwnerId, Last_Claimed_Date__c
                    FROM Partner__c
                    WHERE Id IN :partnerIds
                ];

                for (Partner__c partner : partnersToUpdate) {
                    partner.Claim_Status__c = 'Claimed';
                    partner.OwnerId = userId; // Use actual user ID, not admin ID
                    partner.Last_Claimed_Date__c = System.today();
                }

                // This update runs with elevated privileges
                update partnersToUpdate;
            } catch (Exception e) {
                throw new AuraHandledException('Error claiming partners: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Get the user profile name
     * @return String User profile name
     */
    @AuraEnabled
    public static String getUserProfileName() {
        return [SELECT Name FROM Profile WHERE Id = :UserInfo.getProfileId()].Name;
    }

    /**
     * @description Get partner claimable limit for a user
     * @param userId User ID
     * @return Integer Partner claimable limit
     */
    @AuraEnabled
    public static Integer getPartnerClaimableLimit(String userId) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return 0;
        }
        try {
            return (Integer) [
                SELECT Partner_Claimable_Limit__c
                FROM Account
                WHERE
                    VRNA__Producers_User_Record__c = :userId
                    AND RecordType.DeveloperName = 'Employee'
                    AND VRNA__Active_Employee__c = TRUE
                LIMIT 1
            ][0]
            .Partner_Claimable_Limit__c;
        } catch (Exception e) {
            return 0;
        }
    }
}
