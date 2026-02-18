/**
 * @description Invocable method to invoke sharing batches
 */
public with sharing class RI_Router_AMSharing {
    /**
     * @description Invocable method to invoke sharing batches
     * @param recordIdList The list of record IDs
     */
    @InvocableMethod(label='Execute Sharing Batches')
    public static void invokeSharingBatch(List<RecordIdList> recordIdList) {
        try {
            String recordIdString = recordIdList[0].recordId;
            Id recordId = (Id) recordIdString;
            Logger.info(
                'RI_Router_AMSharing.invokeSharingBatch() - Starting sharing batches for Agency ID: ' + recordId
            );

            invokeAccountBatch(recordId);
            invokePolicyBatch(recordId);
            invokeIBLFBatch(recordId);
            invokePartnerBatch(recordId);

            Logger.info('RI_Router_AMSharing.invokeSharingBatch() - All sharing batches initiated successfully');
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                'RI_Router_AMSharing.invokeSharingBatch() - Failed to invoke sharing batches. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Invocable method to invoke account sharing batch
     * @param recordId The record ID
     */
    public static void invokeAccountBatch(Id recordId) {
        try {
            Logger.info(
                'RI_Router_AMSharing.invokeAccountBatch() - Starting Account sharing batch for Agency ID: ' + recordId
            );
            RI_Account_AMSharing batchInstance = new RI_Account_AMSharing(recordId);
            Id jobId = Database.executeBatch(batchInstance);
            Logger.info('RI_Router_AMSharing.invokeAccountBatch() - Account sharing batch started. Job ID: ' + jobId);
        } catch (Exception e) {
            Logger.error(
                'RI_Router_AMSharing.invokeAccountBatch() - Failed to start Account sharing batch. Agency ID: ' +
                    recordId +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Invocable method to invoke policy sharing batch
     * @param recordId The record ID
     */
    public static void invokePolicyBatch(Id recordId) {
        try {
            Logger.info(
                'RI_Router_AMSharing.invokePolicyBatch() - Starting Policy sharing batch for Agency ID: ' + recordId
            );
            RI_Policy_AMSharing batchInstance = new RI_Policy_AMSharing(recordId);
            Id jobId = Database.executeBatch(batchInstance);
            Logger.info('RI_Router_AMSharing.invokePolicyBatch() - Policy sharing batch started. Job ID: ' + jobId);
        } catch (Exception e) {
            Logger.error(
                'RI_Router_AMSharing.invokePolicyBatch() - Failed to start Policy sharing batch. Agency ID: ' +
                    recordId +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Invocable method to invoke IBLF sharing batch
     * @param recordId The record ID
     */
    public static void invokeIBLFBatch(Id recordId) {
        try {
            Logger.info(
                'RI_Router_AMSharing.invokeIBLFBatch() - Starting IBLF sharing batch for Agency ID: ' + recordId
            );
            RI_IBLF_AMSharing batchInstance = new RI_IBLF_AMSharing(recordId);
            Id jobId = Database.executeBatch(batchInstance);
            Logger.info('RI_Router_AMSharing.invokeIBLFBatch() - IBLF sharing batch started. Job ID: ' + jobId);
        } catch (Exception e) {
            Logger.error(
                'RI_Router_AMSharing.invokeIBLFBatch() - Failed to start IBLF sharing batch. Agency ID: ' +
                    recordId +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Invocable method to invoke partner sharing batch
     * @param recordId The record ID
     */
    public static void invokePartnerBatch(Id recordId) {
        try {
            Logger.info(
                'RI_Router_AMSharing.invokePartnerBatch() - Starting Partner sharing batch for Agency ID: ' + recordId
            );
            RI_Partner_AMSharing batchInstance = new RI_Partner_AMSharing(recordId);
            Id jobId = Database.executeBatch(batchInstance);
            Logger.info('RI_Router_AMSharing.invokePartnerBatch() - Partner sharing batch started. Job ID: ' + jobId);
        } catch (Exception e) {
            Logger.error(
                'RI_Router_AMSharing.invokePartnerBatch() - Failed to start Partner sharing batch. Agency ID: ' +
                    recordId +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Inner class to hold the record ID
     */
    public class RecordIdList {
        /**
         * @description The record ID
         */
        @InvocableVariable
        public String recordId;
    }
}
