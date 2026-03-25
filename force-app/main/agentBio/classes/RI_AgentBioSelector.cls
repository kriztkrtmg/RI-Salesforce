/**
 * @description Selector for Account data used by the Agent Bio feature.
 *              Retrieves Employee record type Accounts by npn for bio generation.
 * @author Ranjan Koirala
 */
public with sharing class RI_AgentBioSelector {
    /** @description Employee record type developer name. */
    private static final String EMPLOYEE_RECORD_TYPE = 'Employee';

    /**
     * @description Returns an Employee Account by Id with fields needed for Agent Bio.
     * @param npn National Producer Number.
     * @return Account The Account, or null if not found or not Employee record type.
     */
    public static Account getEmployeeAccountForBio(String npn) {
        if (npn == null) {
            return null;
        }

        List<Account> accounts = [
            SELECT
                Id,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                Residence_Address__City__s,
                Residence_Address__StateCode__s,
                VRNA__License_State__c,
                Years_In_Industry__c,
                VRNA__Target_LOBs__c,
                License_outside_your_resident_state__c,
                Agency__c,
                Certifications__c,
                Community_Involvement__c,
                Approach__c,
                Target_Market__c,
                Lead_Generation_Strategy__c,
                What_Makes_You_a_Great_Insurance_Agent__c,
                Marketing_Niche__c,
                Agent_Bio__c,
                RecordType.DeveloperName
            FROM Account
            WHERE National_Producer_Number__c = :npn AND RecordType.DeveloperName = :EMPLOYEE_RECORD_TYPE
            WITH SYSTEM_MODE
            LIMIT 1
        ];

        return accounts.isEmpty() ? null : accounts[0];
    }
}
