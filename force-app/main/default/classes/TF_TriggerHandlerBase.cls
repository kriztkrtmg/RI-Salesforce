/**
 * @description       : Abstract Base Trigger Handler providing common functionality
 * 						and default implementations for trigger event handlers.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-17-2025
 * @last modified by  : Ranjan Koirala
 **/

@SuppressWarnings('PMD.EmptyStatementBlock')
public abstract class TF_TriggerHandlerBase implements TF_TriggerHandlerInterface {
    /**
     * @description Set of trigger names that are bypassed.
     */
    private static Set<String> bypassedTriggers;

    /**
     * @description Gets the set of bypassed triggers.
     * @return Set of trigger names.
     */
    private static Set<String> getBypassedTriggers() {
        if (bypassedTriggers == null) {
            bypassedTriggers = new Set<String>();
        }
        return bypassedTriggers;
    }

    /**
     * @description Default no-op implementation for beforeInsert.
     * @param newRecords List of inserted records.
     */
    public virtual void beforeInsert(List<SObject> newRecords) {
    }

    /**
     * @description Default no-op implementation for beforeUpdate.
     * @param newRecords List of updated records.
     * @param oldRecordsMap Map of old records by ID.
     */
    public virtual void beforeUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap) {
    }

    /**
     * @description Default no-op implementation for beforeDelete.
     * @param oldRecords List of deleted records.
     */
    // public virtual void beforeDelete(List<SObject> oldRecords) {
    // }

    /**
     * @description Default no-op implementation for afterInsert.
     * @param newRecords List of inserted records.
     */
    public virtual void afterInsert(List<SObject> newRecords) {
    }

    /**
     * @description Default no-op implementation for afterUpdate.
     * @param newRecords List of updated records.
     * @param oldRecordsMap Map of old records by ID.
     */
    public virtual void afterUpdate(List<SObject> newRecords, Map<Id, SObject> oldRecordsMap) {
    }

    /**
     * @description Default no-op implementation for afterDelete.
     * @param oldRecords List of deleted records.
     */
    // public virtual void afterDelete(List<SObject> oldRecords) {
    // }

    /**
     * @description Default no-op implementation for afterUndelete.
     * @param restoredRecords List of restored records.
     */
    // public virtual void afterUndelete(List<SObject> restoredRecords) {
    // }

    /**
     * @description Determines whether this trigger should execute.
     * @return Boolean indicating if the trigger should run.
     */
    public virtual Boolean shouldExecute() {
        return !getBypassedTriggers().contains(getHandlerName());
    }

    /**
     * @description Bypasses a specific trigger.
     * @param handlerName Name of the trigger handler to bypass.
     */
    public static void bypass(String handlerName) {
        getBypassedTriggers().add(handlerName);
    }

    /**
     * @description Removes a specific trigger from bypass.
     * @param handlerName Name of the trigger handler to clear.
     */
    public static void clearBypass(String handlerName) {
        getBypassedTriggers().remove(handlerName);
    }

    /**
     * @description Clears all bypassed triggers.
     */
    // public static void clearAllBypasses() {
    //     getBypassedTriggers().clear();
    // }

    /**
     * @description Gets the name of the current trigger handler.
     * @return The name of the trigger handler class.
     */
    protected virtual String getHandlerName() {
        return String.valueOf(this).split(':')[0];
    }
}
