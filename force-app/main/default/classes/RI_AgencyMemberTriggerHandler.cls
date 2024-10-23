public with sharing class RI_AgencyMemberTriggerHandler {
	interface HandleTrigger {
		void handle(Agency_Member__c[] history, Agency_Member__c[] current);
	}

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

	public static void execute(Agency_Member__c[] history, Agency_Member__c[] current) {
		((HandleTrigger) (vTable[
					(Trigger.isBefore ? 0 : 1) +
					(Trigger.isInsert ? 0 : Trigger.isUpdate ? 2 : Trigger.isDelete ? 4 : 6)
				]
				.newInstance()))
			.handle(history, current);
	}

	@SuppressWarnings('PMD.EmptyStatementBlock')
	public with sharing class DoNothing implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			// Placeholder class that does nothing
		}
	}

	public with sharing class BeforeInsert implements HandleTrigger {
		public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
			for (Agency_Member__c agencyMember : current) {
				agencyMember.UserAgencyHash__c = (String) agencyMember.User__c + (String) agencyMember.Agency__c;
				if (agencyMember.Mailing_Same_as_Office_Location__c == true) {
					agencyMember.Mailing_Address__City__s = agencyMember.Office_Location__City__s;
					agencyMember.Mailing_Address__CountryCode__s = agencyMember.Office_Location__CountryCode__s;
					agencyMember.Mailing_Address__GeocodeAccuracy__s = agencyMember.Office_Location__GeocodeAccuracy__s;
					agencyMember.Mailing_Address__Latitude__s = agencyMember.Office_Location__Latitude__s;
					agencyMember.Mailing_Address__Longitude__s = agencyMember.Office_Location__Longitude__s;
					agencyMember.Mailing_Address__PostalCode__s = agencyMember.Office_Location__PostalCode__s;
					agencyMember.Mailing_Address__StateCode__s = agencyMember.Office_Location__StateCode__s;
					agencyMember.Mailing_Address__Street__s = agencyMember.Office_Location__Street__s;
				}
				if (agencyMember.Billing_Address_Same_as_Mailing__c == true) {
					agencyMember.Billing_Address__City__s = agencyMember.Mailing_Address__City__s;
					agencyMember.Billing_Address__CountryCode__s = agencyMember.Mailing_Address__CountryCode__s;
					agencyMember.Billing_Address__GeocodeAccuracy__s = agencyMember.Mailing_Address__GeocodeAccuracy__s;
					agencyMember.Billing_Address__Latitude__s = agencyMember.Mailing_Address__Latitude__s;
					agencyMember.Billing_Address__Longitude__s = agencyMember.Mailing_Address__Longitude__s;
					agencyMember.Billing_Address__PostalCode__s = agencyMember.Mailing_Address__PostalCode__s;
					agencyMember.Billing_Address__StateCode__s = agencyMember.Mailing_Address__StateCode__s;
					agencyMember.Billing_Address__Street__s = agencyMember.Mailing_Address__Street__s;
				}
			}
		}
	}
}
