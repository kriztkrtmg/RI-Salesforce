/**
 * @description       : This class handles REST API requests for retrieving policy.
 * @author            : Arijeet
 * @last modified on  : 02-04-2025
 **/
@SuppressWarnings('PMD.ApexSOQLInjection')
public without sharing class RI_PolicySelectorHelper {
    /**
     * @description Mocked data
     */
    @TestVisible
    static List<VRNA__Policy__c> mockedData;

    /**
     * @description Get policy record by ID
     * @param policyId The ID of the policy to get
     * @param fieldList Set of fields to get
     * @return The policy record
     */
    public static List<VRNA__Policy__c> getPoliciesById(String policyId, Set<String> fieldList) {
        String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM VRNA__Policy__c';
        query += ' WHERE Id = \'' + policyId + '\'';

        List<VRNA__Policy__c> policies = queryData(query);
        return policies != null && !policies.isEmpty() ? policies : new List<VRNA__Policy__c>();
    }

    /**
     * @description Get schedule IDs for a policy
     * @param policyId The ID of the policy
     * @return Set of schedule IDs
     */
    public static List<VRNA__PL_Schedule__c> getSchedulesForPolicy(Set<Id> policyIds, Set<String> fieldList) {
        if (!Schema.sObjectType.VRNA__Policy_PL_Schedule_Item_Junction__c.isAccessible()) {
            return new List<VRNA__PL_Schedule__c>();
        }

        List<VRNA__Policy_PL_Schedule_Item_Junction__c> scheduleJunctionRecords = [
            SELECT VRNA__PL_Schedule__c
            FROM VRNA__Policy_PL_Schedule_Item_Junction__c
            WHERE VRNA__Policy__c IN :policyIds
        ];

        Set<Id> scheduleIds = new Set<Id>();
        for (VRNA__Policy_PL_Schedule_Item_Junction__c junction : scheduleJunctionRecords) {
            if (junction.VRNA__PL_Schedule__c != null) {
                scheduleIds.add(junction.VRNA__PL_Schedule__c);
            }
        }
        if (scheduleIds.isEmpty()) {
            return new List<VRNA__PL_Schedule__c>();
        }
        return getSchedulesByIds(scheduleIds, fieldList);
    }

    /**
     * @description Get schedules by IDs
     * @param scheduleIds Set of schedule IDs
     * @param fieldList Set of fields to get
     * @return List of schedule records
     */
    public static List<VRNA__PL_Schedule__c> getSchedulesByIds(Set<Id> scheduleIds, Set<String> fieldList) {
        if (scheduleIds == null || scheduleIds.isEmpty() || fieldList == null || fieldList.isEmpty()) {
            return new List<VRNA__PL_Schedule__c>();
        }

        // Convert Ids to string list for joining
        List<String> idList = new List<String>();
        for (Id id : scheduleIds) {
            idList.add('\'' + String.valueOf(id) + '\''); // Quote each Id for SOQL
        }

        String policyQuery =
            'SELECT ' +
            String.join(new List<String>(fieldList), ', ') +
            ' FROM VRNA__PL_Schedule__c WHERE Id IN (' +
            String.join(idList, ',') +
            ')';

        return queryData(policyQuery);
    }

    /**
     * @description Get coverages for a policy
     * @param policyId The ID of the policy
     * @param fieldList Set of fields to get
     * @return List of coverage records
     */
    public static List<VRNA__PL_Coverage_Options__c> getCoveragesForPolicy(Set<Id> policyIds, Set<String> fieldList) {
        List<String> idList = new List<String>();
        for (Id id : policyIds) {
            idList.add('\'' + String.valueOf(id) + '\'');
        }
        String coverageQuery =
            'SELECT ' +
            String.join(fieldList, ', ') +
            ' FROM VRNA__PL_Coverage_Options__c WHERE VRNA__Policy__c IN (' +
            String.join(idList, ',') +
            ')';
        return queryData(coverageQuery);
    }

    /**
     * @description Get vehicles for a policy
     * @param policyId The ID of the policy
     * @param fieldList Set of fields to get
     * @return List of vehicle records
     */
    public static List<VRNA__PL_Vehicle__c> getVehiclesForPolicy(Set<Id> policyIds, Set<String> fieldList) {
        if (!Schema.sObjectType.VRNA__PL_Vehicle_Junction__c.isAccessible()) {
            return new List<VRNA__PL_Vehicle__c>();
        }

        List<VRNA__PL_Vehicle_Junction__c> junctionRecords = [
            SELECT VRNA__PL_Vehicle__c
            FROM VRNA__PL_Vehicle_Junction__c
            WHERE VRNA__Policy__c IN :policyIds
        ];

        Set<Id> vehicleIds = new Set<Id>();
        for (VRNA__PL_Vehicle_Junction__c junction : junctionRecords) {
            if (junction.VRNA__PL_Vehicle__c != null) {
                vehicleIds.add(junction.VRNA__PL_Vehicle__c);
            }
        }

        if (vehicleIds.isEmpty()) {
            return new List<VRNA__PL_Vehicle__c>();
        }

        // Convert Ids to strings and quote them
        List<String> quotedIds = new List<String>();
        for (Id id : vehicleIds) {
            quotedIds.add('\'' + String.valueOf(id) + '\'');
        }

        String vehicleQuery =
            'SELECT ' +
            String.join(new List<String>(fieldList), ', ') +
            ' FROM VRNA__PL_Vehicle__c WHERE Id IN (' +
            String.join(quotedIds, ',') +
            ')';

        return queryData(vehicleQuery);
    }

    /**
     * @description Query data
     * @param query The query to execute
     * @return The data
     */
    public static List<SObject> queryData(String query) {
        if (Test.isRunningTest() && mockedData != null) {
            return mockedData;
        }

        return Database.query(query);
    }

    /**
     * @description Get endorsements for a list of policies
     * @param policies List of policies to get endorsements for
     * @return List of endorsement records
     */
    public static List<VRNA__Change_Request_Endorsement__c> getEndorsementsForPolicies(List<VRNA__Policy__c> policies) {
        if (
            policies == null ||
            policies.isEmpty() ||
            !Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()
        ) {
            return new List<VRNA__Change_Request_Endorsement__c>();
        }

        Set<Id> policyIds = new Map<Id, VRNA__Policy__c>(policies).keySet();
        return [
            SELECT
                Id,
                VRNA__Policy__c,
                VRNA__Type__c,
                VRNA__Cancellation_Method__c,
                VRNA__Endorsement_Effective_Date__c,
                VRNA__Cancellation_Reason__c,
                VRNA__Status__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Policy__c IN :policyIds
            ORDER BY VRNA__Endorsement_Effective_Date__c DESC
        ];
    }
}
