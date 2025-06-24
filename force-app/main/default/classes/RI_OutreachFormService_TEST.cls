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
