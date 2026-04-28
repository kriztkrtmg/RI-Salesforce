/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 04-23-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
public class RI_PolicyRenewalReminderScheduler_TEST {
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    @IsTest
    static void testFailedTosendRenewalReminderEmail() {
        List<VRNA__Policy__c> policiesToInsert = new List<VRNA__Policy__c>();

        // Create Accounts
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        Account testAccount2 = RI_TestUtility.createAccountCL('Test Account2');
        testAccount2.VRNA__Email__c = 'testaccount2@email.com';
        testAccount2.Phone = '9878746718';
        testAccount2.Automated_Insured_Communication__c = true;
        insert testAccount2;

        Account testAccount3 = RI_TestUtility.createAccountCL('Test Account3');
        testAccount3.Automated_Insured_Communication__c = true;
        insert testAccount3;

        List<Contact> contacts = [SELECT Id FROM Contact WHERE accountId = :testAccount2.Id];

        for (Contact contact : contacts) {
            contact.accountId = null;
        }
        update contacts;

        OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

        // Create an Account Manager (User)
        User accountManager1 = RI_TestUtility.createUser('Test', 'User', profileId);
        accountManager1.Username = 'test.test@renegadeinsurance.com.test';
        accountManager1.Email = addresses[0].Address;
        accountManager1.VRNA__Account_Manager__c = true;
        accountManager1.Id = null;

        insert accountManager1;

        User accountManager2 = RI_TestUtility.createUser('Test', 'User2', profileId);
        accountManager2.Username = 'test.test2@renegadeinsurance.com.test';
        accountManager2.Email = 'test.test2@renegadeinsurance.com';
        accountManager2.VRNA__Account_Manager__c = true;
        accountManager2.Id = null;

        insert accountManager2;

        User accountManager3 = RI_TestUtility.createUser('Test', 'User3', profileId);
        accountManager3.Username = 'test.test3@renegadeinsurance.com.test';
        accountManager3.Email = 'test.test3@renegadeinsurance.com';
        accountManager3.VRNA__Account_Manager__c = true;
        accountManager3.Id = null;

        insert accountManager3;

        List<User> accountManagerUser = [SELECT Id, X18_Digit_ID__c FROM User WHERE ID = :accountManager3.Id LIMIT 1];

        Account employeeAccount = RI_TestUtility.createAccountCL('Test Employee account');
        employeeAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        employeeAccount.VRNA__Termination_Date__c = Date.today().addDays(360);
        employeeAccount.VRNA__Active_Employee__c = true;
        employeeAccount.VRNA__Producers_User_Record__c = accountManagerUser[0].X18_Digit_ID__c;
        employeeAccount.Is_Self_Service_Producer__c = true;
        employeeAccount.Automated_Insured_Communication__c = false; // This will prevent emails from being sent

        insert employeeAccount;

        // Failed email test: where commercial line missing contact
        VRNA__Policy__c testPolicy1 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy1.VRNA__Expiration_Date__c = Date.today().addDays(90);
        testPolicy1.VRNA__Account__c = testAccount2.Id;
        testPolicy1.VRNA__Account_Manager__c = accountManager1.Id;
        testPolicy1.VRNA__Agency__c = null;
        testPolicy1.VRNA__Branch__c = null;
        testPolicy1.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_P_and_C')
            .getRecordTypeId();
        testPolicy1.VRNA__Department__c = 'Commercial';
        testPolicy1.VRNA__Policy_Type__c = 'Commercial Fire';
        testPolicy1.Id = null;

        policiesToInsert.add(testPolicy1);

        // Failed email test: where commercial line having 60 days expiration date instead 90 days
        VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy2.VRNA__Expiration_Date__c = Date.today().addDays(60);
        testPolicy2.VRNA__Account__c = testAccount3.Id;
        testPolicy2.VRNA__Account_Manager__c = accountManager1.Id;
        testPolicy2.VRNA__Agency__c = null;
        testPolicy2.VRNA__Branch__c = null;
        testPolicy2.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_P_and_C')
            .getRecordTypeId();
        testPolicy2.VRNA__Department__c = 'Commercial';
        testPolicy2.VRNA__Policy_Type__c = 'Commercial Fire';
        testPolicy2.Id = null;

        policiesToInsert.add(testPolicy2);

        // Failed email test: where policy status is cancelled
        VRNA__Policy__c testPolicy3 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy3.VRNA__Expiration_Date__c = Date.today().addDays(60);
        testPolicy3.VRNA__Account__c = testAccount.Id;
        testPolicy3.VRNA__Account_Manager__c = accountManager1.Id;
        testPolicy3.VRNA__Agency__c = null;
        testPolicy3.VRNA__Branch__c = null;
        testPolicy3.VRNA__Status__c = 'Cancelled';
        testPolicy3.VRNA__Department__c = 'Personal';
        testPolicy3.Lost_Reason__c = 'Renovation Completed';
        testPolicy3.Id = null;

        policiesToInsert.add(testPolicy3);

        // Failed email test: where Is_Self_Service_Producer__c is true
        VRNA__Policy__c testPolicy4 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy4.VRNA__Expiration_Date__c = Date.today().addDays(60);
        testPolicy4.VRNA__Account__c = testAccount.Id;
        testPolicy4.VRNA__Account_Manager__c = accountManager3.Id;
        testPolicy4.VRNA__Agency__c = null;
        testPolicy4.VRNA__Branch__c = null;
        testPolicy4.VRNA__Department__c = 'Personal';
        testPolicy4.Id = null;

        policiesToInsert.add(testPolicy4);

        // Failed email test: where commercial line missing account manager
        VRNA__Policy__c testPolicy5 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy5.VRNA__Expiration_Date__c = Date.today().addDays(90);
        testPolicy5.VRNA__Account__c = testAccount3.Id;
        testPolicy5.VRNA__Agency__c = null;
        testPolicy5.VRNA__Branch__c = null;
        testPolicy5.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_P_and_C')
            .getRecordTypeId();
        testPolicy5.VRNA__Department__c = 'Commercial';
        testPolicy5.VRNA__Policy_Type__c = 'Commercial Fire';
        testPolicy5.Id = null;

        policiesToInsert.add(testPolicy5);

        insert policiesToInsert;

        Test.startTest();

        // Start the batch process
        RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
        Database.executeBatch(batch);

        Test.stopTest();

        List<VRNA__Policy__c> testPolicies = [SELECT Id FROM VRNA__Policy__c];
        System.assertEquals(5, testPolicies.size(), '5 policies should have been created');

        // Assert that the email messages were sent
        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(0, sentEmails.size(), 'No email should have been sent');
    }

