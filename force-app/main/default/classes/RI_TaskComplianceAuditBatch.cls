@SuppressWarnings('PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts')
public class RI_TaskComplianceAuditBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
	private static final String TASK_RT_DEVNAME_COMMERCIAL_AUTO = 'Compliance_Audit_Trucking';
	private static final String TASK_RT_DEVNAME_COMMERCIAL = 'Compliance_Audit_Commercial';
	private static final String TASK_RT_DEVNAME_PERSONAL_AUTO = 'Compliance_Audit_Personal_Auto';
	private static final String TASK_RT_DEVNAME_PERSONAL_HOME = 'Compliance_Audit_Personal_Homeowners';
	private static final String TASK_RT_DEVNAME_DEFAULT = 'Compliance_Audit_Default';

	private static final Map<String, RecordTypeInfo> TASK_RT_DEVNAME_TO_RTI = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName();

	private static final Map<String, Id> POLICY_INSURANCE_TYPE_TO_RTID = new Map<String, Id>{
		'Personal Auto' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_AUTO).getRecordTypeId(),
		'Homeowners' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
		'Business Automobile' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_COMMERCIAL_AUTO).getRecordTypeId(),
		'Renters' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
		'Condo' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
		'Condominium' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
		'Dwelling Fire' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_PERSONAL_HOME).getRecordTypeId(),
		'General Liability' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_COMMERCIAL).getRecordTypeId(),
		'Default' => TASK_RT_DEVNAME_TO_RTI.get(TASK_RT_DEVNAME_DEFAULT).getRecordTypeId()
	};

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query = 'SELECT Id, OwnerId, WhatId FROM Task WHERE Owner.Name = \'Compliance Team\' AND WhatId != null AND Status != \'Completed\' AND Subject LIKE \'Compliance Audit Task%\'';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<Task> tasks) {
		Map<Id, VRNA__Policy__c> policyMaps = new Map<Id, VRNA__Policy__c>();

		List<Id> recordIds = new List<Id>();

		List<Task> tasksToUpdate = new List<Task>();

		for (Task task : tasks) {
			recordIds.add(task.WhatId);
		}

		if (!recordIds.isEmpty()) {
			policyMaps = new Map<Id, VRNA__Policy__c>(
				[SELECT Id, Name, VRNA__Policy_Type__c FROM VRNA__Policy__c WHERE Id IN :recordIds]
			);
		}

		for (Task task : tasks) {
			Id accountManagerId = null;
			if (!policyMaps.isEmpty()) {
				VRNA__Policy__c policy = policyMaps.get(task.WhatId);
				if (policy != null) {
					if (policy.VRNA__Policy_Type__c != null) {
						if (POLICY_INSURANCE_TYPE_TO_RTID.get(policy.VRNA__Policy_Type__c) != null) {
							task.RecordTypeId = POLICY_INSURANCE_TYPE_TO_RTID.get(policy.VRNA__Policy_Type__c);
							tasksToUpdate.add(task);
						} else {
							task.RecordTypeId = POLICY_INSURANCE_TYPE_TO_RTID.get('Default');
							tasksToUpdate.add(task);
						}
					}
				}
			}
		}

		if (!tasksToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(tasksToUpdate, false);

			Logger.info('RI_TaskComplianceAuditBatch Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_TaskComplianceAuditBatch Batch completed');
		Logger.saveLog();
	}
}
