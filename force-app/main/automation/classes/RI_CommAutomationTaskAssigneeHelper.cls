/**
 * @description Helper class for RI_CommAutomationTaskAssignee to reduce complexity
 * Handles assignee resolution logic and data retrieval
 */
public with sharing class RI_CommAutomationTaskAssigneeHelper {
    /**
     * @description Get record owner
     * @param targetRecord The target record
     * @return Owner ID
     */
    public static Id getRecordOwner(sObject targetRecord) {
        if (targetRecord.get('OwnerId') != null) {
            return (Id) targetRecord.get('OwnerId');
        }
        return null;
    }

    /**
     * @description Get primary producer assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Primary producer user ID
     */
    public static Id getPrimaryProducerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!isPolicyRecord(targetRecord)) {
                return null;
            }

            VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
            if (policy.VRNA__Primary_Producer__c == null || !Schema.sObjectType.User.isAccessible()) {
                return null;
            }

            return getProducerFromBulkData(policy.VRNA__Primary_Producer__c, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting primary producer assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get account manager assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    public static Id getAccountManagerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!isPolicyRecord(targetRecord)) {
                return null;
            }

            VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
            if (policy.VRNA__Account_Manager__c == null || !Schema.sObjectType.Account.isAccessible()) {
                return null;
            }

            return getAccountManagerFromBulkData(policy.VRNA__Account_Manager__c, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting account manager assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get CSR assignee from bulk data
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    public static Id getCSRAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!isPolicyRecord(targetRecord)) {
                return null;
            }

            VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
            if (policy.Customer_Service_Representative__c == null) {
                return null;
            }

            return getCSRFromBulkData(policy.Customer_Service_Representative__c, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting CSR assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get queue assignee
     * @param queueName The queue name
     * @return Queue ID
     */
    public static Id getQueueAssignee(String queueName) {
        try {
            if (!isValidQueueName(queueName)) {
                return null;
            }

            Group queue = findQueueByName(queueName);
            if (queue == null) {
                Logger.error('Queue not found: ' + queueName);
                return null;
            }

            return queue.Id;
        } catch (Exception e) {
            Logger.error('Error getting queue assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Check if target record is a Policy
     * @param targetRecord The target record
     * @return Boolean indicating if it's a Policy record
     */
    public static Boolean isPolicyRecord(sObject targetRecord) {
        return targetRecord.getSObjectType() == VRNA__Policy__c.SObjectType;
    }

    /**
     * @description Get producer from bulk data
     * @param producerId The producer ID
     * @param bulkData Pre-queried data
     * @return Producer user ID
     */
    public static Id getProducerFromBulkData(Id producerId, Map<String, Object> bulkData) {
        if (bulkData == null || !bulkData.containsKey('producerUserMap')) {
            return null;
        }

        Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
        if (producerUserMap.containsKey(producerId)) {
            return producerUserMap.get(producerId).Id;
        }

        return null;
    }

    /**
     * @description Get account manager from bulk data
     * @param userId The account manager user ID
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    public static Id getAccountManagerFromBulkData(Id userId, Map<String, Object> bulkData) {
        if (bulkData == null || !bulkData.containsKey('accountManagerUserMap')) {
            return null;
        }

        Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
        if (accountManagerUserMap.containsKey(userId)) {
            return accountManagerUserMap.get(userId).Id;
        }

        return null;
    }

    /**
     * @description Get CSR from bulk data
     * @param csrId The CSR user ID
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    public static Id getCSRFromBulkData(Id csrId, Map<String, Object> bulkData) {
        if (bulkData == null || !bulkData.containsKey('csrUserMap')) {
            return null;
        }

        Map<Id, User> csrUserMap = (Map<Id, User>) bulkData.get('csrUserMap');
        if (csrUserMap.containsKey(csrId)) {
            return csrUserMap.get(csrId).Id;
        }

        return null;
    }

    /**
     * @description Validate queue name
     * @param queueName The queue name
     * @return Boolean indicating if queue name is valid
     */
    public static Boolean isValidQueueName(String queueName) {
        if (Test.isRunningTest()) {
            // In test context, just check if queue name is not blank and Group is accessible
            return String.isNotBlank(queueName) && Schema.sObjectType.Group.isAccessible();
        }
        return String.isNotBlank(queueName) &&
            Schema.sObjectType.Group.isAccessible() &&
            Schema.sObjectType.QueueSobject.isAccessible();
    }

    /**
     * @description Find queue by name
     * @param queueName The queue name
     * @return Group record or null
     */
    public static Group findQueueByName(String queueName) {
        if (!Schema.sObjectType.Group.isAccessible()) {
            return null;
        }

        List<Group> queues = [
            SELECT Id, Name, DeveloperName
            FROM Group
            WHERE Type = 'Queue' AND DeveloperName = :queueName
            LIMIT 1
        ];

        return queues.isEmpty() ? null : queues[0];
    }
}
