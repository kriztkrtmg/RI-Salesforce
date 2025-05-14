public with sharing class RI_Coverage_Extractor {

    public static Map<String,String> getCoverageValues (Id policyId){
        Map<String,String> coverageValues = new Map<String,String>();

        Map<String,Set<String>> sObjectNameAndRespectiveFields = RI_SobjectToQuotingToolCoverageRule.getSObjectNameAndRespectiveFields();

        Integer maxQueriesAllowed = Limits.getLimitQueries() - Limits.getQueries();
        Integer queriesUsed = 0;

        for (String sObjectName : sObjectNameAndRespectiveFields.keySet()) {
            if (queriesUsed >= maxQueriesAllowed) {
                Logger.info('Query limit approaching. Breaking out. Queries used: ' + queriesUsed + ' Max allowed: ' + maxQueriesAllowed);
                Logger.saveLog();
                break;
            }

            Set<String> fields = sObjectNameAndRespectiveFields.get(sObjectName);
            Set<String> escapedFields = new Set<String>();
            for(String field : fields) {
                escapedFields.add(String.escapeSingleQuotes(field));
            }

            try {
                if (!Schema.getGlobalDescribe().containsKey(sObjectName)) {
                    continue;
                }
                String query = 'SELECT ' + String.join(escapedFields, ',') + ' FROM ' + String.escapeSingleQuotes(sObjectName) +
                              ' WHERE VRNA__Policy__c = :policyId LIMIT 1';

                SObject record = Database.query(String.escapeSingleQuotes(query));

                if (record != null) {
                    // Get field-value pairs from SObject
                    Map<String, Object> fieldMap = record.getPopulatedFieldsAsMap();
                    for (String field : fieldMap.keySet()) {
                        coverageValues.put(field, String.valueOf(fieldMap.get(field)));
                    }
                }

            } catch (Exception e) {
                Logger.error('Error querying SObject: ' + sObjectName + ' => ' + e.getMessage());
                Logger.saveLog();
            }
        }
        return coverageValues;
    }
}