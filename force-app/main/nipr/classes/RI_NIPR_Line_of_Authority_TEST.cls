/**
 * @class RI_NIPR_Line_of_Authority_TEST
 * @description Test class for RI_NIPR_Line_of_Authority
 * @author Binod Mishra
 * @created 2024
 */
@SuppressWarnings('PMD.MethodNamingConventions')
@IsTest
public class RI_NIPR_Line_of_Authority_TEST {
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

        NIPR_License__c testLicense = new NIPR_License__c(Employee_Account__c = testAccount.Id, State_Code__c = 'CA');
        insert testLicense;

        NIPR_Line_of_Authority__c loa = new NIPR_Line_of_Authority__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'CA'
        );

        Test.startTest();
        insert loa;
        Test.stopTest();

        NIPR_Line_of_Authority__c insertedLOA = [
            SELECT Id, License__c
            FROM NIPR_Line_of_Authority__c
            WHERE Id = :loa.Id
        ];

        System.assertNotEquals(null, insertedLOA.License__c, 'License should be assigned');
        System.assertEquals(testLicense.Id, insertedLOA.License__c, 'Assigned License should match the test license');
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

        NIPR_Line_of_Authority__c testLOA = new NIPR_Line_of_Authority__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'NY'
        );

        Test.startTest();
        insert testLOA;
        Test.stopTest();

        NIPR_Line_of_Authority__c insertedOA = [
            SELECT Id, License__c
            FROM NIPR_Line_of_Authority__c
            WHERE Id = :testLOA.Id
        ];

        System.assertEquals(
            null,
            insertedOA.License__c,
            'No license should be assigned when no matching license exists'
        );
    }

    /**
     * @description Test method for before insert with multiple LOAs
     */
    @IsTest
    static void testBeforeInsert_withMultipleLOAs() {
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

        NIPR_License__c license1 = new NIPR_License__c(Employee_Account__c = account1.Id, State_Code__c = 'CA');
        NIPR_License__c license2 = new NIPR_License__c(Employee_Account__c = account2.Id, State_Code__c = 'TX');
        insert new List<NIPR_License__c>{ license1, license2 };

        NIPR_Line_of_Authority__c loa1 = new NIPR_Line_of_Authority__c(
            Employee_Account__c = account1.Id,
            State_Code__c = 'CA'
        );
        NIPR_Line_of_Authority__c loa2 = new NIPR_Line_of_Authority__c(
            Employee_Account__c = account2.Id,
            State_Code__c = 'TX'
        );
        NIPR_Line_of_Authority__c loa3 = new NIPR_Line_of_Authority__c(
            Employee_Account__c = account1.Id,
            State_Code__c = 'NY'
        );

        Test.startTest();
        insert new List<NIPR_Line_of_Authority__c>{ loa1, loa2, loa3 };
        Test.stopTest();

        List<NIPR_Line_of_Authority__c> insertedLOAs = [
            SELECT Id, License__c, State_Code__c
            FROM NIPR_Line_of_Authority__c
            WHERE Id IN :new List<Id>{ loa1.Id, loa2.Id, loa3.Id }
        ];

        for (NIPR_Line_of_Authority__c app : insertedLOAs) {
            if (app.State_Code__c == 'CA') {
                System.assertEquals(license1.Id, app.License__c, 'License should be assigned for Account 1 in CA');
            } else if (app.State_Code__c == 'TX') {
                System.assertEquals(license2.Id, app.License__c, 'License should be assigned for Account 2 in TX');
            } else if (app.State_Code__c == 'NY') {
                System.assertEquals(null, app.License__c, 'No license should be assigned for NY');
            }
        }
    }

    /**
     * @description When multiple licenses exist for the same account+state, insert must not overwrite an explicit License__c.
     */
    @IsTest
    static void testBeforeInsert_preservesExplicitLicenseWhenMultiplePerState() {
        Id recordId = [SELECT Id FROM RecordType WHERE DeveloperName = 'Employee' LIMIT 1].Id;
        Account testAccount = new Account(
            Name = 'Multi-License Account',
            National_Producer_Number__c = '900099',
            RecordTypeId = recordId,
            VRNA__Active__c = 'Yes',
            VRNA__Termination_Date__c = Date.today().addDays(100)
        );
        insert testAccount;

        NIPR_License__c licenseA = new NIPR_License__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'FL',
            Class__c = 'Agent',
            Name = 'LIC-A'
        );
        NIPR_License__c licenseB = new NIPR_License__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'FL',
            Class__c = 'CSR',
            Name = 'LIC-B'
        );
        insert new List<NIPR_License__c>{ licenseA, licenseB };

        NIPR_Line_of_Authority__c loa = new NIPR_Line_of_Authority__c(
            Employee_Account__c = testAccount.Id,
            State_Code__c = 'FL',
            Name = 'General Lines',
            License__c = licenseB.Id
        );

        Test.startTest();
        insert loa;
        Test.stopTest();

        NIPR_Line_of_Authority__c inserted = [SELECT Id, License__c FROM NIPR_Line_of_Authority__c WHERE Id = :loa.Id];
        System.assertEquals(
            licenseB.Id,
            inserted.License__c,
            'Explicit license link must not be replaced by account+state fallback'
        );
    }
}
