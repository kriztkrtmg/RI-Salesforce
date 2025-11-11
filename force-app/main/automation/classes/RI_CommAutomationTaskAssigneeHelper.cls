/**
 * @description Helper class for RI_CommAutomationTaskAssignee to reduce complexity
 * Delegates assignee resolution logic to specialized classes
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationTaskAssigneeHelper {
    /**
     * @description Get record owner
     * @param targetRecord The target record
     * @return Owner ID
     */
    public static Id getRecordOwner(sObject targetRecord) {
        return RI_OwnerAssignee.getAssignee(targetRecord);
    }

    /**
     * @description Get primary producer assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Primary producer user ID
     */
    public static Id getPrimaryProducerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        return RI_PrimaryProducerAssignee.getAssignee(targetRecord, bulkData);
    }

    /**
     * @description Get account manager assignee
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return Account manager user ID
     */
    public static Id getAccountManagerAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        return RI_AccountManagerAssignee.getAssignee(targetRecord, bulkData);
    }

    /**
     * @description Get CSR assignee from bulk data
     * @param targetRecord The target record
     * @param bulkData Pre-queried data
     * @return CSR user ID
     */
    public static Id getCSRAssignee(sObject targetRecord, Map<String, Object> bulkData) {
        return RI_CSRAssignee.getAssignee(targetRecord, bulkData);
    }

    /**
     * @description Get queue assignee
     * @param queueName The queue name
     * @return Queue ID
     */
    public static Id getQueueAssignee(String queueName) {
        return RI_QueueAssignee.getAssignee(queueName);
    }

    /**
     * @description Check if target record is a Policy
     * @param targetRecord The target record
     * @return Boolean indicating if it's a Policy record
     */
    public static Boolean isPolicyRecord(sObject targetRecord) {
        return RI_RecordTypeHelper.isPolicyRecord(targetRecord);
    }

    /**
     * @description Check if target record is an Account
     * @param targetRecord The target record
     * @return Boolean indicating if it's an Account record
     */
    public static Boolean isAccountRecord(sObject targetRecord) {
        return RI_RecordTypeHelper.isAccountRecord(targetRecord);
    }
}
