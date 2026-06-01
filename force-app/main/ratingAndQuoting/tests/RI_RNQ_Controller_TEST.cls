@isTest
public class RI_RNQ_Controller_TEST {
    @TestSetup
    static void setupData() {
        Account acct = RI_TestUtility.createAccount('Test Account1');
        Account carrierAcct = RI_TestUtility.createCarrierAccount('Carrier Account');
        Account employeeAcct = RI_TestUtility.createEmployeeAccount('Employee Account', UserInfo.getUserId());
        List<Account> accounts = new List<Account>{ acct, carrierAcct, employeeAcct };
        insert accounts;

        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC';
        insert ledger;

        AcctSeed__Accounting_Variable__c av1 = RI_TestUtility.createAccountingVariable(
            'Renegade Insurance LLC',
            'GL Account Variable 1'
        );
        AcctSeed__Accounting_Variable__c av2 = RI_TestUtility.createAccountingVariable(
            'Platform',
            'GL Account Variable 2'
        );
        List<AcctSeed__Accounting_Variable__c> accountingVariablesToInsert = new List<AcctSeed__Accounting_Variable__c>{
            av1,
            av2
        };
        insert accountingVariablesToInsert;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(acct.Id, 'Quoting', false);
        policy.VRNA__Expiration_Date__c = Date.today().addDays(10);
        policy.VRNA__House__c = true;
        policy.VRNA__Agency__c = 'Renegade Insurance LLC';
        policy.VRNA__Branch__c = 'Platform';
        insert policy;

        Appointment__c appointment = RI_RNQTestUtility.createCarrierAppointment('GA', carrierAcct.Id, employeeAcct.Id);
        appointment.Carrier_Appointment_Status__c = 'Not Started';
        insert appointment;

        Policy_Market_Share__c pms = RI_TestUtility.createPolicyMarketShare(carrierAcct.Id);
        pms.Policy_Type__c = 'Homeowners';
        pms.State__c = 'GA';
        insert pms;

        Carrier_Attribute__c ca = RI_TestUtility.createCarrierAttribute(
            carrierAcct.Id,
            'TRAVELERS',
            'Homeowners',
            'GA'
        );
        ca.Appointment_Status__c = 'Active';
        ca.Source__c = 'Renegade';
        ca.Accepting_Appointment__c = 'Yes';
        insert ca;

        // Active agent license required by Request_Appointment_Pre_Validation flow
        NIPR_License__c license = new NIPR_License__c(
            Employee_Account__c = employeeAcct.Id,
            State_Code__c = 'GA',
            Status__c = 'Active'
        );
        insert license;
    }

    @isTest
    static void testGetLobFromPolicyType() {
        String result = RI_RNQ_Controller.getLobFromPolicyType('Homeowners');
        System.assertEquals('HOME', result, 'Expected LOB for Homeowners to be HOME');
    }

    @isTest
    static void testGetCarriersForStateAndLOB() {
        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(
            Renegade_Base_URL__c = 'https://test.renegade.com'
        );
        insert settings;

        RI_Auth0TokenService.setMockToken('Phoenix', 'test-token');
        Test.setMock(HttpCalloutMock.class, new RI_RNQ_ApiMock.CarrierHttpMock());

        Test.startTest();
        List<RI_CarrierWrapper> carriers = RI_RNQ_Controller.getCarriersForStateAndLOB('HOME', 'FL');
        Test.stopTest();

        System.assertEquals(2, carriers.size(), 'Should return 2 carriers');
    }

    @isTest
    static void testGetCarrierAttribute() {
        RI_RNQ_CarrierAttributeDto dto = RI_TestUtility.createCarrierAttributeDto();

        Test.startTest();
        List<Carrier_Attribute__c> result = RI_RNQ_Controller.getCarrierAttribute(dto);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 carrier attribute to be returned');
    }

    @isTest
    static void testSavePolicyEffectiveDate() {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Agency__c, VRNA__Branch__c FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_RNQ_Controller.savePolicyEffectiveDate(policy.Id, Date.today());
        Test.stopTest();

        VRNA__Policy__c updated = [SELECT VRNA__Effective_Date__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(Date.today(), updated.VRNA__Effective_Date__c, 'Expected effective date to be today');
    }

    @isTest
    static void testCreateQuoteRequestRecord() {
        Account acct = [SELECT Id FROM Account WHERE Name = 'Test Account1' LIMIT 1];
        VRNA__Policy__c policy = [SELECT Id, VRNA__Policy_Type__c FROM VRNA__Policy__c LIMIT 1];
        RI_RNQ_QuoteRequestDto dto = RI_TestUtility.createQuoteRequestDto(policy);

        Test.startTest();
        Id qrId = RI_RNQ_Controller.createQuoteRequestRecord(dto, acct.Id);
        Test.stopTest();

        System.assertNotEquals(null, qrId, 'Quote_Request__c record should be created.');
    }

    @isTest
    static void testCreateAppointmentRequestRecord() {
        Account carrierAcct = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];
        RI_RNQ_RequestObjectDto dto = RI_TestUtility.createAppointmentRequestDto(carrierAcct.Id);

        Test.startTest();
        Id requestId = RI_RNQ_Controller.createAppointmentRequestRecord(dto);
        Test.stopTest();

        System.assertNotEquals(null, requestId, 'Quote_Request__c record should be created.');
    }