    @IsTest
    static void testSeceedTosendRenewalReminderEmail() {
        List<VRNA__Policy__c> policiesToInsert = new List<VRNA__Policy__c>();

        // Create Accounts
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        Account testAccount1 = RI_TestUtility.createAccountCL('Test Account1');
        testAccount1.Automated_Insured_Communication__c = true;
        insert testAccount1;

        Account employeeAccount = RI_TestUtility.createAccountCL('Test Employee account');
        employeeAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        employeeAccount.VRNA__Termination_Date__c = Date.today().addDays(360);
        employeeAccount.VRNA__Active_Employee__c = true;
        employeeAccount.Automated_Insured_Communication__c = true; // This will allow emails to be sent
        insert employeeAccount;

        OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

        // Create an Account Manager (User)
        User accountManager1 = RI_TestUtility.createUser('Test', 'UserA', profileId);
        accountManager1.Username = 'test.test@renegadeinsurance.com.test';
        accountManager1.Email = addresses[0].Address;
        accountManager1.VRNA__Account_Manager__c = true;
        accountManager1.Id = null;

        insert accountManager1;

        List<User> accountManagerUser = [SELECT Id, X18_Digit_ID__c FROM User WHERE ID = :accountManager1.Id LIMIT 1];

        employeeAccount.VRNA__Producers_User_Record__c = accountManagerUser[0].X18_Digit_ID__c;
        employeeAccount.Is_Self_Service_Producer__c = false; // This will allow emails to be sent
        update employeeAccount;

        Agency_Meta__c branch = new Agency_Meta__c(Agency_Name__c = 'Test Branch', Insured_Communication__c = true);
        insert branch;

        // Policy test that will send an email
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
        testPolicy.VRNA__Account__c = testAccount.Id;
        testPolicy.VRNA__Account_Manager__c = accountManager1.Id;
        testPolicy.VRNA__Primary_Producer__c = accountManager1.Id;
        testPolicy.VRNA__Agency__c = null;
        testPolicy.VRNA__Branch__c = null;
        testPolicy.Related_Branch__c = branch.Id;
        testPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();
        testPolicy.VRNA__Department__c = 'Personal';
        testPolicy.Payment_Type__c = 'ACH / EFT';
        testPolicy.Pay_Mode__c = 'Manual';
        testPolicy.Id = null;

        policiesToInsert.add(testPolicy);

        // Success email test: Email should be sent
        VRNA__Policy__c testPolicy2 = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy2.VRNA__Expiration_Date__c = Date.today().addDays(90);
        testPolicy2.VRNA__Account__c = testAccount1.Id;
        testPolicy2.VRNA__Account_Manager__c = accountManager1.Id;
        testPolicy2.VRNA__Primary_Producer__c = accountManager1.Id;
        testPolicy2.VRNA__Agency__c = null;
        testPolicy2.VRNA__Branch__c = null;
        testPolicy2.Related_Branch__c = branch.Id;
        testPolicy2.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_P_and_C')
            .getRecordTypeId();
        testPolicy2.VRNA__Department__c = 'Commercial';
        testPolicy2.VRNA__Policy_Type__c = 'Commercial Fire';
        testPolicy2.Payment_Type__c = 'ACH / EFT';
        testPolicy2.Pay_Mode__c = 'Manual';
        testPolicy2.Id = null;

        policiesToInsert.add(testPolicy2);

        insert policiesToInsert;

        Test.startTest();

        // Start the batch process
        RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
        Database.executeBatch(batch);

        Test.stopTest();

        List<VRNA__Policy__c> testPolicies = [SELECT Id FROM VRNA__Policy__c];
        System.assertEquals(2, testPolicies.size(), '2 policies should have been created');

        // Assert that the email messages were sent (non-Platform branch policies)
        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(2, sentEmails.size(), '2 emails should have been sent');
    }

