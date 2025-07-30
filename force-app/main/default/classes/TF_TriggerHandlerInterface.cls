/**
 * @description       : Interface for handling Salesforce trigger events.
 * 						Defines a contract for implementing trigger logic
 * 						in an organized and scalable way.
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 07-17-2025
 * @last modified by  : Ranjan Koirala
 **/

public interface TF_TriggerHandlerInterface {
    /**
     * @description Handles operations before inserting new records.
     * @param newRecords List of records that are about to be inserted.
     */
    void beforeInsert(List<SObject> newRecords);

    /**
     * @description Handles operations before updating existing records.
     * @param newRecords List of updated records.
     * @param oldRecordsMap Map of records before update, keyed by their IDs.
     */
    void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap);

    /**
     * @description Handles operations before deleting records.
     * @param oldRecords List of records that are about to be deleted.
     */
    // void beforeDelete(List<SObject> oldRecords);

    /**
     * @description Handles operations after records have been inserted.
     * @param newRecords List of records that have been inserted.
     */
    void afterInsert(List<SObject> newRecords);

    /**
     * @description Handles operations after records have been updated.
     * @param newRecords List of updated records.
     * @param oldRecordsMap Map of records before update, keyed by their IDs.
     */
    void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap);

    /**
     * @description Handles operations after records have been deleted.
     * @param oldRecords List of records that were deleted.
     */
    // void afterDelete(List<SObject> oldRecords);

    /**
     * @description Handles operations after records have been undeleted.
     * @param restoredRecords List of records that have been restored from the Recycle Bin.
     */
    // void afterUndelete(List<SObject> restoredRecords);

    /**
     * @description Determines whether the trigger logic should execute.
     * @return Boolean value indicating whether the trigger should run.
     */
    Boolean shouldExecute();
}
