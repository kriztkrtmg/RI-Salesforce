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

            Id assigneeId = null;
            String bulkMapKey = 'producerUserMap';

            if (RI_RecordTypeHelper.isPolicyRecord(targetRecord)) {
                VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
                // House policies have no Primary Producer; assign to the Account Manager instead.
                if (policy.VRNA__House__c == true) {
                    assigneeId = policy.VRNA__Account_Manager__c;
                    bulkMapKey = 'accountManagerUserMap';
                } else {
                    assigneeId = policy.VRNA__Primary_Producer__c;
                }
            } else if (RI_RecordTypeHelper.isAccountRecord(targetRecord)) {
                Account account = (Account) targetRecord;
                assigneeId = account.VRNA__Primary_Producer__c;
            }

            if (assigneeId == null) {
                return null;
            }

            return getUserFromBulkData(assigneeId, bulkData, bulkMapKey);
        } catch (Exception e) {
            Logger.error('Error getting primary producer assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get user from the named bulk-data map (producerUserMap or accountManagerUserMap)
     * @param userId The user ID to resolve
     * @param bulkData Pre-queried data
     * @param bulkMapKey The bulkData key of the map to look in
     * @return Resolved user ID, or null if not present
     */
    private static Id getUserFromBulkData(Id userId, Map<String, Object> bulkData, String bulkMapKey) {
        try {
            if (bulkData == null || !bulkData.containsKey(bulkMapKey)) {
                return null;
            }

            Map<Id, User> userMap = (Map<Id, User>) bulkData.get(bulkMapKey);
            if (userMap != null && userMap.containsKey(userId)) {
                return userMap.get(userId).Id;
            }

            return null;
        } catch (Exception e) {
            Logger.error('Error getting user from bulk data: ' + e.getMessage());
            return null;
        }
    }
}