    @IsTest
    static void testAutopayPoliciesExcluded() {
        // Create Account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        Account employeeAccount = RI_TestUtility.createAccountCL('Test Employee account');
        employeeAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        employeeAccount.VRNA__Termination_Date__c = Date.today().addDays(360);
        employeeAccount.VRNA__Active_Employee__c = true;
        employeeAccount.Automated_Insured_Communication__c = true;
        insert employeeAccount;

        OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

        User accountManager1 = RI_TestUtility.createUser('Test', 'UserAP', profileId);
        accountManager1.Username = 'test.autopay@renegadeinsurance.com.test';
        accountManager1.Email = addresses[0].Address;
        accountManager1.VRNA__Account_Manager__c = true;
        accountManager1.Id = null;
        insert accountManager1;

        List<User> accountManagerUser = [SELECT Id, X18_Digit_ID__c FROM User WHERE ID = :accountManager1.Id LIMIT 1];

        employeeAccount.VRNA__Producers_User_Record__c = accountManagerUser[0].X18_Digit_ID__c;
        employeeAccount.Is_Self_Service_Producer__c = false;
        update employeeAccount;

        Agency_Meta__c branch = new Agency_Meta__c(Agency_Name__c = 'Test Branch AP', Insured_Communication__c = true);
        insert branch;

        // Autopay Personal policy — should be excluded by the new Pay_Mode__c filter
        VRNA__Policy__c autopayPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        autopayPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
        autopayPolicy.VRNA__Account__c = testAccount.Id;
        autopayPolicy.VRNA__Account_Manager__c = accountManager1.Id;
        autopayPolicy.VRNA__Primary_Producer__c = accountManager1.Id;
        autopayPolicy.VRNA__Agency__c = null;
        autopayPolicy.VRNA__Branch__c = null;
        autopayPolicy.Related_Branch__c = branch.Id;
        autopayPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();
        autopayPolicy.VRNA__Department__c = 'Personal';
        autopayPolicy.Payment_Type__c = 'ACH / EFT';
        autopayPolicy.Pay_Mode__c = 'Autopay';
        autopayPolicy.Id = null;
        insert autopayPolicy;

        Test.startTest();
        RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
        Database.executeBatch(batch);
        Test.stopTest();

        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(0, sentEmails.size(), 'No email should be sent for Autopay policies');
    }

    @IsTest
    static void testPlatformBranchPoliciesExcluded() {
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        Account employeeAccount = RI_TestUtility.createAccountCL('Test Employee account');
        employeeAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        employeeAccount.VRNA__Termination_Date__c = Date.today().addDays(360);
        employeeAccount.VRNA__Active_Employee__c = true;
        employeeAccount.Automated_Insured_Communication__c = true;
        insert employeeAccount;

        OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

        User accountManager1 = RI_TestUtility.createUser('Test', 'UserPL', profileId);
        accountManager1.Username = 'test.platform@renegadeinsurance.com.test';
        accountManager1.Email = addresses[0].Address;
        accountManager1.VRNA__Account_Manager__c = true;
        accountManager1.Id = null;
        insert accountManager1;

        List<User> accountManagerUser = [SELECT Id, X18_Digit_ID__c FROM User WHERE ID = :accountManager1.Id LIMIT 1];

        employeeAccount.VRNA__Producers_User_Record__c = accountManagerUser[0].X18_Digit_ID__c;
        employeeAccount.Is_Self_Service_Producer__c = false;
        update employeeAccount;

        Agency_Meta__c branch = new Agency_Meta__c(Agency_Name__c = 'Platform', Insured_Communication__c = true);
        insert branch;

        VRNA__Policy__c platformPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        platformPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
        platformPolicy.VRNA__Account__c = testAccount.Id;
        platformPolicy.VRNA__Account_Manager__c = accountManager1.Id;
        platformPolicy.VRNA__Primary_Producer__c = accountManager1.Id;
        platformPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
        platformPolicy.VRNA__Branch__c = 'Platform';
        platformPolicy.Related_Branch__c = branch.Id;
        platformPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();
        platformPolicy.VRNA__Department__c = 'Personal';
        platformPolicy.Payment_Type__c = 'ACH / EFT';
        platformPolicy.Pay_Mode__c = 'Manual';
        platformPolicy.Id = null;
        insert platformPolicy;

        Test.startTest();
        RI_PolicyRenewalReminderScheduler batch = new RI_PolicyRenewalReminderScheduler();
        Database.executeBatch(batch);
        Test.stopTest();

        List<EmailMessage> sentEmails = [SELECT Id FROM EmailMessage];
        System.assertEquals(0, sentEmails.size(), 'No email should be sent for Platform branch policies');
    }

