@SuppressWarnings('PMD.ApexSOQLInjection, PMD.ExcessiveParameterList')
public without sharing class RI_LoggingController {
	@AuraEnabled(cacheable=true)
	public static List<String> getAllSObjects() {
		// Get all SObjects dynamically
		Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
		return new List<String>(globalDescribe.keySet());
	}

	public class LogResponse {
		@AuraEnabled
		public List<RI_Log__c> logs;
		@AuraEnabled
		public Integer totalCount;
		@AuraEnabled
		public List<RI_Log__c> allLogs;
	}

	@AuraEnabled
	public static LogResponse fetchLogs(
		String action,
		String apiPath,
		String createdById,
		String lastModifiedById,
		String ownerId,
		String recordId,
		String sObjectType,
		String status,
		String user,
		Date startDate,
		Date endDate,
		Integer offsetValue,
		Integer chunkSize,
		Boolean fetchAll,
		Boolean fetchCount,
		Boolean fetchWithLimit
	) {
		LogResponse response = new LogResponse();

		// Construct base query and dynamic conditions
		String baseQuery = 'FROM RI_Log__c WHERE Id != null';
		baseQuery += buildQueryConditions(
			action,
			apiPath,
			createdById,
			lastModifiedById,
			ownerId,
			recordId,
			sObjectType,
			status,
			user,
			startDate,
			endDate
		);

		if (fetchWithLimit) {
			// Log query with dynamic conditions
			String logQuery =
				'SELECT Action__c, API_Path__c, CreatedBy.Name, LastModifiedBy.Name, CreatedDate, ' +
				'Owner.Name, Record_ID__c, SObject_Type__c, Status__c, User__r.Name, Policy__c, Account__c, Contact__c ' +
				baseQuery +
				' ORDER BY CreatedDate DESC LIMIT :chunkSize OFFSET :offsetValue';
			// Execute query to get logs
			List<RI_Log__c> logs = Database.query(logQuery);
			response.logs = logs;
		}
		if (fetchCount) {
			// Query total count (without LIMIT and OFFSET)
			String countQuery = 'SELECT COUNT() ' + baseQuery;
			Integer totalCount = (Integer) Database.countQuery(countQuery);
			// Return logs and total count
			response.totalCount = totalCount;
		}
		if (fetchAll) {
			String logQuery =
				'SELECT Action__c, API_Path__c, CreatedBy.Name, LastModifiedBy.Name, CreatedDate, ' +
				'Owner.Name, Record_ID__c, SObject_Type__c, Status__c, User__r.Name, Policy__c, Account__c, Contact__c ' +
				baseQuery +
				' ORDER BY CreatedDate DESC';
			// Execute query to get all logs
			List<RI_Log__c> allLogs = Database.query(logQuery);
			response.allLogs = allLogs;
		}

		return response;
	}

	// Helper method to build query conditions dynamically
	private static String buildQueryConditions(
		String action,
		String apiPath,
		String createdById,
		String lastModifiedById,
		String ownerId,
		String recordId,
		String sObjectType,
		String status,
		String user,
		Date startDate,
		Date endDate
	) {
		String conditions = '';

		if (String.isNotEmpty(action)) {
			conditions += ' AND Action__c = :action';
		}
		if (String.isNotEmpty(apiPath)) {
			conditions += ' AND API_Path__c = :apiPath';
		}
		if (String.isNotEmpty(createdById)) {
			conditions += ' AND CreatedById = :createdById';
		}
		if (String.isNotEmpty(lastModifiedById)) {
			conditions += ' AND LastModifiedById = :lastModifiedById';
		}
		if (String.isNotEmpty(ownerId)) {
			conditions += ' AND OwnerId = :ownerId';
		}
		if (String.isNotEmpty(recordId)) {
			conditions += ' AND Record_ID__c = :recordId';
		}
		if (String.isNotEmpty(sObjectType)) {
			conditions += ' AND SObject_Type__c LIKE :sObjectType';
		}
		if (String.isNotEmpty(status)) {
			conditions += ' AND Status__c = :status';
		}
		if (String.isNotEmpty(user)) {
			conditions += ' AND User__c = :user';
		}
		if (startDate != null && endDate != null) {
			conditions += ' AND CreatedDate >= :startDate AND CreatedDate <= :endDate';
		}

		return conditions;
	}

	@AuraEnabled
    public static void createLogs(List<RI_Log__c> logs) {
        insert logs;
    }
}
