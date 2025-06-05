/**
 * @class RI_VoiceAICallQueueFinalizer
 * @implements System.Finalizer
 * @description
 * Implements the Finalizer interface to perform post-processing actions after
 * the completion of the RI_VoiceAICallQueueProcessor Queueable job.
 *
 * This class logs the success or failure status of the queueable job and persists the logs.
 *
 * @notes
 * - On success, logs an informational message.
 * - On failure, logs the error message along with exception details.
 * - Calls Logger.saveLog() to persist the accumulated log entries.
 *
 * @author Ranjan
 */
public class RI_VoiceAICallQueueFinalizer implements System.Finalizer {
    /**
     * @method execute
     * @description Executes after the associated queueable job finishes.
     * Logs success or failure and saves the logs using Logger.
     * @param context FinalizerContext passed by the system.
     */
    public void execute(System.FinalizerContext context) {
        if (context.getResult() == System.ParentJobResult.SUCCESS) {
            Logger.info('Queue job finished successfully.');
        } else {
            Exception ex = context.getException();
            Logger.error('Queue job failed: ' + ex.getMessage());
        }
        Logger.saveLog();
    }
}
