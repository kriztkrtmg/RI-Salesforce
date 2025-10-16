/**
 * @description Controller for Agency Code lookup component
 * @author Renegade
 * @date 2025-10-14
 */
public without sharing class RI_AgencyCodeLookupController {
    
    /**
     * @description Wrapper class for Agency Code options
     */
    public class AgencyCodeOption {
        @AuraEnabled public String id { get; set; }
        @AuraEnabled public String code { get; set; }
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public String source { get; set; } // 'Appointment' or 'Carrier Code'
        @AuraEnabled public String state { get; set; }
        @AuraEnabled public String carrierName { get; set; }
        
        public AgencyCodeOption(String id, String code, String label, String source, String state, String carrierName) {
            this.id = id;
            this.code = code;
            this.label = label;
            this.source = source;
            this.state = state;
            this.carrierName = carrierName;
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
            // Validate permissions
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Policy object');
            }
            if (!Schema.sObjectType.Account.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Account object');
            }
            if (!Schema.sObjectType.Appointment__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Appointment object');
            }
            if (!Schema.sObjectType.Carrier_Code__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Carrier Code object');
            }
            if (!Schema.sObjectType.Agency__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Agency object');
            }
            
            // Get Policy details
            VRNA__Policy__c policy;
            
            try {
                policy = [
                    SELECT Id,
                        VRNA__Primary_Producer__c,
                        VRNA__Billing_Company__c,
                        VRNA__House__c,
                        VRNA__Branch__c,
                        VRNA__Agency__c,
                        VRNA__Policy_Issuing_State_picklist__c,
                        Billed_Via_Broker__c
                    FROM VRNA__Policy__c
                    WHERE Id = :policyId
                    LIMIT 1
                ];
            } catch (System.QueryException qe) {
                throw new AuraHandledException('Unable to access policy record. Please contact your administrator.');
            }
            
            List<AgencyCodeOption> options = new List<AgencyCodeOption>();
            
            // If House is checked, get codes from Carrier Code object
            if (policy.VRNA__House__c == true) {
                options = getCarrierCodeOptions(policy);
            } 
            // Otherwise, get codes from Appointments based on Primary Producer and Billing Carrier
            else if (policy.VRNA__Primary_Producer__c != null && policy.VRNA__Billing_Company__c != null) {
                options = getAppointmentCodeOptions(policy);
            }
            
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
        
        try {
            // Get Employee Account linked to Primary Producer
            List<Account> employeeAccounts = [
                SELECT Id, Name
                FROM Account
                WHERE RecordType.DeveloperName = 'Employee'
                AND VRNA__Producers_User_Record__c = :policy.VRNA__Primary_Producer__c
                LIMIT 1
            ];
            
            if (employeeAccounts.isEmpty()) {
                return options;
            }
            
            Id employeeAccountId = employeeAccounts[0].Id;
            Id billingCarrierId = policy.VRNA__Billing_Company__c;
            
            // Get Appointments for this Agent, Billing Carrier, and Risk State
            String policyState = policy.VRNA__Policy_Issuing_State_picklist__c;
            
            String query = 'SELECT Id, Code__c, Name, State__c, Agent__r.Name, Carrier__r.Name, Carrier_Code__r.Name ' +
                           'FROM Appointment__c ' +
                           'WHERE Agent__c = :employeeAccountId ' +
                           'AND Carrier__c = :billingCarrierId ' +
                           'AND Carrier_Code__r.Name != null';
            
            // Only add state filter if policy state is not null
            if (String.isNotBlank(policyState)) {
                query += ' AND (State__c = null OR State__c INCLUDES (:policyState))';
            }
            
            List<Appointment__c> appointments = Database.query(query);
            
            for (Appointment__c apt : appointments) {
                String label = apt.Carrier_Code__r.Name;
                String carrierName = apt.Carrier__r.Name;
                String state = apt.State__c;
                
                if (String.isNotBlank(carrierName)) {
                    label += ' - ' + carrierName;
                }
                
                options.add(new AgencyCodeOption(
                    apt.Id,
                    apt.Carrier_Code__r.Name,
                    label,
                    'Appointment',
                    state,
                    carrierName
                ));
            }
            
            return options;
            
        } catch (Exception e) {
            System.debug('Error in getAppointmentCodeOptions: ' + e.getMessage());
            throw e;
        }
    }
    
    /**
     * @description Get agency codes from Carrier Code object based on Agency and Billing Carrier
     * @param policy The Policy record
     * @return List of agency code options from carrier codes
     */
    private static List<AgencyCodeOption> getCarrierCodeOptions(VRNA__Policy__c policy) {
        List<AgencyCodeOption> options = new List<AgencyCodeOption>();
        
        // Find Agency__c record based on VRNA__Branch__c (preferred) or VRNA__Agency__c
        List<Agency__c> agencies = new List<Agency__c>();
        
        // First try to find by Branch (this is the specific agency/location)
        if (String.isNotBlank(policy.VRNA__Branch__c) && Schema.sObjectType.Agency__c.isAccessible()) {
            agencies = [
                SELECT Id, Name, Agency_Type__c
                FROM Agency__c
                WHERE Name = :policy.VRNA__Branch__c
                LIMIT 1
            ];
        }
        
        // If no agency found by branch, try by Agency name
        if (agencies.isEmpty() && String.isNotBlank(policy.VRNA__Agency__c) && Schema.sObjectType.Agency__c.isAccessible()) {
            agencies = [
                SELECT Id, Name, Agency_Type__c
                FROM Agency__c
                WHERE Name = :policy.VRNA__Agency__c
                OR Agency_Type__c = :policy.VRNA__Agency__c
                LIMIT 1
            ];
        }
        
        if (agencies.isEmpty()) {
            return options;
        }
        
        Id agencyId = agencies[0].Id;
        Id billingCarrierId = policy.VRNA__Billing_Company__c;
        
        if (billingCarrierId == null) {
            return options;
        }
        
        // Get Carrier Codes associated with this Agency, Billing Carrier, and Risk State
        String policyState = policy.VRNA__Policy_Issuing_State_picklist__c;
        
        String query = 'SELECT Id, Name, State__c, Agency_code__r.Name, Carrier__r.Name, Code_Type__c, Carrier__c ' +
                       'FROM Carrier_Code__c ' +
                       'WHERE Agency_code__c = :agencyId ' +
                       'AND Carrier__c = :billingCarrierId';
        
        // Only add state filter if policy state is not null
        if (String.isNotBlank(policyState)) {
            query += ' AND (State__c = null OR State__c INCLUDES (:policyState))';
        }
        
        List<Carrier_Code__c> carrierCodes = Database.query(query);
        
        for (Carrier_Code__c cc : carrierCodes) {
            String label = cc.Name;
            String carrierName = cc.Carrier__r.Name;
            String state = cc.State__c;
            
            if (String.isNotBlank(carrierName)) {
                label += ' - ' + carrierName;
            }
            if (String.isNotBlank(cc.Code_Type__c)) {
                label += ' (' + cc.Code_Type__c + ')';
            }
            
            options.add(new AgencyCodeOption(
                cc.Id,
                cc.Name,
                label,
                'Carrier Code',
                state,
                carrierName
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
                    VRNA__Billing_Company__c,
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
            result.put('hasCarrier', policy.VRNA__Billing_Company__c != null);
            result.put('hasProducer', policy.VRNA__Primary_Producer__c != null);
            result.put('isHouse', policy.VRNA__House__c);
            
            return result;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching policy details: ' + e.getMessage());
        }
    }
}

