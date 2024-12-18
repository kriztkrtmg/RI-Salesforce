/**
 * @description       : Helper class to select Tasks
 * @author            : Arijeet
 * @last modified on  : 12-18-2024
**/
@SuppressWarnings('PMD.ApexSOQLInjection')
public with sharing class RI_TaskSelector {
	@TestVisible
	static List<Task> mockedData;
	
	static Set<String> fieldList = new Set<String>{
		'Id',
		'Policy__c',
		'WhoID',
		'WhatId',
        'Owner.Id',
        'Created_Date_Time__c',
        'ActivityDate',
		'Type'
		};

	public static List<Task> getTaskById(Id taskId) {
		String query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Task';
		query += ' WHERE Id = \'' + taskId + '\'';
		return queryData(query);
	}

	public static List<Task> queryData(String query) {
		if (Test.isRunningTest() && mockedData != null) {
			return mockedData;
		}
		return Database.query(query);
	}

}
