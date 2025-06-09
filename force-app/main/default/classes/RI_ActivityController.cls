/**
 * @description Controller class for managing activities associated with records
 * This class provides methods to retrieve tasks and events associated with a given record
 * 
 * @author            : Binod Mishra
 * @group             : Activity Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_ActivityController {
	/**
	 * @description Retrieves tasks and events associated with a given record
	 * @param recordId The ID of the record to retrieve activities for
	 * @return Map<String, List<Object>> Map of activity types to their respective records
	 */
	@AuraEnabled(cacheable=true)
	public static Map<String, List<Object>> getActivities(Id recordId) {
		if (Schema.sObjectType.Task.isAccessible() && Schema.sObjectType.Event.isAccessible()) {
			Map<String, List<Object>> activities = new Map<String, List<Object>>();
			List<Task> taskActivities = [
				SELECT
					Id,
					Subject,
					Description,
					Status,
					WhatId,
					Priority,
					OwnerId,
					Owner.Name,
					CreatedDate,
					ActivityDate,
					Type
				FROM Task
				WHERE WhatId = :recordId
				ORDER BY CreatedDate DESC
			];
			if (!taskActivities.isEmpty()) {
				activities.put('Task', taskActivities);
			}

			List<Event> eventActivities = [
				SELECT Id, Subject, Description, EndDateTime, WhatId, OwnerId, Owner.Name, CreatedDate, Type
				FROM Event
				WHERE WhatId = :recordId
				ORDER BY CreatedDate DESC
			];

			if (!eventActivities.isEmpty()) {
				activities.put('Event', eventActivities);
			}

			return activities;
		}
		return null;
	}
}
