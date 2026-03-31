/**
 * @name        RI_CallLog
 * @description Apex handler class to manage Call_Log__c trigger events using a strategy pattern.
 *              This class routes logic to appropriate internal handlers for each trigger context
 *              (AFTER_INSERT and AFTER_UPDATE).
 *
 *              Responsibilities:
 *                - AFTER_INSERT: Creates Call_Log_Junction__c and Event records from Call_Log__c entries.
 *                - AFTER_UPDATE: Updates the associated Policy record's outcome if call status changes to "Answered - ...".
 *
 */
public with sharing class RI_CallLog {
    /**
     * @description Interface for handling specific trigger contexts.
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger event.
         *
         * @param oldList  List of old Call_Log__c records before the DML operation (null for insert).
         * @param newList  List of new Call_Log__c records after the DML operation.
         */
        void handle(List<Call_Log__c> oldList, List<Call_Log__c> newList);
    }

    /**
     * @description Map linking trigger events to their corresponding handler classes.
     */
    private static final Map<String, Type> HANDLER_MAP = new Map<String, Type>{
        'AFTER_INSERT' => AfterInsert.class,
        'AFTER_UPDATE' => AfterUpdate.class
    };

    /**
     * @description Main entry point to route logic based on trigger context.
     *
     * @param oldList  List of old Call_Log__c records before the DML operation (null for insert).
     * @param newList  List of new Call_Log__c records after the DML operation.
     */
    public static void execute(List<Call_Log__c> oldList, List<Call_Log__c> newList) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (HANDLER_MAP.containsKey(key)) {
            HandleTrigger handler = (HandleTrigger) HANDLER_MAP.get(key).newInstance();
            handler.handle(oldList, newList);
        }
    }

    /**
     * @description Handler for AFTER INSERT trigger event.
     * Creates junction and Event records from inserted Call Logs.
     */
    public with sharing class AfterInsert implements HandleTrigger {
        /**
         * @description Handles the trigger event.
         *
         * @param oldList  List of old Call_Log__c records before the DML operation (null for insert).
         * @param newList  List of new Call_Log__c records after the DML operation.
         */
        public void handle(List<Call_Log__c> oldList, List<Call_Log__c> newList) {
            RI_CallLogJunctionHelper.createCallLogJunctionAndEvents(newList);
        }
    }

    /**
     * @description Handler for AFTER UPDATE trigger event.
     * Updates associated Policy records if Call_Log status changes to "Answered - ...".
     */
    public with sharing class AfterUpdate implements HandleTrigger {
        /**
         * @description Handles the trigger event.
         *
         * @param oldList  List of old Call_Log__c records before the DML operation (null for insert).
         * @param newList  List of new Call_Log__c records after the DML operation.
         */
        public void handle(List<Call_Log__c> oldList, List<Call_Log__c> newList) {
            updatePolicyCallLogOutcomes(newList, oldList);

            List<Call_Log__c> callLogsToProcess = new List<Call_Log__c>();
            for (Call_Log__c callLog : newList) {
                Integer roundedHourDifference = Math.round(
                    (callLog.LastModifiedDate.getTime() - callLog.CreatedDate.getTime()) / (1000 * 60 * 60)
                );

                if (
                    callLog.Is_Communication_Triggered__c == false &&
                    callLog.Email_Subject__c != null &&
                    callLog.Email_Body__c != null &&
                    callLog.SMS_Body__c != null &&
                    callLog.Customer_Number__c != null &&
                    roundedHourDifference <= 4
                ) {
                    callLogsToProcess.add(callLog);
                }
            }
            if (!callLogsToProcess.isEmpty()) {
                RI_CallLogCommunication.sendCommunication(callLogsToProcess);
            }
        }
    }

    /**
     * @description Processes call logs for communication sending (email/SMS).
     * Extracted from AfterUpdate handler for use by TF_CallLogTriggerHandler.
     *
     * @param newLogs Updated list of Call_Log__c records.
     */
    public static void processCallLogCommunications(List<Call_Log__c> newLogs) {
        List<Call_Log__c> callLogsToProcess = new List<Call_Log__c>();
        for (Call_Log__c callLog : newLogs) {
            Integer roundedHourDifference = Math.round(
                (callLog.LastModifiedDate.getTime() - callLog.CreatedDate.getTime()) / (1000 * 60 * 60)
            );

            if (
                callLog.Is_Communication_Triggered__c == false &&
                callLog.Email_Subject__c != null &&
                callLog.Email_Body__c != null &&
                callLog.SMS_Body__c != null &&
                callLog.Customer_Number__c != null &&
                roundedHourDifference <= 4
            ) {
                callLogsToProcess.add(callLog);
            }
        }
        if (!callLogsToProcess.isEmpty()) {
            RI_CallLogCommunication.sendCommunication(callLogsToProcess);
        }
    }

    /**
     * @description Updates VRNA__Policy__c outcomes if Call_Log__c status is changed to "Answered - ...".
     *
     * @param newLogs Updated list of Call_Log__c records.
     * @param oldLogs Previous list of Call_Log__c records before update.
     */
    public static void updatePolicyCallLogOutcomes(List<Call_Log__c> newLogs, List<Call_Log__c> oldLogs) {
        if (newLogs.isEmpty()) {
            return;
        }

        final String statusConnected = 'Connected';
        Set<Id> affectedPolicyIds = getAffectedPolicyIds(newLogs, oldLogs);

        if (affectedPolicyIds.isEmpty()) {
            return;
        }

        updatePolicies(affectedPolicyIds, statusConnected);
    }

    /**
     * @description Returns set of Policy IDs whose associated Call_Log__c entries
     * have changed status to "Answered - ...".
     *
     * @param newLogs Updated Call_Log__c list.
     * @param oldLogs Original Call_Log__c list.
     * @return Set of affected Policy IDs.
     */
    private static Set<Id> getAffectedPolicyIds(List<Call_Log__c> newLogs, List<Call_Log__c> oldLogs) {
        Map<Id, Call_Log__c> oldMap = oldLogs != null ? new Map<Id, Call_Log__c>(oldLogs) : new Map<Id, Call_Log__c>();
        Set<Id> affectedPolicyIds = new Set<Id>();

        for (Call_Log__c log : newLogs) {
            if (isValidCallLog(log) && hasStatusChanged(log, oldMap)) {
                affectedPolicyIds.add(log.Policy__c);
            }
        }
        return affectedPolicyIds;
    }

    /**
     * @description Validates whether a Call_Log__c record is linked to a policy and has an "Answered - ..." status.
     *
     * @param log Call_Log__c record to validate.
     * @return True if log is eligible for outcome update.
     */
    private static Boolean isValidCallLog(Call_Log__c log) {
        return log.Policy__c != null &&
            String.isNotBlank(log.Call_Status__c) &&
            log.Call_Status__c.startsWith('Answered - ');
    }

    /**
     * @description Checks if Call_Status__c was changed during update.
     *
     * @param log     New Call_Log__c record.
     * @param oldMap  Map of old Call_Log__c records by ID.
     * @return True if status has changed.
     */
    private static Boolean hasStatusChanged(Call_Log__c log, Map<Id, Call_Log__c> oldMap) {
        return !oldMap.containsKey(log.Id) || oldMap.get(log.Id).Call_Status__c != log.Call_Status__c;
    }

    /**
     * @description Updates the given policies to mark their Risk_Review_Call_Outcome_Logged__c as "Connected".
     *
     * @param policyIds       Set of affected policy record IDs.
     * @param statusConnected Connected status value.
     */
    private static void updatePolicies(Set<Id> policyIds, String statusConnected) {
        List<VRNA__Policy__c> toUpdate = new List<VRNA__Policy__c>();
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            for (VRNA__Policy__c policy : [
                SELECT Id, Risk_Review_Call_Outcome_Logged__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIds AND Risk_Review_Call_Outcome_Logged__c != :statusConnected
            ]) {
                policy.Risk_Review_Call_Outcome_Logged__c = statusConnected;
                toUpdate.add(policy);
            }
        }
        Database.SaveResult[] results = Database.update(toUpdate, false);
        Integer successCount = 0;

        for (Database.SaveResult sr : results) {
            if (sr.isSuccess()) {
                successCount++;
            } else {
                for (Database.Error err : sr.getErrors()) {
                    Logger.error('Failed to update policy record: ' + err.getMessage());
                }
            }
        }
        Logger.info(
            'Updated ' + successCount + ' out of ' + toUpdate.size() + ' policy records to "Connected" status.'
        );
        Logger.saveLog();
    }
}
