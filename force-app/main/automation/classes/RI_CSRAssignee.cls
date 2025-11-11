/**
 * @description Handles CSR assignee logic for task assignment
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CSRAssignee {
    /**
     * @description Get CSR assignee from bulk data
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    public static Id getAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        try {
            Id csrId = null;

            if (RI_RecordTypeHelper.isPolicyRecord(targetRecord)) {
                VRNA__Policy__c policy = (VRNA__Policy__c) targetRecord;
                csrId = policy.Customer_Service_Representative__c;
            } else if (RI_RecordTypeHelper.isAccountRecord(targetRecord)) {
                // Account records don't have a direct CSR field
                // CSR would come from related policies
                return null;
            }

            if (csrId == null) {
                return null;
            }

            return getCSRFromBulkData(csrId, bulkData);
        } catch (Exception e) {
            Logger.error('Error getting CSR assignee: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Get CSR user from bulk data
     * @param csrId The CSR ID
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    private static Id getCSRFromBulkData(Id csrId, Map<String, Object> bulkData) {
        try {
            if (bulkData == null || !bulkData.containsKey('csrUserMap')) {
                return null;
            }

            Map<Id, User> csrUserMap = (Map<Id, User>) bulkData.get('csrUserMap');
            if (csrUserMap.containsKey(csrId)) {
                return csrUserMap.get(csrId).Id;
            }

            return null;
        } catch (Exception e) {
            Logger.error('Error getting CSR from bulk data: ' + e.getMessage());
            return null;
        }
    }
}