    @isTest
    static void testHasBackOfficePermissionTrue() {
        Id permissionSetId = RI_RNQ_QueryHelper.getPermissionSetId('RNG_Back_Office_Permission');

        PermissionSetAssignment addPermission = new PermissionSetAssignment();
        addPermission.AssigneeId = UserInfo.getUserId();
        addPermission.PermissionSetId = permissionSetId;
        insert addPermission;

        Test.startTest();
        Boolean hasPermission = RI_RNQ_Controller.hasBackOfficePermission();
        Test.stopTest();

        System.assertEquals(true, hasPermission, 'Expecting RNG_Back_Office_Permission assignment to User.');
    }

    @isTest
    static void testHasBackOfficePermissionFalse() {
        Test.startTest();
        Boolean hasPermission = RI_RNQ_Controller.hasBackOfficePermission();
        Test.stopTest();

        System.assertEquals(false, hasPermission, 'Expecting RNG_Back_Office_Permission assignment to User.');
    }

    @isTest
    static void testGetCarrierAppointmentRequests() {
        Account carrierAcct = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];

        Test.startTest();
        List<RI_RNQ_AppointmentRequestDto> carrierAppointmentRequests = RI_RNQ_Controller.getCarrierAppointmentRequests(
            new List<String>{ carrierAcct.Id },
            'GA'
        );
        Test.stopTest();

        System.assertEquals(1, carrierAppointmentRequests.size(), 'Expected one RI_RNQ_AppointmentRequestDto record');
        System.assertEquals(
            'In Progress',
            carrierAppointmentRequests[0].appointmentStatus,
            'Appointment status should be In Progress if Appointment record is present & status is Not Started'
        );
        System.assertEquals(
            false,
            carrierAppointmentRequests[0].setRequest,
            'set request flag must be false for In Progress appointment status.'
        );
    }

    @isTest
    static void testGetCarrierAppointmentRequestsAppointed() {
        List<Account> accounts = [
            SELECT Id, RecordType.DeveloperName
            FROM Account
            WHERE RecordType.DeveloperName IN ('Carrier_Broker_Billing_Company', 'Employee')
        ];

        Account carrierAcct;
        Account employeeAcct;

        for (Account acct : accounts) {
            if (acct.RecordType.DeveloperName == 'Carrier_Broker_Billing_Company') {
                carrierAcct = acct;
            } else if (acct.RecordType.DeveloperName == 'Employee') {
                employeeAcct = acct;
            }
        }

        // Safety check
        System.assertNotEquals(null, carrierAcct, 'Carrier account not found');
        System.assertNotEquals(null, employeeAcct, 'Employee account not found');

        Appointment__c appointment = [SELECT Id, Carrier_Appointment_Status__c FROM Appointment__c LIMIT 1];
        appointment.Carrier_Appointment_Status__c = 'Completed; Appointed';
        update appointment;

        Appointment__c appointment2 = RI_RNQTestUtility.createCarrierAppointment('GA', carrierAcct.Id, employeeAcct.Id);
        appointment2.Carrier_Appointment_Status__c = 'Not Started';
        insert appointment2;

        Test.startTest();
        List<RI_RNQ_AppointmentRequestDto> carrierAppointmentRequests = RI_RNQ_Controller.getCarrierAppointmentRequests(
            new List<String>{ carrierAcct.Id },
            'GA'
        );
        Test.stopTest();

        System.assertEquals(1, carrierAppointmentRequests.size(), 'Expected one RI_RNQ_AppointmentRequestDto record');
        System.assertEquals(
            'Appointed',
            carrierAppointmentRequests[0].appointmentStatus,
            'Appointment status should be Appointed for Completed; Appointed carrier appointment status'
        );
        System.assertEquals(
            false,
            carrierAppointmentRequests[0].setRequest,
            'No need to set request for already appointed carrier.'
        );
    }

    @isTest
    static void testGetPolicyMarketShare() {
        // Get carrier account
        Account carrierAcct = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];

        Test.startTest();
        List<Policy_Market_Share__c> results = RI_RNQ_Controller.getPolicyMarketShare(
            new List<String>{ carrierAcct.Id },
            'Homeowners',
            'GA'
        );
        Test.stopTest();

        // Verify results
        System.assertEquals(1, results.size(), 'Expected one Policy Market Share record');
        System.assertEquals(carrierAcct.Id, results[0].Account__c, 'Carrier account should match');
    }

    @isTest
    static void testGetNumberOfCarriersAvailableSuccess() {
        Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c(
            Renegade_Base_URL__c = 'https://test.renegade.com'
        );
        insert settings;

        RI_Auth0TokenService.setMockToken('Phoenix', 'test-token');
        Test.setMock(HttpCalloutMock.class, new RI_RNQ_ApiMock.CarrierHttpMock());
        Test.startTest();
        String numberOfCarriers = RI_RNQ_Controller.getNumberOfCarriersAvailable('Homeowners', 'GA', 'Personal');
        Test.stopTest();

        System.assertNotEquals(null, numberOfCarriers, 'Number of carriers should not be null');
        System.assertEquals(1, Integer.valueOf(numberOfCarriers), 'Number of carrier should be 1');
    }
}
