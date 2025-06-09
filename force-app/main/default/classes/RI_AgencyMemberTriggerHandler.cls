/**
 * @description Trigger handler class for Agency Member
 * This class provides methods to handle Agency Member trigger functionality
 * 
 * @author            : Ranjan Koirala
 * @group             : Agency Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_AgencyMemberTriggerHandler {
	/**
	 * @description Interface to handle trigger functionality
	 */
	interface HandleTrigger {
		void handle(Agency_Member__c[] history, Agency_Member__c[] current);
	}

	/**
	 * @description Table of trigger handlers
	 */
	static Type[] vTable = new List<Type>{
		BeforeInsert.class, // Before Insert
		DoNothing.class, // After Insert
		DoNothing.class, // Before Update
		DoNothing.class, // After Update
		DoNothing.class, // Before Delete
		DoNothing.class, // After Delete
		DoNothing.class, // Before Undelete
		DoNothing.class // After Undelete
	};

	/**
	 * @description Executes the trigger functionality
	 * @param history The history of the Agency Member__c records
	 * @param current The current Agency Member__c records
	 */
	public static void execute(Agency_Member__c[] history, Agency_Member__c[] current) {
		((HandleTrigger) (vTable[
					(Trigger.isBefore ? 0 : 1) +
					(Trigger.isInsert ? 0 : Trigger.isUpdate ? 2 : Trigger.isDelete ? 4 : 6)
				]
				.newInstance()))
			.handle(history, current);
	}

	/**
	 * @description Class to handle do nothing functionality
	 */
	@SuppressWarnings('PMD.EmptyStatementBlock')
	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			// Placeholder class that does nothing
		}
	}

	/**
	 * @description Class to handle before insert functionality
	 */
	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			Map<Id, Id> employeeUserMap = getEmployeeUserMap(current);
			for (Agency_Member__c agencyMember : current) {
				if (employeeUserMap.containsKey(agencyMember.Employee_Record_Account__c)) {
					agencyMember.User__c = employeeUserMap.get(agencyMember.Employee_Record_Account__c);
				}
				if (employeeUserMap.containsKey(agencyMember.Primary_Producer_Employee_Record__c)) {
					agencyMember.Primary_Producer__c = employeeUserMap.get(agencyMember.Primary_Producer_Employee_Record__c);
				}
				agencyMember.UserAgencyHash__c = (String) agencyMember.User__c + (String) agencyMember.Agency__c;
			}
		}
	}

	/**
	 * @description Gets the employee user map
	 * @param current The current Agency Member__c records
	 * @return Map<Id, Id> Map of employee IDs to their user IDs
	 */
	private static Map<Id, Id> getEmployeeUserMap(Agency_Member__c[] current) {
		Set<Id> allEmployeeRecords = new Set<Id>();
		Map<Id, Id> employeeUserMap = new Map<Id, Id>();
		for (Agency_Member__c agencyMember : current) {
			allEmployeeRecords.add(agencyMember.Employee_Record_Account__c);
			allEmployeeRecords.add(agencyMember.Primary_Producer_Employee_Record__c);
		}
		for (Account employee : [SELECT Id, VRNA__Producers_User_Record__c FROM Account WHERE Id IN :allEmployeeRecords]) {
			employeeUserMap.put(employee.Id, employee.VRNA__Producers_User_Record__c);
		}
		return employeeUserMap;
	}
}