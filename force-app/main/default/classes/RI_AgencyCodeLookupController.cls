/**
 * @description Controller for Agency Code lookup component
 * @author Renegade
 * @date 2025-10-14
 */
public with sharing class RI_AgencyCodeLookupController {
    
    /**
     * @description Wrapper class for Agency Code options
     */
    public class AgencyCodeOption {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String code { get; set; }
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String source { get; set; } // 'Appointment' or 'Carrier Code'
        
        public AgencyCodeOption(String id, String code, String label, String source) {
            this.id = id;
            this.code = code;
            this.label = label;
            this.source = source;
        }
    }
    
    /**
     * @description Get agency code options based on policy information
     * @param policyId The Policy record Id
     * @return List of agency code options
     */
    @AuraEnabled(cacheable=false)
    public static List<AgencyCodeOption> getAgencyCodeOptions(Id policyId) {
        try {
            System.debug('=== getAgencyCodeOptions called for policyId: ' + policyId);
            
            // Validate permissions
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
                !Schema.sObjectType.Account.isAccessible() ||
                !Schema.sObjectType.Appointment__c.isAccessible() ||
                !Schema.sObjectType.Carrier_Code__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access required objects');
            }
            
                // Get Policy details
                VRNA__Policy__c policy = [
                    SELECT Id,
                           VRNA__Primary_Producer__c,
                           VRNA__Issuing_Carrier__c,
                           VRNA__House__c,
                           VRNA__Branch__c,
                           VRNA__Agency__c,
                           VRNA__Policy_Issuing_State_picklist__c,
                           Billed_Via_Broker__c
                    FROM VRNA__Policy__c
                    WHERE Id = :policyId
                    LIMIT 1
                ];
            
            System.debug('Policy Details:');
            System.debug('  Primary Producer: ' + policy.VRNA__Primary_Producer__c);
            System.debug('  Issuing Carrier: ' + policy.VRNA__Issuing_Carrier__c);
            System.debug('  House: ' + policy.VRNA__House__c);
            System.debug('  Branch: ' + policy.VRNA__Branch__c);
            System.debug('  Agency: ' + policy.VRNA__Agency__c);
            System.debug('  Risk State: ' + policy.VRNA__Policy_Issuing_State_picklist__c);
            
            List<AgencyCodeOption> options = new List<AgencyCodeOption>();
            
            // If House is checked, get codes from Carrier Code object
            if (policy.VRNA__House__c == true) {
                System.debug('Getting Carrier Code options (House policy)');
                options = getCarrierCodeOptions(policy);
            } 
            // Otherwise, get codes from Appointments based on Primary Producer and Billing Carrier
            else if (policy.VRNA__Primary_Producer__c != null && policy.VRNA__Issuing_Carrier__c != null) {
                System.debug('Getting Appointment options (Non-House policy)');
                options = getAppointmentCodeOptions(policy);
            } else {
                System.debug('No options retrieved - conditions not met');
                System.debug('  House__c: ' + policy.VRNA__House__c);
                System.debug('  Primary_Producer__c: ' + policy.VRNA__Primary_Producer__c);
                System.debug('  Issuing_Carrier__c: ' + policy.VRNA__Issuing_Carrier__c);
            }
            
            System.debug('Total options found: ' + options.size());
            System.debug('Options: ' + options);
            
            return options;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching agency codes: ' + e.getMessage());
        }
    }
    
    /**
     * @description Get agency codes from Appointment records based on Primary Producer and Billing Carrier
     * @param policy The Policy record
     * @return List of agency code options from appointments
     */
    private static List<AgencyCodeOption> getAppointmentCodeOptions(VRNA__Policy__c policy) {
        List<AgencyCodeOption> options = new List<AgencyCodeOption>();
        
        System.debug('  === getAppointmentCodeOptions called');
        System.debug('  Searching for Employee Account with Producer User: ' + policy.VRNA__Primary_Producer__c);
        
        // Get Employee Account linked to Primary Producer
        List<Account> employeeAccounts = [
            SELECT Id, Name
            FROM Account
            WHERE Type = 'Employee' 
            AND VRNA__Producers_User_Record__c = :policy.VRNA__Primary_Producer__c
            LIMIT 1
        ];
        
        System.debug('  Employee Accounts found: ' + employeeAccounts.size());
        if (!employeeAccounts.isEmpty()) {
            System.debug('  Employee Account: ' + employeeAccounts[0].Name + ' (' + employeeAccounts[0].Id + ')');
        }
        
        if (employeeAccounts.isEmpty()) {
            System.debug('  No Employee Account found - returning empty list');
            return options;
        }
        
        Id employeeAccountId = employeeAccounts[0].Id;
        
        // Get Appointments for this Agent, Billing Carrier, and Risk State
        System.debug('  Searching for Appointments:');
        System.debug('    Agent__c = ' + employeeAccountId);
        System.debug('    Carrier__c = ' + policy.VRNA__Issuing_Carrier__c);
        System.debug('    Risk State = ' + policy.VRNA__Policy_Issuing_State_picklist__c);
        
        List<Appointment__c> appointments = [
            SELECT Id, Code__c, Name, State__c,
                   Agent__r.Name,
                   Carrier__r.Name,
                   Carrier_Code__r.Name
            FROM Appointment__c
            WHERE Agent__c = :employeeAccountId
            AND Carrier__c = :policy.VRNA__Issuing_Carrier__c
            AND Carrier_Code__r.Name != null
            AND (State__c = null OR State__c INCLUDES (:policy.VRNA__Policy_Issuing_State_picklist__c))
        ];
        
        System.debug('  Appointments found: ' + appointments.size());
        
        for (Appointment__c apt : appointments) {
            System.debug('    Appointment: Carrier Code=' + apt.Carrier_Code__r.Name + ', Carrier=' + apt.Carrier__r.Name + ' (State: ' + apt.State__c + ')');
            String label = apt.Carrier_Code__r.Name;
            if (String.isNotBlank(apt.Carrier__r.Name)) {
                label += ' - ' + apt.Carrier__r.Name;
            }
            options.add(new AgencyCodeOption(
                apt.Id,
                apt.Carrier_Code__r.Name,
                label,
                'Appointment'
            ));
        }
        
        return options;
    }
    
    /**
     * @description Get agency codes from Carrier Code object based on Agency and Billing Carrier
     * @param policy The Policy record
     * @return List of agency code options from carrier codes
     */
    private static List<AgencyCodeOption> getCarrierCodeOptions(VRNA__Policy__c policy) {
        List<AgencyCodeOption> options = new List<AgencyCodeOption>();
        
        // Find Agency__c record based on VRNA__Agency__c picklist value or VRNA__Branch__c
        List<Agency__c> agencies = new List<Agency__c>();
        
        if (String.isNotBlank(policy.VRNA__Agency__c) && Schema.sObjectType.Agency__c.isAccessible()) {
            agencies = [
                SELECT Id, Name
                FROM Agency__c
                WHERE Name = :policy.VRNA__Agency__c
                LIMIT 1
            ];
        }
        
        // If no agency found by name, try by branch
        if (agencies.isEmpty() && String.isNotBlank(policy.VRNA__Branch__c) && Schema.sObjectType.Agency__c.isAccessible()) {
            agencies = [
                SELECT Id, Name
                FROM Agency__c
                WHERE Name = :policy.VRNA__Branch__c
                OR Agency_Type__c = :policy.VRNA__Branch__c
                LIMIT 1
            ];
        }
        
        if (agencies.isEmpty()) {
            return options;
        }
        
        Id agencyId = agencies[0].Id;
        
            // Get Carrier Codes associated with this Agency, Billing Carrier, and Risk State
            List<Carrier_Code__c> carrierCodes = [
                SELECT Id, Name, State__c,
                       Agency_code__r.Name,
                       Carrier__r.Name,
                       Code_Type__c
                FROM Carrier_Code__c
                WHERE Agency_code__c = :agencyId
                AND Carrier__c = :policy.VRNA__Issuing_Carrier__c
                AND (State__c = null OR State__c INCLUDES (:policy.VRNA__Policy_Issuing_State_picklist__c))
            ];
        
        for (Carrier_Code__c cc : carrierCodes) {
            System.debug('    Carrier Code: ' + cc.Name + ' - ' + cc.Carrier__r.Name + ' (State: ' + cc.State__c + ')');
            String label = cc.Name;
            if (String.isNotBlank(cc.Carrier__r.Name)) {
                label += ' - ' + cc.Carrier__r.Name;
            }
            if (String.isNotBlank(cc.Code_Type__c)) {
                label += ' (' + cc.Code_Type__c + ')';
            }
            options.add(new AgencyCodeOption(
                cc.Id,
                cc.Name,
                label,
                'Carrier Code'
            ));
        }
        
        return options;
    }
    
    /**
     * @description Save agency code to Policy
     * @param policyId The Policy record Id
     * @param agencyCode The agency code to save
     */
    @AuraEnabled
    public static void saveAgencyCode(Id policyId, String agencyCode) {
        try {
            if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                throw new AuraHandledException('Insufficient permissions to update Policy records');
            }
            
            VRNA__Policy__c policy = new VRNA__Policy__c(
                Id = policyId,
                VRNA__Agency_Code__c = agencyCode
            );
            
            update policy;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error saving agency code: ' + e.getMessage());
        }
    }
    
    /**
     * @description Get current policy details for component initialization
     * @param policyId The Policy record Id
     * @return Map containing policy details
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getPolicyDetails(Id policyId) {
        try {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Policy records');
            }
            
            VRNA__Policy__c policy = [
                SELECT Id, 
                       VRNA__Agency_Code__c,
                       Billed_Via_Broker__c,
                       VRNA__Primary_Producer__c,
                       VRNA__Issuing_Carrier__c,
                       VRNA__House__c,
                       VRNA__Agency__c,
                       VRNA__Branch__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];
            
            Map<String, Object> result = new Map<String, Object>();
            result.put('agencyCode', policy.VRNA__Agency_Code__c);
            result.put('billedViaBroker', policy.Billed_Via_Broker__c);
            result.put('isRequired', !policy.Billed_Via_Broker__c);
            result.put('hasCarrier', policy.VRNA__Issuing_Carrier__c != null);
            result.put('hasProducer', policy.VRNA__Primary_Producer__c != null);
            result.put('isHouse', policy.VRNA__House__c);
            
            return result;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching policy details: ' + e.getMessage());
        }
    }
}

