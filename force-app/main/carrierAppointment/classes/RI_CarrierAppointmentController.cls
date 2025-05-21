@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ApexSOQLInjection')
public with sharing class RI_CarrierAppointmentController {
    @AuraEnabled(cacheable=true)
    public static List<Appointment__c> getAppointments(
    String state,
    String carrier,
    String carrierCode,
    String agent,
    String userRole
) {
    try {
        String baseQuery = 'SELECT Id, Name, Carrier__c, Carrier__r.Name, ' +
                           'Agent__c, Agent__r.Name, State__c, ' +
                           'Carrier_Appointment_Status__c, Carrier_Code_Type__c, ' +
                           'Carrier_Code__r.Name ' +
                           'FROM Appointment__c ' +
                           'WHERE Id != null';

        List<String> conditions = new List<String>();

        if (String.isNotBlank(state)) {
            conditions.add('State__c INCLUDES (\'' + String.escapeSingleQuotes(state) + '\')');
        }

        if (String.isNotBlank(carrier)) {
            conditions.add('Carrier__r.Name LIKE \'%' + String.escapeSingleQuotes(carrier) + '%\'');
        }

        if (String.isNotBlank(carrierCode)) {
            conditions.add('Carrier_Code__r.Name LIKE \'%' + String.escapeSingleQuotes(carrierCode) + '%\'');
        }

        if (String.isNotBlank(agent)) {
            conditions.add('Agent__r.Name LIKE \'%' + String.escapeSingleQuotes(agent) + '%\'');
        }

        if (String.isNotBlank(userRole)) {
            if (userRole == 'Producer') {
                conditions.add('Agent__r.VRNA__Producers_User_Record__r.VRNA__Producer__c = true');
            } else if (userRole == 'Account Manager') {
                conditions.add('Agent__r.VRNA__Producers_User_Record__r.VRNA__Account_Manager__c = true');
            }
        }

        if (!conditions.isEmpty()) {
            baseQuery += ' AND ' + String.join(conditions, ' AND ');
        }

        baseQuery += ' ORDER BY Carrier__r.Name ASC';

        return Database.query(baseQuery);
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