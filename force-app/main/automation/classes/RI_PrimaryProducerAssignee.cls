/**
 * @description Handles Primary Producer assignee logic for task assignment
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_PrimaryProducerAssignee {
    /**
     * @description Get primary producer assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Primary producer user ID
     */
    public static Id getAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!Schema.sObjectType.User.isAccessible()) {
                return null;
            }

            Id producerId = null;

            if (RI_RecordTypeHelper.isPolicyRecord(targetRecord)) {
                VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
                producerId = policy.VRNA__Primary_Producer__c;
            } else if (RI_RecordTypeHelper.isAccountRecord(targetRecord)) {
                Account account = (Account) targetRecord;
                producerId = account.VRNA__Primary_Producer__c;
            }

            if (producerId == null) {
                return null;
            }

            return getProducerFromBulkData(producerId, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting primary producer assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get producer user from bulk data
     * @param producerId The producer ID
     * @param bulkData Pre-queried data
     * @return Producer user ID
     */
    private static Id getProducerFromBulkData(Id producerId, Map<String, Object> bulkData) {
        try {
            if (bulkData == null || !bulkData.containsKey('producerUserMap')) {
                return null;
            }

            Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
            if (producerUserMap.containsKey(producerId)) {
                return producerUserMap.get(producerId).Id;
            }

            return null;
        } catch (Exception e) {
            Logger.error('Error getting producer from bulk data: ' + e.getMessage());
            return null;
        }
    }
}
