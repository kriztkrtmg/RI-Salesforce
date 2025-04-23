/**
 * @description       :
 * @author            : Sandeep S
 * @group             :
 * @last modified on  : 22-04-2025
 **/
public with sharing class RI_PLScheduleHandler {

    /**
     * Constants for identifying:
     *      record type by API name
     *      object by API name
     */
    private static final String RECORD_TYPE_DEV_NAME = 'PL_Additional_Interest';
    private static final String OBJECT_NAME = 'VRNA__PL_Schedule__c';
    
    /**
     * Handles trigger logic for VRNA__PL_Schedule__c records based on the DML operation type.
     *
     * @param newList      The list of new or updated VRNA__PL_Schedule__c records (Trigger.new).
     * @param oldMap       A map of old VRNA__PL_Schedule__c records keyed by Id (Trigger.oldMap).
     * @param operationType The type of trigger operation (AFTER_INSERT, BEFORE_UPDATE, AFTER_DELETE).
     *
     * Delegates processing to appropriate handler methods based on the operation:
     * - AFTER_INSERT → Processes newly inserted records.
     * - BEFORE_UPDATE → Handles logic before records are updated, with access to previous values.
     * - AFTER_DELETE → Performs post-deletion logic using the old record values.
     */
    public static void handle(List<VRNA__PL_Schedule__c> newList, Map<Id, VRNA__PL_Schedule__c> oldMap, System.TriggerOperation operationType) {
        switch on operationType {
            when AFTER_INSERT {
                handleAfterInsert(newList);
            }
            when BEFORE_UPDATE {
                handleBeforeUpdate(newList, oldMap);
            }
            when AFTER_DELETE {
                handleAfterDelete((List<VRNA__PL_Schedule__c>) Trigger.old);
            }
        }
    }
    
    // Cached RecordType Id to avoid repeated queries
    private static Id cachedRecordTypeId;

    /**
     * Lazily fetches and caches the RecordType Id for PL_Additional_Interest.
     * @return RecordType Id for the given dev name
     */
    private static Id getRecordTypeId() {
        if (cachedRecordTypeId == null) {
            Logger.info('Fetching RecordType Id for: ' + RECORD_TYPE_DEV_NAME);
            cachedRecordTypeId = RI_Utils.getRecordTypeIdByDevName(OBJECT_NAME, RECORD_TYPE_DEV_NAME);
            Logger.info('Cached RecordType Id: ' + cachedRecordTypeId);
        }
        return cachedRecordTypeId;
    }
    
    /**
     * Checks if the given PL Schedule record is a qualified mortgagee schedule.
     * @param sched PL Schedule record
     * @return true if it matches record type, is mortgagee, rank = 1, and has a parent policy
     */
    private static Boolean isQualifiedSchedule(VRNA__PL_Schedule__c sched) {
        Boolean isQualified = sched != null &&
                              sched.RecordTypeId == getRecordTypeId() &&
                              sched.VRNA__Mortgagee__c &&
                              sched.VRNA__Rank__c == 1 &&
                              sched.VRNA__Policy__c != null;
        Logger.info('Schedule Id: ' + sched.Id + ' isQualified: ' + isQualified);
        return isQualified;
    }

    /**
     * Maps a qualified PL Schedule to a Policy update object.
     * @param sched Qualified PL Schedule
     * @return A VRNA__Policy__c object with mortgagee fields populated
     */
    private static VRNA__Policy__c mapScheduleToPolicy(VRNA__PL_Schedule__c sched) {
        Logger.info('Mapping Schedule to Policy for Schedule Id: ' + sched.Id);
        return new VRNA__Policy__c(
            Id = sched.VRNA__Policy__c,
            Mortgagee_Full_Name__c       = sched.VRNA__Full_Name__c,
            Mortgagee_Street_Address__c  = sched.VRNA__Address_Line_1__c,
            Mortgagee_City__c            = sched.VRNA__City__c,
            Mortgagee_State__c           = sched.VRNA__State__c,
            Mortgagee_Zip__c             = sched.VRNA__Zip_Code__c
        );
    }

    /**
     * Clears mortgagee fields in the given list of policies.
     * @param policies List of policies whose mortgagee fields should be nulled
     */
    private static void clearMortgageeFields(List<VRNA__Policy__c> policies) {
        Logger.info('Clearing mortgagee fields for ' + policies.size() + ' policies');
        for (VRNA__Policy__c policy : policies) {
            policy.Mortgagee_Full_Name__c = null;
            policy.Mortgagee_Street_Address__c = null;
            policy.Mortgagee_City__c = null;
            policy.Mortgagee_State__c = null;
            policy.Mortgagee_Zip__c = null;
        }
    }

    /**
     * Safely updates Policy records and logs any errors.
     * @param policiesToUpdate List of policies to update
     */
	@testVisible
    private static void safeUpdatePolicies(List<VRNA__Policy__c> policiesToUpdate) {
        if (policiesToUpdate.isEmpty()){
            return;
        }

        Logger.info('Updating ' + policiesToUpdate.size() + ' policy records');
        Database.SaveResult[] results = Database.update(policiesToUpdate, false);
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                Logger.error('Failed to update Policy Id: ' + policiesToUpdate[i].Id);
                for (Database.Error err : results[i].getErrors()) {
                    Logger.error('Error: ' + err.getMessage());
                }
            }
        }

        Logger.saveLog();
    }
    
    /**
     * Handles AFTER INSERT logic for PL Schedules.
     * Updates related Policy mortgagee fields if inserted record is qualified.
     * @param newSchedules List of newly inserted PL Schedule records
     */
    public static void handleAfterInsert(List<VRNA__PL_Schedule__c> newSchedules) {
        Logger.info('handleAfterInsert called with ' + newSchedules.size() + ' records');
        Id rtId = getRecordTypeId();
        if (rtId == null) {
            Logger.error('RecordType Id is null');
            return;
        }

        Map<Id, VRNA__Policy__c> policyUpdates = new Map<Id, VRNA__Policy__c>();

        for (VRNA__PL_Schedule__c sched : newSchedules) {
            if (isQualifiedSchedule(sched)) {
                policyUpdates.put(sched.VRNA__Policy__c, mapScheduleToPolicy(sched));
            }
        }

        safeUpdatePolicies(policyUpdates.values());
    }

    /**
     * Handles BEFORE UPDATE logic for PL Schedules.
     * Updates mortgagee fields in parent policies when relevant fields change and record is qualified.
     * @param newList List of new (updated) PL Schedule records
     * @param oldMap Map of old PL Schedule records keyed by Id
     */
    public static void handleBeforeUpdate(List<VRNA__PL_Schedule__c> newList, Map<Id, VRNA__PL_Schedule__c> oldMap) {
        Logger.info('handleBeforeUpdate called with ' + newList.size() + ' records');
        Id rtId = getRecordTypeId();
        if (rtId == null) {
            Logger.error('RecordType Id is null');
            return;
        }

        Map<Id, VRNA__PL_Schedule__c> changedQualified = new Map<Id, VRNA__PL_Schedule__c>();

        for (VRNA__PL_Schedule__c sched : newList) {
            VRNA__PL_Schedule__c oldSched = oldMap.get(sched.Id);

            Boolean hasChanged =
                sched.VRNA__Full_Name__c       != oldSched.VRNA__Full_Name__c ||
                sched.VRNA__Address_Line_1__c  != oldSched.VRNA__Address_Line_1__c ||
                sched.VRNA__City__c            != oldSched.VRNA__City__c ||
                sched.VRNA__State__c           != oldSched.VRNA__State__c ||
                sched.VRNA__Zip_Code__c        != oldSched.VRNA__Zip_Code__c;

            if (hasChanged && isQualifiedSchedule(sched)) {
                changedQualified.put(sched.VRNA__Policy__c, sched);
            }
        }

        if (changedQualified.isEmpty()) {
            Logger.info('No qualified schedule changes found');
            return;
        }

        List<VRNA__Policy__c> updates = [
            SELECT Id,
                   Mortgagee_Full_Name__c,
                   Mortgagee_Street_Address__c,
                   Mortgagee_City__c,
                   Mortgagee_State__c,
                   Mortgagee_Zip__c
            FROM VRNA__Policy__c
            WHERE Id IN :changedQualified.keySet()
        ];

        for (VRNA__Policy__c policy : updates) {
            VRNA__PL_Schedule__c sched = changedQualified.get(policy.Id);
            policy.Mortgagee_Full_Name__c       = sched.VRNA__Full_Name__c;
            policy.Mortgagee_Street_Address__c  = sched.VRNA__Address_Line_1__c;
            policy.Mortgagee_City__c            = sched.VRNA__City__c;
            policy.Mortgagee_State__c           = sched.VRNA__State__c;
            policy.Mortgagee_Zip__c             = sched.VRNA__Zip_Code__c;
        }

        safeUpdatePolicies(updates);
    }

    /**
     * Handles AFTER DELETE logic for PL Schedules.
     * Clears mortgagee fields in parent policies if deleted record was qualified.
     * @param oldSchedules List of PL Schedule records being deleted
     */
    public static void handleAfterDelete(List<VRNA__PL_Schedule__c> oldSchedules) {
        Logger.info('handleAfterDelete called with ' + oldSchedules.size() + ' records');
        Id rtId = getRecordTypeId();
        if (rtId == null) {
            Logger.error('RecordType Id is null');
            return;
        }

        Set<Id> policyIdsToClear = new Set<Id>();

        for (VRNA__PL_Schedule__c sched : oldSchedules) {
            if (isQualifiedSchedule(sched)) {
                policyIdsToClear.add(sched.VRNA__Policy__c);
            }
        }

        if (policyIdsToClear.isEmpty()) {
            Logger.info('No qualified deleted schedules found');
            return;
        }

        List<VRNA__Policy__c> policiesToUpdate = [
            SELECT Id,
                   Mortgagee_Full_Name__c,
                   Mortgagee_Street_Address__c,
                   Mortgagee_City__c,
                   Mortgagee_State__c,
                   Mortgagee_Zip__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIdsToClear
        ];

        clearMortgageeFields(policiesToUpdate);
        safeUpdatePolicies(policiesToUpdate);
    }
}