/**
 * @description Class to handle Agency trigger functionality
 * This class provides methods to handle Agency trigger functionality
 * 
 * @author            : Ranjan Koirala
 * @group             : Agency Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_Agency {
	/**
	 * @description Interface to handle trigger functionality
	 */
	interface HandleTrigger {
		void handle(Agency__c[] history, Agency__c[] current);
	}

	/**
	 * @description Map of trigger types to their respective handlers
	 */
	static Map<String, Type> handlerMap = new Map<String, Type>{
		'BEFORE_INSERT' => BeforeInsert.class
	};

	/**
	 * @description Executes the trigger functionality
	 * @param history The history of the Agency__c records
	 * @param current The current Agency__c records
	 */
	public static void execute(Agency__c[] history, Agency__c[] current) {
		String key =
			(Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
			(Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

		if (handlerMap.containsKey(key)) {
			((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
		}
	}

	/**
	 * @description Class to handle before insert functionality
	 */
	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(Agency__c[] history, Agency__c[] current) {
            for (Agency__c agency : current) {
                if (agency.Mailing_Same_as_Office_Location__c == true) {
                    agency.Mailing_Address__City__s = agency.Office_Location__City__s;
                    agency.Mailing_Address__CountryCode__s = agency.Office_Location__CountryCode__s;
                    agency.Mailing_Address__GeocodeAccuracy__s = agency.Office_Location__GeocodeAccuracy__s;
                    agency.Mailing_Address__Latitude__s = agency.Office_Location__Latitude__s;
                    agency.Mailing_Address__Longitude__s = agency.Office_Location__Longitude__s;
                    agency.Mailing_Address__PostalCode__s = agency.Office_Location__PostalCode__s;
                    agency.Mailing_Address__StateCode__s = agency.Office_Location__StateCode__s;
                    agency.Mailing_Address__Street__s = agency.Office_Location__Street__s;
                }
                if (agency.Billing_Address_Same_as_Mailing__c == true) {
                    agency.Billing_Address__City__s = agency.Mailing_Address__City__s;
                    agency.Billing_Address__CountryCode__s = agency.Mailing_Address__CountryCode__s;
                    agency.Billing_Address__GeocodeAccuracy__s = agency.Mailing_Address__GeocodeAccuracy__s;
                    agency.Billing_Address__Latitude__s = agency.Mailing_Address__Latitude__s;
                    agency.Billing_Address__Longitude__s = agency.Mailing_Address__Longitude__s;
                    agency.Billing_Address__PostalCode__s = agency.Mailing_Address__PostalCode__s;
                    agency.Billing_Address__StateCode__s = agency.Mailing_Address__StateCode__s;
                    agency.Billing_Address__Street__s = agency.Mailing_Address__Street__s;
                }
            }
		}
	}
}
