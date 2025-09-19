/**
 * @description Controller for fetching recent Event records related to a record (Account, Policy, Contact, etc.)
 * @author      Sankalpa KC
 * @date        2025-09-16
 * @group       Events
 */
public without sharing class RI_EventController {
    /**
     * @description Get the 5 most recent Event records related to a record
     * @param recordId The Id of the parent record (Account, Policy, Contact, etc.)
     * @return List of up to 5 Event records
     */
    @AuraEnabled(cacheable=true)
    public static List<Event> getRecentEvents(Id recordId) {
        if (!Schema.sObjectType.Event.isAccessible()) {
            return new List<Event>();
        }
        return [
            SELECT
                Id,
                Subject,
                Description,
                StartDateTime,
                EndDateTime,
                Type,
                WhatId,
                WhoId,
                Owner.Name,
                OwnerId,
                CreatedDate,
                LastModifiedDate,
                Location
            FROM Event
            WHERE WhatId = :recordId
            ORDER BY LastModifiedDate DESC
            LIMIT 5
        ];
    }
}
