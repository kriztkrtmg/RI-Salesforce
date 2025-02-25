public with sharing class RI_ActivityController {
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
