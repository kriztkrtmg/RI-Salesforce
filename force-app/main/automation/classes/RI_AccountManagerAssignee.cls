/**
 * @description Handles Account Manager assignee logic for task assignment
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_AccountManagerAssignee {
    /**
     * @description Get account manager assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    public static Id getAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            if (!Schema.sObjectType.User.isAccessible()) {
                return null;
            }

            Id accountManagerId = null;

            if (RI_RecordTypeHelper.isPolicyRecord(targetRecord)) {
                VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
                accountManagerId = policy.VRNA__Account_Manager__c;
            } else if (RI_RecordTypeHelper.isAccountRecord(targetRecord)) {
                Account account = (Account) targetRecord;
                // Account uses CL_Account_Manager__c field
                accountManagerId = account.CL_Account_Manager__c;
            }

            if (accountManagerId == null) {
                return null;
            }

            return getAccountManagerFromBulkData(accountManagerId, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting account manager assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get account manager user from bulk data
     * @param userId The user ID
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    private static Id getAccountManagerFromBulkData(Id userId, Map<String, Object> bulkData) {
        try {
            if (bulkData == null || !bulkData.containsKey('accountManagerUserMap')) {
                return null;
            }

            Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
            if (accountManagerUserMap.containsKey(userId)) {
                return accountManagerUserMap.get(userId).Id;
            }

            return null;
        } catch (Exception e) {
            Logger.error('Error getting account manager from bulk data: ' + e.getMessage());
            return null;
        }
    }
}
