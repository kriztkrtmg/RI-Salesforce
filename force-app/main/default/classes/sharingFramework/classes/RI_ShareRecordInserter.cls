/**
 * @description Handles insertion of share records with proper error handling
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public without sharing class RI_ShareRecordInserter {
    /**
     * @description Inserts share records with error handling and logging
     * @param shares The list of share records to insert
     * @return RI_SharingResult The result of the insertion
     */
    public static RI_SharingResult insertShares(List<SObject> shares) {
        RI_SharingResult result = new RI_SharingResult();

        if (shares == null || shares.isEmpty()) {
            Logger.info('RI_ShareRecordInserter.insertShares() - No shares to insert');
            return result;
        }

        try {
            Logger.info('RI_ShareRecordInserter.insertShares() - Inserting ' + shares.size() + ' share records');
            List<Database.SaveResult> saveResults = Database.insert(shares, false);

            result = processSaveResults(saveResults, shares.size());
            Logger.info(
                'RI_ShareRecordInserter.insertShares() - Insert complete. Success: ' +
                    result.successCount +
                    ', Failed: ' +
                    result.failureCount
            );
        } catch (Exception e) {
            Logger.error(
                'RI_ShareRecordInserter.insertShares() - Exception during insert: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            result.markAsHavingErrors();
            result.errorMessage = e.getMessage();
            throw e;
        }

        return result;
    }

    /**
     * @description Processes save results and builds sharing result
     * @param saveResults The list of save results from database insert
     * @param totalCount The total count of shares attempted
     * @return RI_SharingResult The result with success and failure counts
     */
    private static RI_SharingResult processSaveResults(List<Database.SaveResult> saveResults, Integer totalCount) {
        RI_SharingResult result = new RI_SharingResult();
        result.totalCount = totalCount;

        for (Integer i = 0; i < saveResults.size(); i++) {
            Database.SaveResult saveResult = saveResults[i];
            if (saveResult.isSuccess()) {
                result.successCount++;
            } else {
                result.failureCount++;
                result.markAsHavingErrors();

                List<String> errorDetails = new List<String>();
                for (Database.Error err : saveResult.getErrors()) {
                    errorDetails.add(
                        '[' +
                            err.getStatusCode() +
                            '] ' +
                            err.getMessage() +
                            ' (Fields: ' +
                            String.join(err.getFields(), ', ') +
                            ')'
                    );
                }
                Logger.error(
                    'RI_ShareRecordInserter.processSaveResults() - Failed at index ' +
                        i +
                        '. Errors: ' +
                        String.join(errorDetails, '; ')
                );
            }
        }

        if (result.failureCount > 0) {
            Logger.warn(
                'RI_ShareRecordInserter.processSaveResults() - Insert results. Success: ' +
                    result.successCount +
                    ', Failed: ' +
                    result.failureCount
            );
        }

        return result;
    }
}
