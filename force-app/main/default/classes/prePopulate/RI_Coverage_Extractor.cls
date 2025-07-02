/**
 * @description This class is responsible for extracting coverage values from Salesforce objects for a given policy.
 * It queries multiple objects defined in RI_SobjectToQuotingToolCoverageRule and retrieves their coverage-related fields.
 *
 * @author Tridev Rai
 * @since 2025-05-15
 * @lastModified 2025-05-15
 */
public with sharing class RI_Coverage_Extractor {
    /**
     * @description Retrieves coverage values for a specified policy ID by querying multiple Salesforce objects.
     * The method queries objects defined in RI_SobjectToQuotingToolCoverageRule and extracts their coverage-related fields.
     * It implements query limit management to prevent hitting Salesforce governor limits.
     *
     * @param policyId The ID of the policy for which to retrieve coverage values
     * @return Map<String,String> A map where keys are field names and values are the corresponding coverage values
     * @throws Exception If there are issues querying the Salesforce objects
     */
    public static Map<String, String> getCoverageValues(Id policyId) {
        Map<String, String> coverageValues = new Map<String, String>();

        Map<String, Set<String>> sObjectNameAndRespectiveFields = RI_SobjectToQuotingToolCoverageRule.getSObjectNameAndRespectiveFields();

        Integer maxQueriesAllowed = Limits.getLimitQueries() - Limits.getQueries();
        Integer queriesUsed = 0;

        for (String sObjectName : sObjectNameAndRespectiveFields.keySet()) {
            if (queriesUsed >= maxQueriesAllowed) {
                Logger.info(
                    'Query limit approaching. Breaking out. Queries used: ' +
                        queriesUsed +
                        ' Max allowed: ' +
                        maxQueriesAllowed
                );
                Logger.saveLog();
                break;
            }

            Set<String> fields = sObjectNameAndRespectiveFields.get(sObjectName);
            Set<String> escapedFields = new Set<String>();
            for (String field : fields) {
                escapedFields.add(String.escapeSingleQuotes(field));
            }

            try {
                if (!Schema.getGlobalDescribe().containsKey(sObjectName)) {
                    continue;
                }
                String query =
                    'SELECT ' +
                    String.join(escapedFields, ',') +
                    ' FROM ' +
                    String.escapeSingleQuotes(sObjectName) +
                    ' WHERE VRNA__Policy__c = :policyId ORDER BY LastModifiedDate DESC LIMIT 1';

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
