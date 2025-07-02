/**
 * @description Manages entity records for service requests, providing functionality to retrieve
 *              and process different Salesforce object types in a unified manner.
 *              This class handles the creation of SFEntityRecord objects that encapsulate
 *              the record data, type information, and name for service request processing.
 */
public with sharing class RI_ServiceRequestEntityManager {
    /**
     * @description Retrieves the entity record by ID, including necessary user reference fields.
     *
     *
     * @param entityId The ID of the entity to fetch
     * @return The corresponding SFEntityRecord with id, objectType, recordName, and record, or null if invalid
     * @throws Exception if the entityId is not a valid Salesforce ID
     */
    public static SFEntityRecord getEntityRecord(String entityId) {
        if (entityId == null) {
            return null;
        }

        try {
            Id recordId = Id.valueOf(entityId);
            String objectType = recordId.getSObjectType().getDescribe().getName();

            // Fetch the actual record based on object type
            SObject record = getSObjectRecord(recordId, objectType);
            String recordName = getRecordName(record, objectType);

            SFEntityRecord entity = new SFEntityRecord();
            entity.id = recordId;
            entity.objectType = objectType;
            entity.recordName = recordName;
            entity.record = record;

            return entity;
        } catch (Exception e) {
            Logger.error('Invalid entityId: ' + entityId);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Attempts to retrieve the 'Name' field value, falling back to a generic format if not available.
     *
     * @param record The SObject record to extract the name from
     * @param objectType The API name of the object type for fallback formatting
     * @return The name field value of the record, or a formatted fallback string, or empty string if error
     */
    private static String getRecordName(SObject record, String objectType) {
        try {
            if (record != null && record.get('Name') != null) {
                return (String) record.get('Name');
            }
            return objectType + ' - ' + record.Id;
        } catch (Exception e) {
            return '';
        }
    }

    /**
     * @description Fetches the SObject record based on the object type.
     *
     * @param recordId The ID of the record to fetch
     * @param objectType The API name of the object type to query
     * @return The SObject record with appropriate fields based on object type
     */
    private static SObject getSObjectRecord(Id recordId, String objectType) {
        switch on objectType {
            when 'VRNA__Policy__c' {
                return getPolicyRecord(recordId);
            }
            when 'Account' {
                return getAccountRecord(recordId);
            }
            when else {
                Logger.error('Invalid object type: ' + objectType);
                Logger.saveLog();
                return null;
            }
        }
    }

    /**
     * @description Retrieves the policy record by ID, including necessary user reference fields.
     *
     * @param policyId The ID of the policy to fetch
     * @return The corresponding VRNA__Policy__c record with all necessary fields
     */
    private static VRNA__Policy__c getPolicyRecord(Id policyId) {
        if (policyId == null) {
            return null;
        }

        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            Logger.error('User does not have read access to VRNA__Policy__c object');
            Logger.saveLog();
            return null;
        }

        try {
            return [
                SELECT
                    Id,
                    Name,
                    VRNA__Primary_Producer__c,
                    VRNA__Primary_Producer__r.IsActive,
                    VRNA__Account_Manager__c,
                    VRNA__Account_Manager__r.IsActive,
                    Customer_Service_Representative__c,
                    Customer_Service_Representative__r.IsActive
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];
        } catch (Exception e) {
            Logger.error('Error querying VRNA__Policy__c record: ' + e.getMessage());
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Retrieves the account record information by ID.
     *
     * @param accountId The ID of the account to fetch
     * @return The corresponding Account record with Id and Name fields
     */
    private static Account getAccountRecord(Id accountId) {
        if (accountId == null) {
            return null;
        }

        if (!Schema.sObjectType.Account.isAccessible()) {
            Logger.error('User does not have read access to Account object');
            Logger.saveLog();
            return null;
        }

        try {
            return [SELECT Id, Name FROM Account WHERE Id = :accountId LIMIT 1];
        } catch (Exception e) {
            Logger.error('Error querying Account record: ' + e.getMessage());
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Inner class that encapsulates entity record information for service request processing.
     *              Contains the record ID, object type, record name, and the actual SObject record.
     */
    public class SFEntityRecord {
        /** The Salesforce record ID */
        public Id id;
        /** The API name of the object type (e.g., 'Account', 'VRNA__Policy__c') */
        public String objectType;
        /** The display name of the record (typically the Name field value) */
        public String recordName;
        /** The actual SObject record with all fetched fields */
        public SObject record;
    }
}
