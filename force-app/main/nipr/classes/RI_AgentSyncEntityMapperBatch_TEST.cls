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

            RI_AgentSyncLicense syncLicense = new RI_AgentSyncLicense();
            syncLicense.name = 'Test License ' + acc.Name;
            syncLicense.className = 'Class Name';
            syncLicense.expirationDate = '05/05/2024';
            syncLicense.issueDate = '05/05/2024';
            syncLicense.residencyStatus = 'Residency Status';
            syncLicense.status = 'Status';
            syncLicense.terminationDate = '05/05/2024';
            syncLicense.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();
            RI_AgentSyncLineOfAuthority loa = new RI_AgentSyncLineOfAuthority();
            loa.name = 'General Lines';
            loa.issueDate = '05/05/2024';
            loa.status = 'General Lines Status';
            loa.statusDate = '05/05/2024';
            loa.statusReason = 'General Lines Reason';
            loa.stateCode = 'TX';
            syncLicense.lineOfAuthorities.add(loa);

            agentSyncState.licenses = new List<RI_AgentSyncLicense>{ syncLicense };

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

    /**
     * @description Two licenses in one state produce two NIPR license rows (one new insert).
     */
    @isTest
    static void testBatchExecution_multipleLicensesPerState() {
        Account acc = [SELECT Id, Name FROM Account WHERE Name = 'Test Account 0' LIMIT 1];

        RI_AgentSyncLicense first = new RI_AgentSyncLicense();
        first.name = 'Test License ' + acc.Name;
        first.status = 'Active';
        first.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncLicense second = new RI_AgentSyncLicense();
        second.name = 'Second TX License ' + acc.Name;
        second.status = 'Active';
        second.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncState state = new RI_AgentSyncState();
        state.stateCode = 'TX';
        state.licenses = new List<RI_AgentSyncLicense>{ first, second };
        state.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();

        RI_AgentSyncRequest req = new RI_AgentSyncRequest();
        req.accountId = acc.Id;
        req.states = new List<RI_AgentSyncState>{ state };
        req.contactDetail = new RI_AgentSyncContactDetail();
        req.contactDetail.firstName = 'x';
        req.contactDetail.lastName = 'y';
        req.addressDetail = new List<RI_AgentSyncAddressDetail>();

        Test.startTest();
        Database.executeBatch(new RI_AgentSyncEntityMapperBatch(new List<RI_AgentSyncRequest>{ req }));
        Test.stopTest();

        Integer txLicenses = [
            SELECT COUNT()
            FROM NIPR_License__c
            WHERE Employee_Account__c = :acc.Id AND State_Code__c = 'TX'
        ];
        System.assertEquals(2, txLicenses, 'Existing license plus one new license name for same state');
    }

    /**
     * @description When {@code licenses} is omitted, {@code license} is still applied.
     */
    @isTest
    static void testLegacySingleLicenseProperty() {
        Account acc = [SELECT Id, Name FROM Account WHERE Name = 'Test Account 1' LIMIT 1];

        RI_AgentSyncLicense lic = new RI_AgentSyncLicense();
        lic.name = 'Test License ' + acc.Name;
        lic.status = 'Active';
        lic.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncState st = new RI_AgentSyncState();
        st.stateCode = 'TX';
        st.license = lic;
        st.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();

        RI_AgentSyncRequest req = new RI_AgentSyncRequest();
        req.accountId = acc.Id;
        req.states = new List<RI_AgentSyncState>{ st };
        req.contactDetail = new RI_AgentSyncContactDetail();
        req.addressDetail = new List<RI_AgentSyncAddressDetail>();

        Test.startTest();
        Database.executeBatch(new RI_AgentSyncEntityMapperBatch(new List<RI_AgentSyncRequest>{ req }));
        Test.stopTest();

        NIPR_License__c updated = [
            SELECT Id, Status__c
            FROM NIPR_License__c
            WHERE Employee_Account__c = :acc.Id AND Name = :lic.name
            LIMIT 1
        ];
        System.assertEquals('Active', updated.Status__c);
    }

    /**
     * @description Same state, same license number, same class => update existing row (no duplicate).
     */
    @isTest
    static void testLicenseMatch_sameStateClassAndNumber_updatesExisting() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account 2' LIMIT 1];
        NIPR_License__c existing = [
            SELECT Id
            FROM NIPR_License__c
            WHERE Employee_Account__c = :acc.Id
            LIMIT 1
        ];
        existing.Name = 'LIC-MATCH-001';
        existing.State_Code__c = 'TX';
        existing.Class__c = 'Producer';
        existing.Status__c = 'Inactive';
        update existing;

        RI_AgentSyncLicense syncLicense = new RI_AgentSyncLicense();
        syncLicense.name = 'LIC-MATCH-001';
        syncLicense.className = 'Producer';
        syncLicense.stateCode = 'TX';
        syncLicense.status = 'Active';
        syncLicense.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncState state = new RI_AgentSyncState();
        state.stateCode = 'TX';
        state.licenses = new List<RI_AgentSyncLicense>{ syncLicense };
        state.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();

        RI_AgentSyncRequest req = new RI_AgentSyncRequest();
        req.accountId = acc.Id;
        req.states = new List<RI_AgentSyncState>{ state };
        req.contactDetail = new RI_AgentSyncContactDetail();
        req.addressDetail = new List<RI_AgentSyncAddressDetail>();

        Test.startTest();
        Database.executeBatch(new RI_AgentSyncEntityMapperBatch(new List<RI_AgentSyncRequest>{ req }));
        Test.stopTest();

        List<NIPR_License__c> rows = [
            SELECT Id, Status__c
            FROM NIPR_License__c
            WHERE
                Employee_Account__c = :acc.Id
                AND State_Code__c = 'TX'
                AND Name = 'LIC-MATCH-001'
                AND Class__c = 'Producer'
        ];
        System.assertEquals(1, rows.size(), 'Should update the matching license, not insert a duplicate');
        System.assertEquals('Active', rows[0].Status__c);
        System.assertEquals(existing.Id, rows[0].Id);
    }

    /**
     * @description Same state and license number but different class => second NIPR license row.
     */
    @isTest
    static void testLicenseMatch_sameNumberDifferentClass_insertsSecond() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account 3' LIMIT 1];
        NIPR_License__c existing = [
            SELECT Id
            FROM NIPR_License__c
            WHERE Employee_Account__c = :acc.Id
            LIMIT 1
        ];
        existing.Name = 'LIC-DUP-001';
        existing.State_Code__c = 'TX';
        existing.Class__c = 'Producer';
        update existing;

        RI_AgentSyncLicense first = new RI_AgentSyncLicense();
        first.name = 'LIC-DUP-001';
        first.className = 'Producer';
        first.status = 'Active';
        first.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncLicense second = new RI_AgentSyncLicense();
        second.name = 'LIC-DUP-001';
        second.className = 'Adjuster';
        second.status = 'Active';
        second.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncState state = new RI_AgentSyncState();
        state.stateCode = 'TX';
        state.licenses = new List<RI_AgentSyncLicense>{ first, second };
        state.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();

        RI_AgentSyncRequest req = new RI_AgentSyncRequest();
        req.accountId = acc.Id;
        req.states = new List<RI_AgentSyncState>{ state };
        req.contactDetail = new RI_AgentSyncContactDetail();
        req.addressDetail = new List<RI_AgentSyncAddressDetail>();

        Test.startTest();
        Database.executeBatch(new RI_AgentSyncEntityMapperBatch(new List<RI_AgentSyncRequest>{ req }));
        Test.stopTest();

        Integer n = [
            SELECT COUNT()
            FROM NIPR_License__c
            WHERE Employee_Account__c = :acc.Id AND State_Code__c = 'TX' AND Name = 'LIC-DUP-001'
        ];
        System.assertEquals(2, n, 'Two classes for the same license number should yield two rows');
    }

    /**
     * @description LOA rows from sync should get License__c pointing at the parent NIPR license (not arbitrary same-state license).
     */
    @isTest
    static void testLineOfAuthorityLicenseLookup_setFromParentLicense() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account 4' LIMIT 1];

        RI_AgentSyncLicense syncLicense = new RI_AgentSyncLicense();
        syncLicense.name = 'LOA-LINK-001';
        syncLicense.className = 'Producer';
        syncLicense.status = 'Active';
        RI_AgentSyncLineOfAuthority loaDto = new RI_AgentSyncLineOfAuthority();
        loaDto.name = 'Property';
        loaDto.issueDate = '05/05/2024';
        loaDto.status = 'Active';
        loaDto.statusDate = '05/05/2024';
        loaDto.stateCode = 'CO';
        syncLicense.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>{ loaDto };

        RI_AgentSyncState state = new RI_AgentSyncState();
        state.stateCode = 'CO';
        state.licenses = new List<RI_AgentSyncLicense>{ syncLicense };
        state.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();

        RI_AgentSyncRequest req = new RI_AgentSyncRequest();
        req.accountId = acc.Id;
        req.states = new List<RI_AgentSyncState>{ state };
        req.contactDetail = new RI_AgentSyncContactDetail();
        req.addressDetail = new List<RI_AgentSyncAddressDetail>();

        Test.startTest();
        Database.executeBatch(new RI_AgentSyncEntityMapperBatch(new List<RI_AgentSyncRequest>{ req }));
        Test.stopTest();

        NIPR_License__c lic = [
            SELECT Id
            FROM NIPR_License__c
            WHERE
                Employee_Account__c = :acc.Id
                AND State_Code__c = 'CO'
                AND Name = 'LOA-LINK-001'
                AND Class__c = 'Producer'
            LIMIT 1
        ];
        NIPR_Line_of_Authority__c loa = [
            SELECT License__c
            FROM NIPR_Line_of_Authority__c
            WHERE Employee_Account__c = :acc.Id AND State_Code__c = 'CO' AND Name = 'Property'
            LIMIT 1
        ];
        System.assertEquals(lic.Id, loa.License__c, 'LOA should reference the license row from the same sync payload');
    }

    /**
     * @description Two RI_AgentSyncRequest entries for the same account (duplicate payload) must not insert licenses twice.
     */
    @isTest
    static void testDuplicateSyncRequestsSameAccount_noDuplicateLicenses() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account 0' LIMIT 1];

        RI_AgentSyncLicense flAgent = new RI_AgentSyncLicense();
        flAgent.name = 'P187678';
        flAgent.className = 'Agent';
        flAgent.status = 'Active';
        flAgent.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncLicense flCsr = new RI_AgentSyncLicense();
        flCsr.name = 'P187678';
        flCsr.className = 'Customer Service Representative';
        flCsr.status = 'Inactive';
        flCsr.lineOfAuthorities = new List<RI_AgentSyncLineOfAuthority>();

        RI_AgentSyncState flState1 = new RI_AgentSyncState();
        flState1.stateCode = 'FL';
        flState1.licenses = new List<RI_AgentSyncLicense>{ flAgent, flCsr };
        flState1.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();

        RI_AgentSyncState flState2 = new RI_AgentSyncState();
        flState2.stateCode = 'FL';
        flState2.licenses = new List<RI_AgentSyncLicense>{ flAgent, flCsr };
        flState2.carrierAppointments = new List<RI_AgentSyncCarrierAppointment>();

        RI_AgentSyncRequest req1 = new RI_AgentSyncRequest();
        req1.accountId = acc.Id;
        req1.states = new List<RI_AgentSyncState>{ flState1 };
        req1.contactDetail = new RI_AgentSyncContactDetail();
        req1.contactDetail.firstName = 'x';
        req1.contactDetail.lastName = 'y';
        req1.addressDetail = new List<RI_AgentSyncAddressDetail>();

        RI_AgentSyncRequest req2 = new RI_AgentSyncRequest();
        req2.accountId = acc.Id;
        req2.states = new List<RI_AgentSyncState>{ flState2 };
        req2.contactDetail = new RI_AgentSyncContactDetail();
        req2.contactDetail.firstName = 'x';
        req2.contactDetail.lastName = 'y';
        req2.addressDetail = new List<RI_AgentSyncAddressDetail>();

        Test.startTest();
        Database.executeBatch(new RI_AgentSyncEntityMapperBatch(new List<RI_AgentSyncRequest>{ req1, req2 }));
        Test.stopTest();

        Integer flCount = [
            SELECT COUNT()
            FROM NIPR_License__c
            WHERE Employee_Account__c = :acc.Id AND State_Code__c = 'FL'
        ];
        System.assertEquals(
            2,
            flCount,
            'Same account must not create duplicate FL rows when two identical sync requests are batched'
        );
    }
}
