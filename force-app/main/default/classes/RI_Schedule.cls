@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_Schedule {
	// Constants for RecordType IDs
	private static final Id DRIVER_RECORDTYPE_ID = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
		.get('PL Drivers')
		.getRecordTypeId();
	private static final Id LOCATION_RECORDTYPE_ID = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
		.get('Locations')
		.getRecordTypeId();
	public static final String PL_SCHEDULE_TYPE = 'PL_Schedule';

	// Trigger interface for context-based handlers
	interface HandleTrigger {
		void handle(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current);
	}

	// Mapping of trigger contexts to their handler classes
	static Map<String, Type> handlerMap = new Map<String, Type>{
		'BEFORE_INSERT' => BeforeInsert.class,
		'BEFORE_UPDATE' => BeforeUpdate.class
	};

	// Entry point from trigger
	public static void execute(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current) {
		String key = '';
		if (Trigger.isInsert && Trigger.isBefore) {
			key = 'BEFORE_INSERT';
		} else if (Trigger.isUpdate && Trigger.isBefore) {
			key = 'BEFORE_UPDATE';
		}

		System.debug('RI_Schedule Trigger Context Key: ' + key);

		if (handlerMap.containsKey(key)) {
			System.debug('Executing handler: ' + key);
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		} else {
			System.debug('No handler found for trigger context: ' + key);
		}
	}

	// BEFORE INSERT Handler
	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current) {
			System.debug('Handling BEFORE INSERT context');
			handleScheduleBeforeInsert(current);
		}
	}

	// BEFORE UPDATE Handler
	public with sharing class BeforeUpdate implements HandleTrigger {
		public void handle(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current) {
			System.debug('Handling BEFORE UPDATE context');
			handleScheduleBeforeUpdate(current);
		}
	}

	// Handles logic before inserting Schedule records
	private static void handleScheduleBeforeInsert(VRNA__PL_Schedule__c[] current) {
		List<Driver__c> driversToInsert = new List<Driver__c>();
		List<Property__c> propertiesToInsert = new List<Property__c>();
		Set<Id> policyIds = new Set<Id>();
		Map<VRNA__PL_Schedule__c, Driver__c> scheduleToDriverMap = new Map<VRNA__PL_Schedule__c, Driver__c>();
		Map<VRNA__PL_Schedule__c, Property__c> scheduleToPropertyMap = new Map<VRNA__PL_Schedule__c, Property__c>();

		// Collect policy IDs for querying
		for (VRNA__PL_Schedule__c schedule : current) {
			policyIds.add(schedule.VRNA__Policy__c);
		}

		List<Field_Pairing__mdt> pairingsDriver = RI_ScheduleHelper.filterPairings(
			RI_FieldPairingSelector.getFieldPairingsForAssetType('Driver'),
			PL_SCHEDULE_TYPE
		);

		List<Field_Pairing__mdt> pairingsProperty = RI_ScheduleHelper.filterPairings(
			RI_FieldPairingSelector.getFieldPairingsForAssetType('Property'),
			PL_SCHEDULE_TYPE
		);

		Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(
			[SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id IN :policyIds]
		);

		for (VRNA__PL_Schedule__c schedule : current) {
			System.debug('Processing Schedule Record: ' + schedule.Id);

			if (
				schedule.PL_Driver_Assets__c == null &&
				schedule.RecordTypeId == DRIVER_RECORDTYPE_ID &&
				policyMap.containsKey(schedule.VRNA__Policy__c) &&
				policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c != null
			) {
				Driver__c driver = RI_ScheduleToAssetsMapper.mapToDriver(
					schedule,
					policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c,
					pairingsDriver
				);
				System.debug('Mapped Driver for Schedule: ' + schedule.Id);
				driversToInsert.add(driver);
				scheduleToDriverMap.put(schedule, driver);
			} else if (
				schedule.PL_Property_Assets__c == null &&
				schedule.RecordTypeId == LOCATION_RECORDTYPE_ID &&
				policyMap.containsKey(schedule.VRNA__Policy__c) &&
				policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c != null
			) {
				Property__c property = RI_ScheduleToAssetsMapper.mapToProperty(
					schedule,
					policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c,
					pairingsProperty
				);
				System.debug('Mapped Property for Schedule: ' + schedule.Id);
				propertiesToInsert.add(property);
				scheduleToPropertyMap.put(schedule, property);
			} else {
				System.debug('Skipping schedule with unknown or already-linked record type: ' + schedule.RecordTypeId);
			}
		}

		// Insert and update references to newly created assets
		if (!driversToInsert.isEmpty()) {
			insert driversToInsert;
			System.debug('Inserted Drivers: ' + driversToInsert);
			for (VRNA__PL_Schedule__c schedule : scheduleToDriverMap.keySet()) {
				schedule.PL_Driver_Assets__c = scheduleToDriverMap.get(schedule).Id;
			}
		}

		if (!propertiesToInsert.isEmpty()) {
			insert propertiesToInsert;
			System.debug('Inserted Properties: ' + propertiesToInsert);
			for (VRNA__PL_Schedule__c schedule : scheduleToPropertyMap.keySet()) {
				schedule.PL_Property_Assets__c = scheduleToPropertyMap.get(schedule).Id;
			}
		}
	}

	// Handles logic before updating Schedule records
	private static void handleScheduleBeforeUpdate(VRNA__PL_Schedule__c[] current) {
		List<Driver__c> driversToUpdate = new List<Driver__c>();
		List<Property__c> propertiesToUpdate = new List<Property__c>();
		Set<Id> policyIds = new Set<Id>();

		// Collect policy IDs for querying
		for (VRNA__PL_Schedule__c schedule : current) {
			policyIds.add(schedule.VRNA__Policy__c);
		}

		Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(
			[SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id IN :policyIds]
		);

		List<Field_Pairing__mdt> pairingsDriver = RI_ScheduleHelper.filterPairings(
			RI_FieldPairingSelector.getFieldPairingsForAssetType('Driver'),
			PL_SCHEDULE_TYPE
		);

		List<Field_Pairing__mdt> pairingsProperty = RI_ScheduleHelper.filterPairings(
			RI_FieldPairingSelector.getFieldPairingsForAssetType('Property'),
			PL_SCHEDULE_TYPE
		);

		for (VRNA__PL_Schedule__c schedule : current) {
			System.debug('Processing Schedule Record for Update: ' + schedule.PL_Driver_Assets__c);

			if (
				schedule.PL_Driver_Assets__c != null &&
				schedule.RecordTypeId == DRIVER_RECORDTYPE_ID &&
				policyMap.containsKey(schedule.VRNA__Policy__c) &&
				policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c != null
			) {
				Driver__c driver = RI_ScheduleToAssetsMapper.mapToDriver(
					schedule,
					policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c,
					pairingsDriver
				);
				driver.Id = schedule.PL_Driver_Assets__c;
				driversToUpdate.add(driver);
				System.debug('Updated Driver mapping for driver: ' + schedule.PL_Driver_Assets__c);
			} else if (
				schedule.PL_Property_Assets__c != null &&
				schedule.RecordTypeId == LOCATION_RECORDTYPE_ID &&
				policyMap.containsKey(schedule.VRNA__Policy__c) &&
				policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c != null
			) {
				Property__c property = RI_ScheduleToAssetsMapper.mapToProperty(
					schedule,
					policyMap.get(schedule.VRNA__Policy__c).VRNA__Account__c,
					pairingsProperty
				);
				property.Id = schedule.PL_Property_Assets__c;
				propertiesToUpdate.add(property);
				System.debug('Updated Property mapping for Schedule: ' + schedule.PL_Property_Assets__c);
			} else {
				System.debug('Skipping schedule with unknown record type: ' + schedule.RecordTypeId);
			}
		}

		if (!driversToUpdate.isEmpty()) {
			update driversToUpdate;
			System.debug('Updated Drivers: ' + driversToUpdate);
		}

		if (!propertiesToUpdate.isEmpty()) {
			update propertiesToUpdate;
			System.debug('Updated Properties: ' + propertiesToUpdate);
		}
	}
}
