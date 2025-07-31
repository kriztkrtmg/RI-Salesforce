/**
 * @description       : Cache for RecordType records based on SObject type
 * @author            : Ranjan Koirala
 * @group             : Utility Classes
 * @last modified on  : 07-17-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class UTILS_RecordTypeCache {
    private static Map<String, Map<Id, RecordType>> recordTypeMapById = new Map<String, Map<Id, RecordType>>();
    private static Map<String, Map<String, Id>> recordTypeMapByDevName = new Map<String, Map<String, Id>>();

    /**
     * @description Get Map<Id, RecordType> for a given SObject type
     * @param sObjectType The SObject type to get the RecordType for
     * @return Map<Id, RecordType> The Map of RecordType IDs by DeveloperName
     */
    public static Map<Id, RecordType> getRecordTypesById(String sObjectType) {
        // If the record type map is not cached, load the record types
        if (!recordTypeMapById.containsKey(sObjectType)) {
            loadRecordTypes(sObjectType);
        }
        return recordTypeMapById.get(sObjectType);
    }

    /**
     * @description Get Map<DeveloperName, Id> for a given SObject type
     * @param sObjectType The SObject type to get the RecordType for
     * @return Map<String, Id> The Map of RecordType IDs by DeveloperName
     */
    public static Map<String, Id> getRecordTypeIdsByDeveloperName(String sObjectType) {
        // If the record type map is not cached, load the record types
        if (!recordTypeMapByDevName.containsKey(sObjectType)) {
            loadRecordTypes(sObjectType);
        }
        return recordTypeMapByDevName.get(sObjectType);
    }

    /**
     * @description Get RecordType Id by DeveloperName for a given SObject type
     * @param sObjectType The SObject type to get the RecordType for
     * @param developerName The DeveloperName of the RecordType to get
     * @return Id The ID of the RecordType
     */
    public static Id getRecordTypeId(String sObjectType, String developerName) {
        return getRecordTypeIdsByDeveloperName(sObjectType).get(developerName);
    }

    /**
     * @description Internal method to load and cache RecordTypes for a given SObject type
     * @param sObjectType The SObject type to load the RecordTypes for
     */
    private static void loadRecordTypes(String sObjectType) {
        // Initialize maps
        Map<Id, RecordType> idMap = new Map<Id, RecordType>();
        Map<String, Id> devNameMap = new Map<String, Id>();

        // Try schema describe first for common objects
        Schema.SObjectType sType = getSObjectType(sObjectType);
        if (sType != null) {
            // Use schema describe for common objects (fastest)
            Map<String, Schema.RecordTypeInfo> recordTypeInfos = sType.getDescribe()
                .getRecordTypeInfosByDeveloperName();

            // Populate maps - only active record types
            for (String devName : recordTypeInfos.keySet()) {
                Schema.RecordTypeInfo rti = recordTypeInfos.get(devName);

                // Only include active record types
                if (rti.isActive()) {
                    Id recordTypeId = rti.getRecordTypeId();

                    // Create a RecordType object with available information
                    RecordType rt = new RecordType(Id = recordTypeId, Name = rti.getName(), DeveloperName = devName);

                    idMap.put(recordTypeId, rt);
                    devNameMap.put(devName, recordTypeId);
                }
            }
        } else {
            // Fallback to SOQL for custom objects (more efficient than global describe)
            if (Schema.sObjectType.RecordType.isAccessible()) {
                for (RecordType rt : [
                    SELECT Id, Name, DeveloperName
                    FROM RecordType
                    WHERE SObjectType = :sObjectType AND IsActive = TRUE
                ]) {
                    idMap.put(rt.Id, rt);
                    devNameMap.put(rt.DeveloperName, rt.Id);
                }
            }
        }

        // Cache the record types
        recordTypeMapById.put(sObjectType, idMap);
        recordTypeMapByDevName.put(sObjectType, devNameMap);
    }

    /**
     * @description Helper method to get SObjectType without using expensive global describe
     * @param sObjectType The SObject type name
     * @return Schema.SObjectType The SObject type, or null if not found
     */
    private static Schema.SObjectType getSObjectType(String sObjectType) {
        // Use a switch statement for common objects to avoid global describe
        switch on sObjectType {
            when 'Account' {
                return Schema.Account.SObjectType;
            }
            when 'Task' {
                return Schema.Task.SObjectType;
            }
            when 'VRNA__Policy__c' {
                return Schema.VRNA__Policy__c.SObjectType;
            }
            when else {
                // For custom objects, use SOQL instead of expensive global describe
                return null; // Will trigger SOQL fallback
            }
        }
    }
}
