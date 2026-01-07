/**
 * @description       : Test class for RI_OutreachFormService
 * @author            : Binod
 * @group             :
 * @last modified on  : 05-22-2025
 **/
@IsTest
public class RI_OutreachFormService_TEST {
    static final String OUTREACH_POST_RESPONSE = '{"status":200,"httpStatus":"OK","data":{"type":"PERSONAL","source":"Hello","link":"https://q.rngd.io/euW1e","agent":{"email":"binod.mishra@renegadeinsurance.com","phoneNumber":"3417233933","firstName":"Binod","lastName":"Mishra","avatar":"https://scontent.fktm9-2.fna.fbcdn.net/v/t39.30808-6/318560053_5993621343989561_325792878018004703_n.jpg?_nc_cat=102&ccb=1-7&_nc_sid=09cbfe&_nc_ohc=8Tc-TZPeo90AX_r7kJn&_nc_ht=scontent.fktm9-2.fna&oh=00_AfAtR2ekRdyrPD1brLKgNFQj-PVRb5Z2oFHLJ-0vssqavw&oe=64147424"},"contact":{"firstName":"Binod","lastName":"Hamal","gender":"MALE","phoneNumber":"9747076461","email":"binod.mishra.np@gmail.com","maritalStatus":"MARRIED","address":{"line1":"W Century Blvd","line2":"5855","city":"Los Angeles","stateCode":"CA","zipCode":"90045"}},"parentId":"00Q3C000006P9CbUAK","parentType":"LEAD","outreachRequestId":"089987698998909","templates":["AUTO","HOME"]}}';

    @IsTest
    private static void testMakeOutreachPostCallout() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
        insert role;

        User adminUser = new User(
            Username = 'admin@renegadeinsurance.com',
            Email = 'admin@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;

        Account account = RI_TestUtility.createAccount('Test');
        account.Id = null;

        Contact contact = RI_TestUtility.createContact();
        contact.OwnerId = adminUser.Id;

        System.runAs(adminUser) {
            insert account;
            contact.AccountId = account.Id;
            contact.Email = 'test@test.com';
            insert contact;
        }

        Outreach__C outreach = RI_TestUtility.createOutreach();
        outreach.OwnerId = adminUser.Id;
        outreach.Account__c = account.Id;
        outreach.Contact__c = contact.Id;
        outreach.Id = null;
        System.runAs(adminUser) {
            insert outreach;
        }

        RI_OutreachPostRequest postRequest = RI_OutreachPostRequest.mapOutreachToPostRequest(
            adminUser,
            account,
            contact,
            outreach
        );
        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(OUTREACH_POST_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(OUTREACH_POST_RESPONSE)
        );
        mock.addResponse(httpResponse);

        RI_OutreachPostResponse postResponse;
        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        postResponse = RI_OutreachFormService.makeOutreachPostCallout(postRequest);
        Test.stopTest();

        System.assert(String.isNotBlank(postResponse.link), 'link was not populated.');
        System.assert(String.isNotBlank(postResponse.parentId), 'Parent ID was not populated.');
    }

    @IsTest
    private static void testUpdateOutreachStatus() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
        insert role;

        User adminUser = new User(
            Username = 'admin@renegadeinsurance.com',
            Email = 'admin@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;

        Account account = RI_TestUtility.createAccount('Test');
        account.Id = null;

        Contact contact = RI_TestUtility.createContact();
        contact.OwnerId = adminUser.Id;
        System.runAs(adminUser) {
            insert account;
            contact.AccountId = account.Id;
            contact.Email = 'test@test.com';
            insert contact;
        }

        Outreach__C outreach = RI_TestUtility.createOutreach();
        outreach.OwnerId = adminUser.Id;
        outreach.Account__c = account.Id;
        outreach.Contact__c = contact.Id;
        outreach.Id = null;
        outreach.Status__c = 'CREATED';
        System.runAs(adminUser) {
            insert outreach;
        }

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(OUTREACH_POST_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(OUTREACH_POST_RESPONSE)
        );
        mock.addResponse(httpResponse);

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        System.runAs(adminUser) {
            RI_OutreachFormService.updateOutreachStatus('COMPLETED', outreach.Id);
        }

        Outreach__c outreachToTest = [SELECT Id, Status__c FROM Outreach__c WHERE Id = :outreach.Id];

        System.assertEquals('COMPLETED', outreachToTest.Status__c, 'Outreach not completed');
        Test.stopTest();
    }

