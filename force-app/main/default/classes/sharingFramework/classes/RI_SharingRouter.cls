/**
 * @description Router class for executing sharing batches
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public with sharing class RI_SharingRouter {
    /**
     * @description Batch type constant for Account sharing batch
     */
    private static final String BATCH_TYPE_ACCOUNT = 'Account';

    /**
     * @description Batch type constant for Policy sharing batch
     */
    private static final String BATCH_TYPE_POLICY = 'Policy';

    /**
     * @description Batch type constant for IBLF sharing batch
     */
    private static final String BATCH_TYPE_IBLF = 'IBLF';

    /**
     * @description Batch type constant for Partner sharing batch
     */
    private static final String BATCH_TYPE_PARTNER = 'Partner';

    /**
     * @description Invocable method to execute all sharing batches for an agency
     * @param recordIdList The list containing the agency record ID
     */
    @InvocableMethod(label='Execute Sharing Batches')
    public static void invokeSharingBatch(List<RecordIdList> recordIdList) {
        String recordIdString = recordIdList[0].recordId;
        Id recordId = (Id) recordIdString;
        new BatchOrchestrator(recordId).execute();
    }

    /**
     * @description Invokes the Account sharing batch
     * @param recordId The agency record ID
     */
    public static void invokeAccountBatch(Id recordId) {
        new BatchInvocationOperation('invokeAccountBatch', BATCH_TYPE_ACCOUNT, recordId).execute();
    }

    /**
     * @description Invokes the Policy sharing batch
     * @param recordId The agency record ID
     */
    public static void invokePolicyBatch(Id recordId) {
        new BatchInvocationOperation('invokePolicyBatch', BATCH_TYPE_POLICY, recordId).execute();
    }

    /**
     * @description Invokes the IBLF sharing batch
     * @param recordId The agency record ID
     */
    public static void invokeIBLFBatch(Id recordId) {
        new BatchInvocationOperation('invokeIBLFBatch', BATCH_TYPE_IBLF, recordId).execute();
    }

    /**
     * @description Invokes the Partner sharing batch
     * @param recordId The agency record ID
     */
    public static void invokePartnerBatch(Id recordId) {
        new BatchInvocationOperation('invokePartnerBatch', BATCH_TYPE_PARTNER, recordId).execute();
    }

    /**
     * @description Inner class to orchestrate all batch invocations
     */
    private with sharing class BatchOrchestrator {
        private String methodName = 'invokeSharingBatch';
        private Id recordId;

        /**
         * @description Constructor for BatchOrchestrator
         * @param recordId The agency record ID
         */
        public BatchOrchestrator(Id recordId) {
            this.recordId = recordId;
        }

        /**
         * @description Executes all sharing batches
         */
        public void execute() {
            try {
                logEntry();
                invokeAllBatches();
                logSuccess();
            } catch (Exception ex) {
                logError(ex);
                Logger.saveLog();
                throw ex;
            }
        }

        /**
         * @description Invokes all sharing batches for the agency
         */
        private void invokeAllBatches() {
            invokeAccountBatch(recordId);
            invokePolicyBatch(recordId);
            invokeIBLFBatch(recordId);
            invokePartnerBatch(recordId);
        }

        /**
         * @description Logs entry for batch orchestration
         */
        private void logEntry() {
            Logger.info('RI_SharingRouter.' + methodName + '() - Starting sharing batches for Agency ID: ' + recordId);
        }

        /**
         * @description Logs success for batch orchestration
         */
        private void logSuccess() {
            Logger.info('RI_SharingRouter.' + methodName + '() - All sharing batches initiated successfully');
        }

        /**
         * @description Logs error for batch orchestration
         * @param ex The exception that occurred
         */
        private void logError(Exception ex) {
            Logger.error(
                'RI_SharingRouter.' +
                    methodName +
                    '() - Failed to invoke sharing batches. Error: ' +
                    ex.getMessage() +
                    ', Stack Trace: ' +
                    ex.getStackTraceString()
            );
        }
    }

    /**
     * @description Inner class to handle individual batch invocations
     */
    private with sharing class BatchInvocationOperation {
        private String methodName;
        private String batchType;
        private Id recordId;

        /**
         * @description Constructor for BatchInvocationOperation
         * @param methodName The name of the method
         * @param batchType The type of batch (Account, Policy, IBLF, Partner)
         * @param recordId The agency record ID
         */
        public BatchInvocationOperation(String methodName, String batchType, Id recordId) {
            this.methodName = methodName;
            this.batchType = batchType;
            this.recordId = recordId;
        }

        /**
         * @description Executes the batch invocation
         */
        public void execute() {
            try {
                logEntry();
                Id jobId = executeBatch();
                logSuccess(jobId);
            } catch (Exception ex) {
                logError(ex);
                throw ex;
            }
        }

        /**
         * @description Executes the batch job
         * @return Id The batch job ID
         */
        private Id executeBatch() {
            Database.Batchable<SObject> batchInstance = createBatchInstance();
            return Database.executeBatch(batchInstance);
        }

        /**
         * @description Creates a batch instance using the factory
         * @return Database.Batchable<SObject> The batch instance
         */
        private Database.Batchable<SObject> createBatchInstance() {
            BatchFactory factory = new BatchFactory();
            Database.Batchable<SObject> batch = factory.createBatch(batchType, recordId);
            if (batch == null) {
                throw new IllegalArgumentException('Unknown batch type: ' + batchType);
            }
            return batch;
        }

        /**
         * @description Logs entry for batch invocation
         */
        private void logEntry() {
            Logger.info(
                'RI_SharingRouter.' +
                    methodName +
                    '() - Starting ' +
                    batchType +
                    ' sharing batch for Agency ID: ' +
                    recordId
            );
        }

        /**
         * @description Logs success for batch invocation
         * @param jobId The batch job ID
         */
        private void logSuccess(Id jobId) {
            Logger.info(
                'RI_SharingRouter.' + methodName + '() - ' + batchType + ' sharing batch started. Job ID: ' + jobId
            );
        }

        /**
         * @description Logs error for batch invocation
         * @param ex The exception that occurred
         */
        private void logError(Exception ex) {
            Logger.error(
                'RI_SharingRouter.' +
                    methodName +
                    '() - Failed to start ' +
                    batchType +
                    ' sharing batch. Agency ID: ' +
                    recordId +
                    '. Error: ' +
                    ex.getMessage() +
                    ', Stack Trace: ' +
                    ex.getStackTraceString()
            );
        }
    }

    /**
     * @description Inner class factory for creating batch instances using the new sharing framework
     */
    private class BatchFactory {
        /**
         * @description Creates a batch instance based on the batch type
         * @param batchType The type of batch (Account, Policy, IBLF, Partner)
         * @param recordId The agency record ID
         * @return Database.Batchable<SObject> The batch instance, or null if type is unknown
         */
        public Database.Batchable<SObject> createBatch(String batchType, Id recordId) {
            if (batchType == BATCH_TYPE_ACCOUNT) {
                return new RI_AccountSharingBatch(recordId);
            } else if (batchType == BATCH_TYPE_POLICY) {
                return new RI_PolicySharingBatch(recordId);
            } else if (batchType == BATCH_TYPE_IBLF) {
                return new RI_IBLFSharingBatch(recordId);
            } else if (batchType == BATCH_TYPE_PARTNER) {
                return new RI_PartnerSharingBatch(recordId);
            }
            return null;
        }
    }

    /**
     * @description Inner class for invocable method parameter
     */
    public class RecordIdList {
        /**
         * @description The record ID as a string
         */
        @InvocableVariable
        public String recordId;
    }
}
