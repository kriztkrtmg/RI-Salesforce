/**
 * @description Controller for fetching recent Task records related to a record (Account, Policy, Contact, etc.)
 * @author      Arijeet
 * @date        2025-07-01
 * @group       Tasks
 */
public without sharing class RI_TaskController {
    /**
     * @description Get the 5 most recent Task records related to a record
     * @param recordId The Id of the parent record (Account, Policy, Contact, etc.)
     * @return List of up to 5 Task records
     */
    @AuraEnabled(cacheable=true)
    public static List<Task> getRecentTasks(Id recordId) {
        if (!Schema.sObjectType.Task.isAccessible()) {
            return new List<Task>();
        }
        return [
            SELECT
                Id,
                Subject,
                ActivityDate,
                Status,
                Priority,
                Type,
                WhatId,
                WhoId,
                Owner.Name,
                OwnerId,
                Description,
                CreatedDate,
                LastModifiedDate
            FROM Task
            WHERE WhatId = :recordId
            ORDER BY LastModifiedDate DESC
            LIMIT 5
        ];
    }
}
