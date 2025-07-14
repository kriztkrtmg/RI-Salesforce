/**
 * @description       : Cache for RecordType records based on SObject type
 * @author            : Ranjan Koirala
 * @group             : Utility Classes
 * @last modified on  : 07-14-2025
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
        Map<Id, RecordType> idMap = new Map<Id, RecordType>();
        Map<String, Id> devNameMap = new Map<String, Id>();

        if (Schema.sObjectType.RecordType.isAccessible()) {
            for (RecordType rt : [
                SELECT Id, Name, DeveloperName
                FROM RecordType
                WHERE SObjectType = :sObjectType
            ]) {
                idMap.put(rt.Id, rt);
                devNameMap.put(rt.DeveloperName, rt.Id);
            }
        }

        recordTypeMapById.put(sObjectType, idMap);
        recordTypeMapByDevName.put(sObjectType, devNameMap);
    }
}