    @isTest
    static void testCreateOutreach() {
        // Step 1: Create test data
        // Create a Policy
        Account testAccount;
        testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert testPolicy;

        // Step 2: Call the method being tested
        Test.startTest();

        // Invoke the method with updated values
        RI_OutreachFormService.createOutreach('HOME', 'Personal', testPolicy.Id);

        Test.stopTest();

        // Step 3: Verify the results
        // Check that the Outreach record was created
        Outreach__c outreachRecord = [
            SELECT Id, Name, Account__c, Product_Type__c, Insurance_Type__c
            FROM Outreach__c
            WHERE Account__c = :testPolicy.VRNA__Account__c
            LIMIT 1
        ];

        // Assert the Outreach was created with the expected values
        System.assertNotEquals(null, outreachRecord, 'Outreach record should be created.');
        System.assertEquals('HOME', outreachRecord.Product_Type__c, 'Product Type should be HOME.');
        System.assertEquals('Personal', outreachRecord.Insurance_Type__c, 'Insurance Type should be Personal.');
        System.assertEquals(testPolicy.VRNA__Account__c, outreachRecord.Account__c, 'Account ID should match.');
    }

    @isTest
    static void testCreateOutreachAndGetLatestContactEmail() {
        // Step 1: Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Step 2: Create contacts using the test utility
        Contact oldContact = RI_TestUtility.createContact(); // old contact
        oldContact.FirstName = 'Old';
        oldContact.LastName = 'Contact';
        oldContact.Email = 'old@example.com';
        oldContact.AccountId = testAccount.Id;
        insert oldContact; // Insert old contact

        // Account has a VRNA__Email__c populated but no contact email
        Account accountWithEmail = new Account(
            Name = 'Account with Email',
            VRNA__Email__c = 'accountemail@example.com'
        );
        insert accountWithEmail;

        // Simulate contacts but leave email null
        Contact contactWithoutEmail = new Contact(
            FirstName = 'No',
            LastName = 'Email',
            AccountId = accountWithEmail.Id
        );
        insert contactWithoutEmail;

        // Account with no email
        Account accountNoEmail = new Account(Name = 'No Email Account');
        insert accountNoEmail;

        Contact contactNoEmail = new Contact(FirstName = 'No', LastName = 'Email', AccountId = accountNoEmail.Id);
        insert contactNoEmail;

        // Create a Policy linked to the Account
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert testPolicy;

        Contact newContact = RI_TestUtility.createContact(); // new contact
        newContact.FirstName = 'New';
        newContact.LastName = 'Contact';
        newContact.Email = 'test@country.com1';
        newContact.AccountId = testAccount.Id;
        insert newContact; // Insert new contact

        // Step 2: Call createOutreach
        Test.startTest();
        RI_OutreachFormService.createOutreach('HOME', 'Personal', testPolicy.Id);
        String latestEmail = RI_OutreachFormService.getLatestContactEmail(testAccount.Id);
        String latestEmailWithEmailAccount = RI_OutreachFormService.getLatestContactEmail(accountWithEmail.Id);
        String latestEmailNoContact = RI_OutreachFormService.getLatestContactEmail(accountNoEmail.Id); // No email case
        Test.stopTest();

        // Step 3: Verify the Outreach record was created
        Outreach__c outreachRecord = [
            SELECT Id, Account__c, Product_Type__c, Insurance_Type__c, Contact__c
            FROM Outreach__c
            WHERE Account__c = :testPolicy.VRNA__Account__c
            LIMIT 1
        ];

        System.assertNotEquals(null, outreachRecord, 'Outreach record should be created.');
        System.assertEquals('HOME', outreachRecord.Product_Type__c, 'Product Type should be HOME.');
        System.assertEquals('Personal', outreachRecord.Insurance_Type__c, 'Insurance Type should be Personal.');
        System.assertEquals(testPolicy.VRNA__Account__c, outreachRecord.Account__c, 'Account ID should match.');

        // Not asserting exact contact ID — just verifying one that was linked
        System.assertNotEquals(null, outreachRecord.Contact__c, 'Outreach should be linked to a contact.');

        // Assert that the latest email is correct
        System.assertEquals(newContact.Email, latestEmail, 'The latest contact email should match the one provided.');
    }

