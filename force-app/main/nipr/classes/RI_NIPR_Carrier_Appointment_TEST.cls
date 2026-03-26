/**
 * @class RI_NIPR_Carrier_Appointment_TEST
 * @description Test class for RI_NIPR_Carrier_Appointment
 * @author Binod Mishra
 * @created 2024
 */
@SuppressWarnings('PMD.VariableNamingConventions')
@IsTest
public class RI_NIPR_Carrier_Appointment_TEST {
    /**
     * @description Test method for before insert with valid license
     */
    @IsTest
    static void testBeforeInsert_withValidLicense() {
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;

        Account testAccount = new Account(
            Name = 'Test Account',
            National_Producer_Number__c = '00000',
            RecordTypeId = recordId,
            VRNA__Active__c = 'Yes',
            VRNA__Termination_Date__c = Date.today().addDays(100)
        );
        insert testAccount;

        NIPR_License__c testLicense = new NIPR_License__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'CA',
            Status__c = 'Active'
        );
        insert testLicense;

        NIPR_Carrier_Appointment__c testAppointment = new NIPR_Carrier_Appointment__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'CA'
        );

        Test.startTest();
        insert testAppointment;
        Test.stopTest();

        NIPR_Carrier_Appointment__c insertedAppointment = [
            SELECT Id, License__c
            FROM NIPR_Carrier_Appointment__c
            WHERE Id = :testAppointment.Id
        ];

        System.assertNotEquals(null, insertedAppointment.License__c, 'License should be assigned');
        System.assertEquals(
            testLicense.Id,
            insertedAppointment.License__c,
            'Assigned License should match the test license'
        );
    }

    /**
     * @description Test method for before insert without matching license
     */
    @IsTest
    static void testBeforeInsert_withoutMatchingLicense() {
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;
        Account testAccount = new Account(
            Name = 'Test Account',
            National_Producer_Number__c = '000000',
            RecordTypeId = recordId,
            VRNA__Active__c = 'Yes',
            VRNA__Termination_Date__c = Date.today().addDays(100)
        );
        insert testAccount;

        NIPR_Carrier_Appointment__c testAppointment = new NIPR_Carrier_Appointment__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'NY'
        );

        Test.startTest();
        insert testAppointment;
        Test.stopTest();

        NIPR_Carrier_Appointment__c insertedAppointment = [
            SELECT Id, License__c
            FROM NIPR_Carrier_Appointment__c
            WHERE Id = :testAppointment.Id
        ];

        System.assertEquals(
            null,
            insertedAppointment.License__c,
            'No license should be assigned when no matching license exists'
        );
    }

    /**
     * @description Manual insert with multiple licenses in the same state: only License__c is set (first by Name/Id).
     *              Additional per-license rows are created by RI_AgentSyncEntityMapperBatch, not the trigger.
     */
    @IsTest
    static void testBeforeInsert_multipleLicensesSameState_setsFirstLicenseOnly() {
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;
        Account testAccount = new Account(
            Name = 'Test Account Multi Lic',
            National_Producer_Number__c = '900001',
            RecordTypeId = recordId,
            VRNA__Active__c = 'Yes',
            VRNA__Termination_Date__c = Date.today().addDays(100)
        );
        insert testAccount;

        NIPR_License__c licenseA = new NIPR_License__c(
            Name = 'B-License',
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'FL',
            Status__c = 'Active'
        );
        NIPR_License__c licenseZ = new NIPR_License__c(
            Name = 'A-License',
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'FL',
            Status__c = 'Active'
        );
        insert new List<NIPR_License__c>{ licenseA, licenseZ };

        NIPR_Carrier_Appointment__c appt = new NIPR_Carrier_Appointment__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'FL'
        );
        insert appt;

        appt = [SELECT Id, License__c FROM NIPR_Carrier_Appointment__c WHERE Id = :appt.Id];
        System.assertEquals(licenseZ.Id, appt.License__c, 'Should use first license by Name, Id order');

        Integer apptCount = [
            SELECT COUNT()
            FROM NIPR_Carrier_Appointment__c
            WHERE Employee_Account__c = :testAccount.Id AND State_Code__c = 'FL'
        ];
        System.assertEquals(1, apptCount, 'Trigger does not fan out; sync batch creates per-license copies');
    }

    /**
     * @description Single inactive license in state still gets linked; no extra duplicate rows.
     */
    @IsTest
    static void testBeforeInsert_inactiveLicenseStillLinked() {
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;
        Account testAccount = new Account(
            Name = 'Test Inactive',
            National_Producer_Number__c = '900002',
            RecordTypeId = recordId,
            VRNA__Active__c = 'Yes',
            VRNA__Termination_Date__c = Date.today().addDays(100)
        );
        insert testAccount;

        NIPR_License__c lic = new NIPR_License__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'WA',
            Status__c = 'Inactive'
        );
        insert lic;

        NIPR_Carrier_Appointment__c appt = new NIPR_Carrier_Appointment__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'WA'
        );
        insert appt;

        appt = [SELECT License__c FROM NIPR_Carrier_Appointment__c WHERE Id = :appt.Id];
        System.assertEquals(lic.Id, appt.License__c);
        System.assertEquals(
            1,
            [
                SELECT COUNT()
                FROM NIPR_Carrier_Appointment__c
                WHERE Employee_Account__c = :testAccount.Id AND State_Code__c = 'WA'
            ]
        );
    }

    /**
     * @description Test method for before insert with multiple appointments
     */
    @IsTest
    static void testBeforeInsert_withMultipleAppointments() {
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;

        Account account1 = new Account(
            Name = 'Test Account 1',
            National_Producer_Number__c = '000000',
            RecordTypeId = recordId,
            VRNA__Active__c = 'Yes',
            VRNA__Termination_Date__c = Date.today().addDays(100)
        );
        Account account2 = new Account(
            Name = 'Test Account 2',
            National_Producer_Number__c = '000001',
            RecordTypeId = recordId,
            VRNA__Active__c = 'Yes',
            VRNA__Termination_Date__c = Date.today().addDays(100)
        );
        insert new List<Account>{ account1, account2 };

        NIPR_License__c license1 = new NIPR_License__c(
            Employee_Account__c = account1.Id,
            State_Code__c = 'CA',
            Status__c = 'Active'
        );
        NIPR_License__c license2 = new NIPR_License__c(
            Employee_Account__c = account2.Id,
            State_Code__c = 'TX',
            Status__c = 'Active'
        );
        insert new List<NIPR_License__c>{ license1, license2 };

        NIPR_Carrier_Appointment__c appointment1 = new NIPR_Carrier_Appointment__c(
            Employee_Account__c = account1.Id,
            State_Code__c = 'CA'
        );
        NIPR_Carrier_Appointment__c appointment2 = new NIPR_Carrier_Appointment__c(
            Employee_Account__c = account2.Id,
            State_Code__c = 'TX'
        );
        NIPR_Carrier_Appointment__c appointmentWithoutLicense = new NIPR_Carrier_Appointment__c(
            Employee_Account__c = account1.Id,
            State_Code__c = 'NY'
        );

        Test.startTest();
        insert new List<NIPR_Carrier_Appointment__c>{ appointment1, appointment2, appointmentWithoutLicense };
        Test.stopTest();

        List<NIPR_Carrier_Appointment__c> insertedAppointments = [
            SELECT Id, License__c, State_Code__c
            FROM NIPR_Carrier_Appointment__c
            WHERE Id IN :new List<Id>{ appointment1.Id, appointment2.Id, appointmentWithoutLicense.Id }
        ];

        for (NIPR_Carrier_Appointment__c app : insertedAppointments) {
            if (app.State_Code__c == 'CA') {
                System.assertEquals(license1.Id, app.License__c, 'License should be assigned for Account 1 in CA');
            } else if (app.State_Code__c == 'TX') {
                System.assertEquals(license2.Id, app.License__c, 'License should be assigned for Account 2 in TX');
            } else if (app.State_Code__c == 'NY') {
                System.assertEquals(null, app.License__c, 'No license should be assigned for NY');
            }
        }
    }
}
