public with sharing class RI_RNQ_QueryHelper {

    @AuraEnabled(cacheable = true)
    public static String getCarrierAttributeBaseQuery() {
        return 'SELECT Carrier__c, Carrier__r.Commission_Percentage__c, Rating__c, Additional_Qualifier_c__c, Appointed_LOBs__c, Rater_Available__c, State__c, Quoting_Carrier_Code__c' +
                ' FROM Carrier_Attribute__c WHERE ';
    }

    @AuraEnabled
    public static List<Carrier_Attribute__c> fetchCarrierAttributes(RI_RNQ_CarrierAttributeDto filter, String query)
    {
        if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
        }
        if (filter != null && String.isNotBlank(query)) {
            query = query +  getFilterClauses(filter);
        }
        
        List<Carrier_Attribute__c> results = Database.query(query);
        return (List<Carrier_Attribute__c>) Security.stripInaccessible(AccessType.READABLE, results).getRecords();
    }

    private static String getFilterClauses(RI_RNQ_CarrierAttributeDto filter) {
        List<String> clauses = new List<String>();

        if (String.isNotBlank(filter.stateCode)) {
            clauses.add('State__c = \'' + String.escapeSingleQuotes(filter.stateCode) + '\'');
        }

        if (String.isNotBlank(filter.policyType)) {
            clauses.add('Appointed_LOBs__c = \'' + String.escapeSingleQuotes(filter.policyType) + '\'');
        }

        if (filter.carrierCodes != null && !filter.carrierCodes.isEmpty()) {
            List<String> escapedCodes = new List<String>();
            for (String code : filter.carrierCodes) {
                escapedCodes.add('\'' + String.escapeSingleQuotes(code) + '\'');
            }
            clauses.add('Quoting_Carrier_Code__c IN (' + String.join(escapedCodes, ',') + ')');
        }

        if (String.isNotBlank(filter.policyDepartment)) {
            clauses.add('Additional_Qualifier_c__c LIKE \'%' + String.escapeSingleQuotes(filter.policyDepartment) + '%\'');
        }

        if (filter.raterAvailable != null) {
            clauses.add('Rater_Available__c = ' + String.valueOf(filter.raterAvailable));
        }        

        return String.join(clauses, ' AND ');
    }

    public static String getFirstHeaderLabel(String lineOfBusiness) {
        Question_Display_Screen__mdt qds = [
            SELECT Label, Lob__c, Priority__c
            FROM Question_Display_Screen__mdt
            WHERE Lob__c = :lineOfBusiness
            ORDER BY Priority__c
            LIMIT 1];
        return qds.Label;
    }

}