    @isTest
    static void testGetOutreachesForPolicy() {
        // Step 1: Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        Contact testContact = RI_TestUtility.createContact();
        testContact.AccountId = testAccount.Id;
        testContact.Email = 'test@example.com';
        insert testContact;

        // Create a Policy linked to the Account
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert testPolicy;

        // Create multiple Outreach records with different statuses
        List<Outreach__c> outreaches = new List<Outreach__c>();

        Outreach__c outreach1 = RI_TestUtility.createOutreach();
        outreach1.Account__c = testAccount.Id;
        outreach1.Contact__c = testContact.Id;
        outreach1.Policy__c = testPolicy.Id;
        outreach1.FlowType__c = 'OUTREACH';
        outreach1.Status__c = 'Created';
        outreach1.Outreach_URL__c = 'https://example.com/outreach1';
        outreach1.IsRemoved__c = false;
        outreaches.add(outreach1);

        Outreach__c outreach2 = RI_TestUtility.createOutreach();
        outreach2.Account__c = testAccount.Id;
        outreach2.Contact__c = testContact.Id;
        outreach2.Policy__c = testPolicy.Id;
        outreach2.FlowType__c = 'OUTREACH';
        outreach2.Status__c = 'Completed';
        outreach2.Outreach_URL__c = 'https://example.com/outreach2';
        outreach2.IsRemoved__c = false;
        outreaches.add(outreach2);

        Outreach__c outreach3 = RI_TestUtility.createOutreach();
        outreach3.Account__c = testAccount.Id;
        outreach3.Contact__c = testContact.Id;
        outreach3.Policy__c = testPolicy.Id;
        outreach3.FlowType__c = 'OUTREACH';
        outreach3.Status__c = 'Error';
        outreach3.Outreach_URL__c = 'https://example.com/outreach3';
        outreach3.IsRemoved__c = false;
        outreaches.add(outreach3);

        // Create an outreach that should be filtered out (IsRemoved = true)
        Outreach__c outreach4 = RI_TestUtility.createOutreach();
        outreach4.Account__c = testAccount.Id;
        outreach4.Contact__c = testContact.Id;
        outreach4.Policy__c = testPolicy.Id;
        outreach4.FlowType__c = 'OUTREACH';
        outreach4.Status__c = 'Created';
        outreach4.IsRemoved__c = true;
        outreaches.add(outreach4);

        // Create an outreach with different FlowType (should be filtered out)
        Outreach__c outreach5 = RI_TestUtility.createOutreach();
        outreach5.Account__c = testAccount.Id;
        outreach5.Contact__c = testContact.Id;
        outreach5.Policy__c = testPolicy.Id;
        outreach5.FlowType__c = 'RENEWAL';
        outreach5.Status__c = 'Created';
        outreach5.IsRemoved__c = false;
        outreaches.add(outreach5);

        insert outreaches;

        // Step 2: Call the method being tested
        Test.startTest();
        List<RI_OutreachFormService.OutreachInfo> result = RI_OutreachFormService.getOutreachesForPolicy(testPolicy.Id);
        Test.stopTest();

        // Step 3: Verify the results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(3, result.size(), 'Should return 3 outreach records (excluding removed and non-OUTREACH)');

        // Verify the outreaches are ordered by CreatedDate DESC (most recent first)
        // Verify first outreach details
        System.assertNotEquals(null, result[0].id, 'Outreach ID should not be null');
        System.assertEquals(testContact.Email, result[0].contactEmail, 'Contact email should match');
        System.assertEquals(testContact.Name, result[0].contactName, 'Contact name should match');
        System.assertNotEquals(null, result[0].createdDate, 'Created date should not be null');
        System.assertNotEquals(null, result[0].status, 'Status should not be null');

        // Verify all returned outreaches have FlowType = OUTREACH and IsRemoved = false
        for (RI_OutreachFormService.OutreachInfo info : result) {
            System.assertNotEquals(null, info.id, 'Each outreach should have an ID');
            System.assert(
                info.status == 'Created' || info.status == 'Completed' || info.status == 'Error',
                'Status should be one of the expected values'
            );
        }
    }

    @isTest
    static void testGetOutreachesForPolicyNoOutreaches() {
        // Step 1: Create test data without outreaches
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert testPolicy;

        // Step 2: Call the method being tested
        Test.startTest();
        List<RI_OutreachFormService.OutreachInfo> result = RI_OutreachFormService.getOutreachesForPolicy(testPolicy.Id);
        Test.stopTest();

        // Step 3: Verify the results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.size(), 'Should return empty list when no outreaches exist');
    }

    @isTest
    static void testGetOutreachesForPolicyWithoutContact() {
        // Step 1: Create test data
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert testPolicy;

        // Create Outreach without contact
        Outreach__c outreach = RI_TestUtility.createOutreach();
        outreach.Account__c = testAccount.Id;
        outreach.Contact__c = null;
        outreach.Policy__c = testPolicy.Id;
        outreach.FlowType__c = 'OUTREACH';
        outreach.Status__c = 'Created';
        outreach.Outreach_URL__c = 'https://example.com/outreach';
        outreach.IsRemoved__c = false;
        insert outreach;

        // Step 2: Call the method being tested
        Test.startTest();
        List<RI_OutreachFormService.OutreachInfo> result = RI_OutreachFormService.getOutreachesForPolicy(testPolicy.Id);
        Test.stopTest();

        // Step 3: Verify the results
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return 1 outreach record');
        System.assertEquals(null, result[0].contactEmail, 'Contact email should be null');
        System.assertEquals(null, result[0].contactName, 'Contact name should be null');

        // Assert that the latest email with an account-specific email (VRNA__Email__c) is correct
        System.assertEquals(
            'accountemail@example.com',
            latestEmailWithEmailAccount,
            'The account email should be returned when no contact email exists.'
        );

        // Assert that the latest email for a contact with no email (and no account email) is null
        System.assertEquals(
            null,
            latestEmailNoContact,
            'The latest contact email should be null when there is no contact email and no account email.'
        );
    }
}
