/**
 * @description Handles Owner assignee logic for task assignment
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_OwnerAssignee {
    /**
     * @description Get record owner
     * @param targetRecord The target record
     * @return Owner ID
     */
    public static Id getAssignee(sObject targetRecord) {
        if (targetRecord.get('OwnerId') != null) {
            return (Id) targetRecord.get('OwnerId');
        }
        return null;
    }
}
