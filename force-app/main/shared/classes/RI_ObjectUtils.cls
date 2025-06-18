/**
 * @description       : Utility class for object-related operations including record type management
 * @author            : Sandeep
 * @group             : Object Utilities
 * @last modified on  : 2025-01-27
 * @last modified by  : Sandeep
 **/
public with sharing class RI_ObjectUtils {
    /**
     * @description Retrieves all record type developer names for a given SObject type using schema cache
     * @param sObjectType The API name of the sObject (e.g., 'Account', 'VRNA__Policy__c')
     * @return Map<Id, String> Map of record type IDs to developer names for all record types
     * @example
     * Map<Id, String> allDevNames = RI_ObjectUtils.getAllRecordTypeDeveloperNames('VRNA__Policy__c');
     *
     * @note This uses schema describe calls, which are governor-limited. Cache if needed.
     */
    @AuraEnabled(cacheable=true)
    public static Map<Id, String> getAllRecordTypeDeveloperNames(String sObjectType) {
        Map<Id, String> recordTypeDeveloperNames = new Map<Id, String>();

        try {
            // Get the global map of all sObjects
            Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();

            // Validate the provided sObjectType
            if (!globalDescribe.containsKey(sObjectType)) {
                Logger.error('getAllRecordTypeDeveloperNames: sObject type not found: ' + sObjectType);
                Logger.saveLog();
                return recordTypeDeveloperNames;
            }

            // Get all record type infos by ID using schema cache
            Map<Id, Schema.RecordTypeInfo> recordTypeInfosById = globalDescribe.get(sObjectType)
                .getDescribe()
                .getRecordTypeInfosById();

            // Build the result map for all record types
            for (Id recordTypeId : recordTypeInfosById.keySet()) {
                Schema.RecordTypeInfo recordTypeInfo = recordTypeInfosById.get(recordTypeId);
                if (recordTypeInfo != null && recordTypeInfo.isActive()) {
                    recordTypeDeveloperNames.put(recordTypeId, recordTypeInfo.getDeveloperName());
                }
            }
        } catch (Exception e) {
            Logger.error(
                'getAllRecordTypeDeveloperNames: Error retrieving record type information: ' + e.getMessage(),
                e
            );
            Logger.saveLog();
        }

        return recordTypeDeveloperNames;
    }
}
