/**
 * @description Helper class to log save results for scheduler jobs
 */
public class RI_SchedulerLogHelper {
    /**
     * @description Logs the save results for a given operation
     * @param results List of Database.SaveResult objects to process
     * @param operation String describing the operation type
     */
    public void logSaveResults(List<Database.SaveResult> results, String operation) {
        List<String> errorMessages = collectErrorMessages(results, operation);

        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }
    }

    /**
     * @description Collects error messages from save results
     * @param results List of Database.SaveResult objects to process
     * @param operation String describing the operation type
     * @return List<String> containing error messages
     */
    private List<String> collectErrorMessages(List<Database.SaveResult> results, String operation) {
        List<String> errorMessages = new List<String>();

        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult result = results[i];
            if (!result.isSuccess()) {
                String errorMsg = buildErrorMessage(operation, i, result);
                errorMessages.add(errorMsg);
            }
        }
        return errorMessages;
    }

    /**
     * @description Builds an error message for a given operation
     * @param operation String describing the operation type
     * @param index Integer index of the record
     * @param result Database.SaveResult object to process
     * @return String containing the error message
     */
    private String buildErrorMessage(String operation, Integer index, Database.SaveResult result) {
        return 'Failed to ' + operation + ' record at index ' + index + '. Errors: ' + result.getErrors();
    }
}
