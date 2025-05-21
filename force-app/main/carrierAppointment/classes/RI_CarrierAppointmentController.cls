public with sharing class RI_CarrierAppointmentController {
	public class AppointmentFilter {
		@AuraEnabled
		public String state;
		@AuraEnabled
		public String carrier;
		@AuraEnabled
		public String carrierCode;
		@AuraEnabled
		public String agent;
		@AuraEnabled
		public String userRole;
	}

	@AuraEnabled(cacheable=true)
	public static List<Appointment__c> getAppointments(AppointmentFilter filters) {
		try {
			String baseQuery =
				'SELECT Id, Name, Carrier__c, Carrier__r.Name, ' +
				'Agent__c, Agent__r.Name, State__c, ' +
				'Carrier_Appointment_Status__c, Carrier_Code_Type__c, ' +
				'Carrier_Code__r.Name, ' +
				'FROM Appointment__c ';

			List<String> conditions = new List<String>();
			conditions.add('Id != null');

			if (String.isNotBlank(filters.state)) {
				conditions.add('State__c INCLUDES (\'' + String.escapeSingleQuotes(filters.state) + '\')');
			}

			if (String.isNotBlank(filters.carrier)) {
				conditions.add('Carrier__r.Name LIKE \'%' + String.escapeSingleQuotes(filters.carrier) + '%\'');
			}

			if (String.isNotBlank(filters.carrierCode)) {
				conditions.add(
					'Carrier_Code__r.Name LIKE \'%' + String.escapeSingleQuotes(filters.carrierCode) + '%\''
				);
			}

			if (String.isNotBlank(filters.agent)) {
				conditions.add('Agent__r.Name LIKE \'%' + String.escapeSingleQuotes(filters.agent) + '%\'');
			}

			if (String.isNotBlank(filters.userRole)) {
				if (filters.userRole == 'Producer') {
					conditions.add('Agent__r.VRNA__Producers_User_Record__r.VRNA__Producer__c = true');
				} else if (filters.userRole == 'Account Manager') {
					conditions.add('Agent__r.VRNA__Producers_User_Record__r.VRNA__Account_Manager__c = true');
				}
			}

			String whereClause = 'WHERE ' + String.join(conditions, ' AND ');
			String finalQuery = baseQuery + whereClause + ' ORDER BY Carrier__r.Name ASC';

			System.debug('finalQuery: ' + finalQuery);
			return Database.query(finalQuery);
		} catch (Exception e) {
			throw new AuraHandledException('Error retrieving appointments: ' + e.getMessage());
		}
	}

	@AuraEnabled(cacheable=true)
	public static List<String> getStatePicklistValues() {
		try {
			Schema.DescribeFieldResult fieldResult = Appointment__c.State__c.getDescribe();
			List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
			List<String> states = new List<String>();

			for (Schema.PicklistEntry entry : ple) {
				states.add(entry.getValue());
			}

			return states;
		} catch (Exception e) {
			throw new AuraHandledException('Error retrieving state values: ' + e.getMessage());
		}
	}
}
