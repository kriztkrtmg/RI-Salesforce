/**
 * @class RI_AgentSyncEntityMapperBatch_TEST
 * @description Test class for RI_AgentSyncEntityMapperBatch
 * @author Binod Mishra
 * @created 2024
 */
@SuppressWarnings('PMD.VariableNamingConventions')
@isTest
public class RI_AgentSyncEntityMapperBatch_TEST {
    /**
     * @description Setup test data
     */
    @testSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>();
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;
        for (Integer i = 0; i < 5; i++) {
            Account acc = new Account(
                Name = 'Test Account ' + i,
                National_Producer_Number__c = '00000' + i,
                RecordTypeId = recordId,
                VRNA__Active__c = 'Yes',
                VRNA__Termination_Date__c = Date.today().addDays(100)
            );
            accounts.add(acc);
        }
        insert accounts;

        List<NIPR_License__c> licenses = new List<NIPR_License__c>();
        for (Account acc : accounts) {
            licenses.add(
                new NIPR_License__c(
                    Name = 'Test License ' + acc.Name,
                    Employee_Account__c = acc.Id,
                    State_Code__c = 'TX'
                )
            );
        }
        insert licenses;

        List<NIPR_Carrier_Appointment__c> carrierAppointments = new List<NIPR_Carrier_Appointment__c>();
        for (NIPR_License__c lic : licenses) {
            carrierAppointments.add(new NIPR_Carrier_Appointment__c(Name = 'Carrier Appointment ' + lic.Name));
        }
        insert carrierAppointments;

        List<NIPR_Line_of_Authority__c> loas = new List<NIPR_Line_of_Authority__c>();
        for (NIPR_License__c lic : licenses) {
            loas.add(new NIPR_Line_of_Authority__c(Name = 'LOA ' + lic.Name));
        }
        insert loas;
    }

    /**
     * @description Tests the batch execution
     * @see RI_AgentSyncEntityMapperBatch
     */
    @isTest
    static void testBatchExecution() {
        List<RI_AgentSyncRequest> agentSyncRequests = new List<RI_AgentSyncRequest>();
        List<Account> testAccounts = [SELECT Id, Name FROM Account LIMIT 5];

        for (Account acc : testAccounts) {
            RI_AgentSyncRequest agentSyncRequest = new RI_AgentSyncRequest();
            agentSyncRequest.accountId = acc.Id;

            List<RI_AgentSyncState> states = new List<RI_AgentSyncState>();
            RI_AgentSyncState agentSyncState = new RI_AgentSyncState();
            agentSyncState.stateCode = 'TX';
            agentSyncState.license = new RI_AgentSyncLicense();
            agentSyncState.license.name = 'License for ' + acc.Name;
            agentSyncState.license.className = 'Class Name';
            agentSyncState.license.expirationDate = '05/05/2024';
            agentSyncState.license.issueDate = '05/05/2024';
            agentSyncState.license.residencyStatus = 'Residency Status';
            agentSyncState.license.status = 'Status';
            agentSyncState.license.terminationDate = '05/05/2024';

            agentSyncState.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();
            RI_AgentSyncCarrierAppointment appointment = new RI_AgentSyncCarrierAppointment();
            appointment.name = 'Carrier for ' + acc.Name;
            appointment.effectiveDate = '05/05/2024';
            appointment.lineOfAuthority = 'LOA ' + acc.Name;
            appointment.renewalDate = '05/05/2024';
            appointment.status = 'Carrier for ' + acc.Name;
            appointment.terminationDate = '05/05/2024';
            appointment.terminationReason = 'Reason ' + acc.Name;
            appointment.stateCode = 'GA';
            agentSyncState.carrierAppointments.add(appointment);

            RI_AgentSyncCarrierAppointment appointment1 = new RI_AgentSyncCarrierAppointment();
            appointment1.name = 'Carrier for ' + acc.Name;
            appointment1.effectiveDate = '05/05/2024';
            appointment1.lineOfAuthority = 'LOA ' + acc.Name;
            appointment1.renewalDate = '05/05/2024';
            appointment1.status = 'Carrier for ' + acc.Name;
            appointment1.terminationDate = '05/05/2024';
            appointment1.terminationReason = 'Reason ' + acc.Name;
            appointment1.stateCode = 'TX';

            agentSyncState.carrierAppointments.add(appointment1);

            agentSyncState.license.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();
            RI_AgentSyncLineOfAuthority loa = new RI_AgentSyncLineOfAuthority();
            loa.name = 'General Lines';
            loa.issueDate = '05/05/2024';
            loa.status = 'General Lines Status';
            loa.statusDate = '05/05/2024';
            loa.statusReason = 'General Lines Reason';
            loa.stateCode = 'TX';
            agentSyncState.license.lineOfAuthorities.add(loa);

            agentSyncRequest.contactDetail = new RI_AgentSyncContactDetail();
            agentSyncRequest.contactDetail.firstName = 'first name';
            agentSyncRequest.contactDetail.lastName = 'last name';
            agentSyncRequest.contactDetail.dateOfBirth = '05/05/2000';

            agentSyncRequest.addressDetail = new List<RI_AgentSyncAddressDetail>();
            RI_AgentSyncAddressDetail address1 = new RI_AgentSyncAddressDetail();
            address1.line1 = '123 Main St';
            address1.city = 'Houston';
            address1.state = 'TX';
            address1.zip = '77001';
            address1.type = 'Business';
            agentSyncRequest.addressDetail.add(address1);

            RI_AgentSyncAddressDetail address2 = new RI_AgentSyncAddressDetail();
            address2.line1 = '123 Main St';
            address2.city = 'Houston';
            address2.state = 'TX';
            address2.zip = '77001';
            address2.type = 'Mailing';
            agentSyncRequest.addressDetail.add(address2);

            RI_AgentSyncAddressDetail address3 = new RI_AgentSyncAddressDetail();
            address3.line1 = '123 Main St';
            address3.city = 'Houston';
            address3.state = 'TX';
            address3.zip = '77001';
            address3.type = 'Residence';
            agentSyncRequest.addressDetail.add(address3);

            states.add(agentSyncState);
            agentSyncRequest.states = states;

            agentSyncRequests.add(agentSyncRequest);
        }

        Test.startTest();
        RI_AgentSyncEntityMapperBatch batch = new RI_AgentSyncEntityMapperBatch(agentSyncRequests);
        Database.executeBatch(batch);
        Test.stopTest();

        List<NIPR_License__c> updatedLicenses = [SELECT Id, Name, Employee_Account__c FROM NIPR_License__c];
        System.assert(!updatedLicenses.isEmpty(), 'Licenses should have been updated or inserted');

        List<Account> updatedAccounts = [SELECT Id, Name, Last_NIPR_Sync_Date__c FROM Account];
        System.assert(!updatedAccounts.isEmpty(), 'Accounts should have been updated');
        System.assertEquals(
            Date.today(),
            updatedAccounts[0].Last_NIPR_Sync_Date__c.date(),
            'Account should have the NIPR last synced date'
        );
        List<NIPR_Carrier_Appointment__c> updatedCarrierAppointments = [
            SELECT Id, Name
            FROM NIPR_Carrier_Appointment__c
        ];
        System.assert(
            !updatedCarrierAppointments.isEmpty(),
            'Carrier Appointments should have been updated or inserted'
        );

        List<NIPR_Line_of_Authority__c> updatedLoas = [SELECT Id, Name FROM NIPR_Line_of_Authority__c];
        System.assert(!updatedLoas.isEmpty(), 'Lines of Authority (LOA) should have been updated or inserted');
    }
}
