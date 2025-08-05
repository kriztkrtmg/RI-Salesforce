/**
 * @class RI_QuickSubmissionCarrierController
 * @description Provides Lightning-compatible methods for retrieving carrier accounts
 *              based on the VRNA__Carrier_Broker_Billing_Company record type.
 *              Supports filtering by issuing carrier status and other criteria.
 *
 */
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_QuickSubmissionCarrierController {
    /**
     * @method getCarriers
     * @description Retrieves a list of carrier accounts with the VRNA__Carrier_Broker_Billing_Company record type.
     *              Filters by issuing carrier status and optionally by name search.
     *
     * @param searchTerm (String) — Optional search term to filter carriers by name
     * @param isIssuingCarrier (Boolean) — Whether to filter for issuing carriers only
     * @param limitCount (Integer) — Maximum number of records to return (default 50)
     *
     * @return List<Account> — A list of carrier account records
     *
     * @throws AuraHandledException if any exception occurs during SOQL execution
     */
    @AuraEnabled
    public static List<Account> getCarriers(String searchTerm, Boolean isIssuingCarrier, Integer limitCount) {
        try {
            if (limitCount == null || limitCount <= 0) {
                limitCount = 50;
            }
            if (!Schema.sObjectType.Account.isAccessible()) {
                throw new AuraHandledException('Permission for Account object is required');
            }

            String baseQuery = getBaseQuery();

            List<String> conditions = buildQueryConditions(searchTerm, isIssuingCarrier);
            if (!conditions.isEmpty()) {
                baseQuery += ' AND ' + String.join(conditions, ' AND ');
            }

            baseQuery += ' ORDER BY Name ASC LIMIT ' + limitCount;

            return Database.query(baseQuery);
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving carriers: ' + e.getMessage());
        }
    }

    private static String getBaseQuery() {
        return 'SELECT Id, Name, VRNA__NAIC__c, VRNA__AM_Best_Rating__c, ' +
            'VRNA__Issuing_Carrier__c, VRNA__Billing_Company__c, VRNA__MGA_Broker_Checkbox__c, ' +
            'Carrier_Short_Name__c, VRNA__D_B_A__c, Type ' +
            'FROM Account ' +
            'WHERE RecordType.DeveloperName = \'Carrier_Broker_Billing_Company\'';
    }

    private static List<String> buildQueryConditions(String searchTerm, Boolean isIssuingCarrier) {
        List<String> conditions = new List<String>();

        if (String.isNotBlank(searchTerm)) {
            String escapedSearchTerm = String.escapeSingleQuotes(searchTerm);
            conditions.add(
                '(Name LIKE \'%' +
                    escapedSearchTerm +
                    '%\' OR ' +
                    'Carrier_Short_Name__c LIKE \'%' +
                    escapedSearchTerm +
                    '%\' OR ' +
                    'VRNA__D_B_A__c LIKE \'%' +
                    escapedSearchTerm +
                    '%\')'
            );
        }

        if (isIssuingCarrier != null && isIssuingCarrier) {
            conditions.add('VRNA__Issuing_Carrier__c = true');
        }

        return conditions;
    }

    /**
     * @method getCarriersByType
     * @description Retrieves carriers filtered by specific type criteria.
     *
     * @param carrierType (String) — Type of carrier to filter by ('issuing', 'billing', 'mga', or 'all')
     * @param searchTerm (String) — Optional search term
     * @param limitCount (Integer) — Maximum number of records to return
     *
     * @return List<Account> — A list of filtered carrier account records
     */
    @AuraEnabled
    public static List<Account> getCarriersByType(String carrierType, String searchTerm, Integer limitCount) {
        try {
            if (limitCount == null || limitCount <= 0) {
                limitCount = 50;
            }
            if (!Schema.sObjectType.Account.isAccessible()) {
                throw new AuraHandledException('Permission for Account object is required');
            }

            String baseQuery = getBaseQuery();

            List<String> conditions = buildQueryConditionsForCarriersByType(carrierType, searchTerm);

            if (!conditions.isEmpty()) {
                baseQuery += ' AND ' + String.join(conditions, ' AND ');
            }

            baseQuery += ' ORDER BY Name ASC LIMIT ' + limitCount;

            return Database.query(baseQuery);
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving carriers by type: ' + e.getMessage());
        }
    }

    private static List<String> buildQueryConditionsForCarriersByType(String carrierType, String searchTerm) {
        List<String> conditions = new List<String>();

        if (String.isNotBlank(carrierType)) {
            if (carrierType.toLowerCase() == 'issuing') {
                conditions.add('VRNA__Issuing_Carrier__c = true');
            } else if (carrierType.toLowerCase() == 'billing') {
                conditions.add('VRNA__Billing_Company__c = true');
            } else if (carrierType.toLowerCase() == 'mga') {
                conditions.add('VRNA__MGA_Broker_Checkbox__c = true');
            } else {
                conditions.add('VRNA__Issuing_Carrier__c = true');
            }
        }

        if (String.isNotBlank(searchTerm)) {
            String escapedSearchTerm = String.escapeSingleQuotes(searchTerm);
            conditions.add(
                '(Name LIKE \'%' +
                    escapedSearchTerm +
                    '%\' OR ' +
                    'Carrier_Short_Name__c LIKE \'%' +
                    escapedSearchTerm +
                    '%\' OR ' +
                    'VRNA__D_B_A__c LIKE \'%' +
                    escapedSearchTerm +
                    '%\')'
            );
        }

        return conditions;
    }

    /**
     * @method getCarrierById
     * @description Retrieves a specific carrier account by ID.
     *
     * @param carrierId (String) — The ID of the carrier account to retrieve
     *
     * @return Account — The carrier account record or null if not found
     */
    @AuraEnabled
    public static Account getCarrierById(String carrierId) {
        try {
            if (String.isBlank(carrierId)) {
                throw new AuraHandledException('Carrier ID is required');
            }
            if (!Schema.sObjectType.Account.isAccessible()) {
                throw new AuraHandledException('Permission for Account object is required');
            }

            List<Account> carriers = [
                SELECT
                    Id,
                    Name,
                    VRNA__NAIC__c,
                    VRNA__AM_Best_Rating__c,
                    VRNA__Issuing_Carrier__c,
                    VRNA__Billing_Company__c,
                    VRNA__MGA_Broker_Checkbox__c,
                    Carrier_Short_Name__c,
                    VRNA__D_B_A__c,
                    Type,
                    BillingAddress,
                    ShippingAddress,
                    Phone,
                    Website
                FROM Account
                WHERE Id = :carrierId AND RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
                LIMIT 1
            ];

            return carriers.isEmpty() ? null : carriers[0];
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving carrier by ID: ' + e.getMessage());
        }
    }

    /**
     * @method getCarrierOptions
     * @description Returns a formatted list of carrier options for dropdown components.
     *
     * @param carrierType (String) — Type of carrier to filter by
     * @param searchTerm (String) — Optional search term
     * @param limitCount (Integer) — Maximum number of records to return
     *
     * @return List<Map<String, Object>> — List of carrier options with label and value
     */
    @AuraEnabled
    public static List<Map<String, Object>> getCarrierOptions(
        String carrierType,
        String searchTerm,
        Integer limitCount
    ) {
        try {
            List<Account> carriers = getCarriersByType(carrierType, searchTerm, limitCount);
            List<Map<String, Object>> options = new List<Map<String, Object>>();

            for (Account carrier : carriers) {
                Map<String, Object> option = new Map<String, Object>();
                option.put('label', carrier.Name);
                option.put('value', carrier.Id);
                option.put('naic', carrier.VRNA__NAIC__c);
                option.put('amBestRating', carrier.VRNA__AM_Best_Rating__c);
                option.put('shortName', carrier.Carrier_Short_Name__c);
                option.put('dba', carrier.VRNA__D_B_A__c);
                options.add(option);
            }

            return options;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving carrier options: ' + e.getMessage());
        }
    }
}
