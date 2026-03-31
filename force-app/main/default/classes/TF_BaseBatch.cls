/**
 * @description       : Abstract base class for batch jobs. Provides consistent
 *                      error logging and finish behavior across all batch implementations.
 * @author            : Renegade Engineering
 * @group             : Trigger Framework
 * @last modified on  : 03-04-2026
 * @last modified by  : Renegade Engineering
 **/

public abstract class TF_BaseBatch implements Database.Batchable<SObject>, Database.Stateful {
    /**
     * @description Logs an error with context information.
     * @param context Describes where the error occurred (e.g. 'execute chunk processing')
     * @param e The exception that occurred
     */
    protected void logError(String context, Exception e) {
        Logger.error(getClassName() + ' - ' + context + ': ' + e.getMessage());
        Logger.saveLog();
    }

    /**
     * @description Default finish behavior — logs completion. Override for custom finish logic.
     * @param bc The batch context
     */
    public virtual void finish(Database.BatchableContext bc) {
        Logger.info(getClassName() + ' completed');
        Logger.saveLog();
    }

    /**
     * @description Returns the runtime class name for logging purposes.
     * @return The class name string
     */
    protected virtual String getClassName() {
        return String.valueOf(this).substringBefore(':');
    }
}
