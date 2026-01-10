/**
 * @description       : Concrete Implementation for Change Request Endorsement Trigger Handler.
 *                      Handles trigger events and validation logic specific to the VRNA__Change_Request_Endorsement__c object.
 * @author            : Auto-generated
 * @group             : Trigger Framework
 * @last modified on  : 01-08-2026
 * @last modified by  : Ranjan Koirala
 **/

public with sharing class TF_ChangeRequestTriggerHandler extends TF_TriggerHandlerBase {
    /**
     * @description Handles post-insert logic for Change Request Endorsements.
     * Updates Policy records with latest cancellation reason and handles application updates.
     * @param newRecords List of newly inserted Change Request Endorsement records.
     */
    public override void afterInsert(List<SObject> newRecords) {
        try {
            RI_ChangeRequestEndorsement.handleAfterInsert((List<VRNA__Change_Request_Endorsement__c>) newRecords);
        } catch (Exception e) {
            Logger.error(
                'Error in TF_ChangeRequestTriggerHandler.afterInsert: ' +
                    e.getMessage() +
                    ' | Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Handles post-update logic for Change Request Endorsements.
     * Updates Policy records with latest cancellation reason and handles application updates.
     * @param newRecords List of updated Change Request Endorsement records.
     * @param oldRecordsMap Map of old Change Request Endorsement records by ID.
     */
    public override void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap) {
        try {
            RI_ChangeRequestEndorsement.handleAfterUpdate(
                (List<VRNA__Change_Request_Endorsement__c>) newRecords,
                (Map<Id, VRNA__Change_Request_Endorsement__c>) oldRecordsMap
            );
        } catch (Exception e) {
            Logger.error(
                'Error in TF_ChangeRequestTriggerHandler.afterUpdate: ' +
                    e.getMessage() +
                    ' | Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Handles post-delete logic for Change Request Endorsements.
     * Updates Policy records with latest cancellation reason.
     * @param oldRecords List of deleted Change Request Endorsement records.
     */
    public override void afterDelete(List<SObject> oldRecords) {
        try {
            RI_ChangeRequestEndorsement.handleAfterDelete((List<VRNA__Change_Request_Endorsement__c>) oldRecords);
        } catch (Exception e) {
            Logger.error(
                'Error in TF_ChangeRequestTriggerHandler.afterDelete: ' +
                    e.getMessage() +
                    ' | Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }
}
