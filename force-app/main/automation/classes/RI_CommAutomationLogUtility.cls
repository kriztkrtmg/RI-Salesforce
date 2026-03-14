/**
 * @description Utility class for automation logging operations
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationLogUtility {
    /**
     * @description Sets the Policy or Account lookup fields on the log record
     * @param logRecord The log record to update
     * @param targetRecord The target record
     * @param targetObjectType The target object type
     */
    public static void setRelatedRecordFields(RI_Log__c logRecord, sObject targetRecord, String targetObjectType) {
        switch on targetObjectType {
            when 'VRNA__Policy__c' {
                logRecord.Policy__c = targetRecord.Id;
            }
            when 'VRNA__Change_Request_Endorsement__c' {
                // Policy Change: targetRecord is the resolved Policy
                logRecord.Policy__c = targetRecord.Id;
            }
            when 'Account' {
                logRecord.Account__c = targetRecord.Id;
            }
        }
    }

    /**
     * @description Gets target record by index from a map
     * @param index The index
     * @param targetRecords Map of record ID to target record
     * @return The target record at the specified index, or null
     */
    public static sObject getTargetRecordByIndex(Integer index, Map<String, sObject> targetRecords) {
        if (targetRecords == null || targetRecords.isEmpty()) {
            return null;
        }

        List<String> recordIds = new List<String>(targetRecords.keySet());
        if (index >= 0 && index < recordIds.size()) {
            return targetRecords.get(recordIds[index]);
        }

        return null;
    }

    /**
     * @description Queries target records for lookups
     * @param recordIds Set of record IDs to query
     * @param targetObjectType The target object type
     * @return Map of record ID to sObject
     */
    public static Map<Id, sObject> queryTargetRecords(Set<Id> recordIds, String targetObjectType) {
        Map<Id, sObject> recordsMap = new Map<Id, sObject>();

        if (recordIds == null || recordIds.isEmpty()) {
            return recordsMap;
        }

        try {
            if (targetObjectType == 'VRNA__Policy__c' || targetObjectType == 'VRNA__Change_Request_Endorsement__c') {
                // Policy Change: recordIds are policy IDs (resolved from endorsements)
                for (VRNA__Policy__c policy : [
                    SELECT Id
                    FROM VRNA__Policy__c
                    WHERE Id IN :recordIds
                    WITH SECURITY_ENFORCED
                ]) {
                    recordsMap.put(policy.Id, policy);
                }
            } else if (targetObjectType == 'Account') {
                for (Account account : [SELECT Id FROM Account WHERE Id IN :recordIds WITH SECURITY_ENFORCED]) {
                    recordsMap.put(account.Id, account);
                }
            }
        } catch (Exception e) {
            Logger.error('Error querying target records for logging: ' + e.getMessage(), e);
        }

        return recordsMap;
    }

    /**
     * @description Bulk insert of log records (single DML call). Callers must collect records and call once at the end; no DML in loop.
     * @param logsToInsert List of log records to insert
     */
    public static void insertLogs(List<RI_Log__c> logsToInsert) {
        if (logsToInsert == null || logsToInsert.isEmpty()) {
            return;
        }

        if (!Schema.sObjectType.RI_Log__c.isCreateable()) {
            Logger.warn('User does not have permission to create RI_Log__c records');
            return;
        }

        try {
            Database.SaveResult[] results = Database.insert(logsToInsert, false);
            Integer failed = 0;
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    failed++;
                    for (Database.Error err : results[i].getErrors()) {
                        Logger.error(
                            'RI_Log__c insert failed for record ' +
                                i +
                                ': ' +
                                err.getStatusCode() +
                                ' - ' +
                                err.getMessage()
                        );
                    }
                }
            }
            if (failed == 0) {
                Logger.info('Inserted ' + logsToInsert.size() + ' automation log records');
            } else {
                Logger.warn(
                    'Inserted ' +
                        (logsToInsert.size() - failed) +
                        ' of ' +
                        logsToInsert.size() +
                        ' automation log records; ' +
                        failed +
                        ' failed (check errors above)'
                );
            }
        } catch (Exception e) {
            Logger.error('Exception inserting automation logs: ' + e.getMessage(), e);
        }
    }
}
