@isTest
private class RI_CustomerPortalInviteController_TEST {
    @TestSetup
    static void makeData() {
        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.Is_Insured_App_Link_Sent__c = true;
        testAccount.Insured_App_Link__c = 'https://test.portal.com/login';
        insert testAccount;

        // Create test contact for email recipient using RI_TestUtility
        Contact testContact = RI_TestUtility.createContactFromAccount(testAccount);
        testContact.Email = 'test@example.com';
        insert testContact;
    }

    @isTest
    static void testGetCustomerPortalInviteInfoSuccess() {
        // Given: Account with email message
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create email message related to the account
        EmailMessage testEmail = new EmailMessage(
            RelatedToId = testAccount.Id,
            Subject = 'Customer Portal Login Details',
            HtmlBody = '<p>Your portal login details</p>',
            Status = '3', // Sent
            MessageDate = DateTime.now().addDays(-1),
            FirstOpenedDate = DateTime.now(),
            TextBody = 'Your portal login details'
        );
        insert testEmail;

        // When: Call the method
        Test.startTest();
        RI_CustomerPortalInviteController.EmailInviteInfo result = RI_CustomerPortalInviteController.getCustomerPortalInviteInfo(
            testAccount.Id
        );
        Test.stopTest();

        // Then: Verify the result
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.wasSent, 'Email should be marked as sent');
        System.assertEquals(true, result.wasOpened, 'Email should be marked as opened');
        System.assertNotEquals(null, result.sentDate, 'Sent date should not be null');
        System.assertNotEquals(null, result.openedDate, 'Opened date should not be null');
        System.assertEquals('3', result.status, 'Status should be 3 (Sent)');
    }

    @isTest
    static void testGetCustomerPortalInviteInfoNoEmailFound() {
        // Given: Account without any email messages
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // When: Call the method (no email messages exist)
        Test.startTest();
        RI_CustomerPortalInviteController.EmailInviteInfo result = RI_CustomerPortalInviteController.getCustomerPortalInviteInfo(
            testAccount.Id
        );
        Test.stopTest();

        // Then: Verify the result shows no email was sent
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.wasSent, 'Email should not be marked as sent');
        System.assertEquals(false, result.wasOpened, 'Email should not be marked as opened');
        System.assertEquals(null, result.sentDate, 'Sent date should be null');
        System.assertEquals(null, result.openedDate, 'Opened date should be null');
    }

    @isTest
    static void testGetCustomerPortalInviteInfoEmailNotOpened() {
        // Given: Account with email message that was not opened
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        // Create email message without FirstOpenedDate
        EmailMessage testEmail = new EmailMessage(
            RelatedToId = testAccount.Id,
            Subject = 'Insured App Login',
            HtmlBody = '<p>Your app login details</p>',
            Status = '3', // Sent
            MessageDate = DateTime.now().addDays(-2),
            TextBody = 'Your app login details'
        );
        insert testEmail;

        // When: Call the method
        Test.startTest();
        RI_CustomerPortalInviteController.EmailInviteInfo result = RI_CustomerPortalInviteController.getCustomerPortalInviteInfo(
            testAccount.Id
        );
        Test.stopTest();

        // Then: Verify the result
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.wasSent, 'Email should be marked as sent');
        System.assertEquals(false, result.wasOpened, 'Email should not be marked as opened');
        System.assertNotEquals(null, result.sentDate, 'Sent date should not be null');
        System.assertEquals(null, result.openedDate, 'Opened date should be null');
    }

    @isTest
    static void testGetCustomerPortalInviteInfoNullAccountId() {
        // Given: Null account ID

        // When: Call the method with null
        Test.startTest();
        RI_CustomerPortalInviteController.EmailInviteInfo result = RI_CustomerPortalInviteController.getCustomerPortalInviteInfo(
            null
        );
        Test.stopTest();

        // Then: Verify the result returns empty info
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(false, result.wasSent, 'Email should not be marked as sent');
        System.assertEquals(false, result.wasOpened, 'Email should not be marked as opened');
    }
}
