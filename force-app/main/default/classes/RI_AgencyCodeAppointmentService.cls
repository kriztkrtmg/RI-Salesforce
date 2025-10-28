/**
 * @description Service class for fetching agency codes from Appointment records
 * @author Renegade
 * @date 2025-10-16
 */
public without sharing class RI_AgencyCodeAppointmentService {
    
    /**
     * @description Get agency codes from Appointment records based on Primary Producer and Billing Carrier
     * @param policy The Policy record with required fields populated
     * @return List of agency code options from appointments
     */
    public static List<RI_AgencyCodeLookupController.AgencyCodeOption> getAppointmentCodeOptions(VRNA__Policy__c policy) {
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = new List<RI_AgencyCodeLookupController.AgencyCodeOption>();
        
        if (policy.VRNA__Primary_Producer__c == null || policy.VRNA__Billing_Company__c == null) {
            return options;
        }
        
        try {
            Id employeeAccountId = getEmployeeAccountId(policy.VRNA__Primary_Producer__c);
            if (employeeAccountId == null) {
                return options;
            }
            
            List<Appointment__c> appointments = queryAppointments(
                employeeAccountId, 
                policy.VRNA__Billing_Company__c, 
                policy.VRNA__Policy_Issuing_State_picklist__c
            );
            
            options = buildAppointmentOptions(appointments);
            
        } catch (Exception e) {
            // Re-throw with more context
            throw new AuraHandledException('Error fetching appointment codes: ' + e.getMessage());
        }
        
        return options;
    }
    
    /**
     * @description Get Employee Account linked to Primary Producer
     * @param primaryProducerId The User Id of the primary producer
     * @return Employee Account Id or null if not found
     */
    private static Id getEmployeeAccountId(Id primaryProducerId) {
        List<Account> employeeAccounts = [
            SELECT Id, Name
            FROM Account
            WHERE RecordType.DeveloperName = 'Employee'
            AND VRNA__Producers_User_Record__c = :primaryProducerId
            WITH USER_MODE
            LIMIT 1
        ];
        
        return employeeAccounts.isEmpty() ? null : employeeAccounts[0].Id;
    }
    
    /**
     * @description Query appointments for the given criteria
     * @param employeeAccountId The employee account Id
     * @param billingCarrierId The billing carrier Id
     * @param policyState The policy state (optional)
     * @return List of Appointment records
     */
    private static List<Appointment__c> queryAppointments(Id employeeAccountId, Id billingCarrierId, String policyState) {
        List<Appointment__c> appointments = new List<Appointment__c>();
        
        // Define valid appointment statuses - Successfully completed appointments
        Set<String> validStatuses = new Set<String>{
            'Completed; Appointed',
            'Completed; Just in Time Appointment',
            'Completed; Login Only Sent'
        };
        
        if (String.isNotBlank(policyState)) {
            // Query with state filter
            appointments = [
                SELECT Id, Code__c, Name, State__c, Agent__r.Name, Carrier__r.Name, Carrier_Code__r.Name, Carrier_Appointment_Status__c
                FROM Appointment__c
                WHERE Agent__c = :employeeAccountId
                AND Carrier__c = :billingCarrierId
                AND Carrier_Code__r.Name != null
                AND Carrier_Appointment_Status__c IN :validStatuses
                AND (State__c = null OR State__c INCLUDES (:policyState))
                WITH SECURITY_ENFORCED
            ];
        } else {
            // Query without state filter
            appointments = [
                SELECT Id, Code__c, Name, State__c, Agent__r.Name, Carrier__r.Name, Carrier_Code__r.Name, Carrier_Appointment_Status__c
                FROM Appointment__c
                WHERE Agent__c = :employeeAccountId
                AND Carrier__c = :billingCarrierId
                AND Carrier_Code__r.Name != null
                AND Carrier_Appointment_Status__c IN :validStatuses
                WITH SECURITY_ENFORCED
            ];
        }
        
        return appointments;
    }
    
    /**
     * @description Build agency code options from appointment records
     * @param appointments List of Appointment records
     * @return List of AgencyCodeOption instances
     */
    private static List<RI_AgencyCodeLookupController.AgencyCodeOption> buildAppointmentOptions(List<Appointment__c> appointments) {
        List<RI_AgencyCodeLookupController.AgencyCodeOption> options = new List<RI_AgencyCodeLookupController.AgencyCodeOption>();
        
        for (Appointment__c apt : appointments) {
            String label = buildAppointmentLabel(apt);
            
            options.add(new RI_AgencyCodeLookupController.AgencyCodeOption(
                apt.Id,
                apt.Carrier_Code__r.Name,
                label,
                'Appointment',
                apt.State__c,
                apt.Carrier__r.Name
            ));
        }
        
        return options;
    }
    
    /**
     * @description Build label for appointment option
     * @param apt The Appointment record
     * @return Formatted label string
     */
    private static String buildAppointmentLabel(Appointment__c apt) {
        String label = apt.Carrier_Code__r.Name;
        
        if (String.isNotBlank(apt.Carrier__r.Name)) {
            label += ' - ' + apt.Carrier__r.Name;
        }
        
        return label;
    }
}