    @IsTest
    static void testDebugQuery() {
        // Create test data similar to the success test
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Automated_Insured_Communication__c = true;
        insert testAccount;

        Account employeeAccount = RI_TestUtility.createAccountCL('Test Employee account');
        employeeAccount.RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Employee')
            .getRecordTypeId();
        employeeAccount.VRNA__Termination_Date__c = Date.today().addDays(360);
        employeeAccount.VRNA__Active_Employee__c = true;
        employeeAccount.Automated_Insured_Communication__c = true;
        insert employeeAccount;

        OrgWideEmailAddress[] addresses = [SELECT Id, Address FROM OrgWideEmailAddress LIMIT 1];

        User accountManager1 = RI_TestUtility.createUser('Test', 'UserA', profileId);
        accountManager1.Username = 'test.test@renegadeinsurance.com.test';
        accountManager1.Email = addresses[0].Address;
        accountManager1.VRNA__Account_Manager__c = true;
        accountManager1.Id = null;
        insert accountManager1;

        List<User> accountManagerUser = [SELECT Id, X18_Digit_ID__c FROM User WHERE ID = :accountManager1.Id LIMIT 1];

        employeeAccount.VRNA__Producers_User_Record__c = accountManagerUser[0].X18_Digit_ID__c;
        employeeAccount.Is_Self_Service_Producer__c = false;
        update employeeAccount;

        // Create a policy that should be picked up by the query
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
        testPolicy.VRNA__Account__c = testAccount.Id;
        testPolicy.VRNA__Account_Manager__c = accountManager1.Id;
        testPolicy.VRNA__Primary_Producer__c = accountManager1.Id;
        testPolicy.VRNA__Agency__c = null;
        testPolicy.VRNA__Branch__c = null;
        testPolicy.RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();
        testPolicy.VRNA__Department__c = 'Personal';
        testPolicy.Payment_Type__c = 'ACH / EFT';
        testPolicy.Pay_Mode__c = 'Manual';
        testPolicy.Id = null;
        insert testPolicy;

        // Debug: Check what policies are returned by the query
        List<VRNA__Policy__c> queriedPolicies = [
            SELECT
                Id,
                Name,
                VRNA__Expiration_Date__c,
                VRNA__Status__c,
                VRNA__Account__c,
                VRNA__Account_Manager__c,
                VRNA__Account_Manager__r.Email,
                VRNA__House__c,
                VRNA__Primary_Producer__c,
                VRNA__Primary_Producer__r.Email,
                VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE
                ((VRNA__Expiration_Date__c = :Date.today().addDays(60)
                AND (VRNA__Department__c = 'Personal'
                OR VRNA__Department__c = 'Trucking'))
                OR (VRNA__Expiration_Date__c = :Date.today().addDays(90)
                AND VRNA__Department__c = 'Commercial'))
                AND VRNA__Status__c NOT IN ('Cancelled', 'Not Written (Not Sold)', 'Flat Cancelled', 'Non-Renewed')
                AND RecordType.DeveloperName IN ('Written_P_and_C', 'Written_PL')
                AND VRNA__Account_Manager__c != NULL
                AND CCV_Policy__c = FALSE
                AND VRNA__Account__r.Automated_Insured_Communication__c = TRUE
                AND Pay_Mode__c NOT IN ('Autopay')
                AND VRNA__Branch__c != 'Platform'
        ];

        System.debug('Queried policies: ' + queriedPolicies.size());
        for (VRNA__Policy__c policy : queriedPolicies) {
            System.debug(
                'Policy: ' +
                    policy.Name +
                    ', Department: ' +
                    policy.VRNA__Department__c +
                    ', Expiration: ' +
                    policy.VRNA__Expiration_Date__c
            );
        }

        // The policy should be found by the query
        System.assertEquals(1, queriedPolicies.size(), 'Policy should be found by the query');
    }
}
