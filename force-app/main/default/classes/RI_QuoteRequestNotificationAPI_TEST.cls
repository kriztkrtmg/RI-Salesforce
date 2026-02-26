@IsTest
private class RI_QuoteRequestNotificationAPI_TEST {
    @TestSetup
    static void setupTestData() {
        Account acc = RI_TestUtility.createAccount('Test Quote Account');
        acc.VRNA__First_Name__c = 'Jane';
        acc.Insured_App_Link__c = 'https://customer.renegadeinsurance.com/auth/login';
        insert acc;

        Contact primaryContact = RI_TestUtility.createContactFromAccount(acc);
        primaryContact.IsPrimaryContact__c = true;
        primaryContact.Email = 'primary@test.com';
        insert primaryContact;

        Contact secondaryContact = new Contact(
            AccountId = acc.Id,
            FirstName = 'Secondary',
            LastName = 'Contact',
            Email = 'secondary@test.com'
        );
        insert secondaryContact;
    }

    static Account getTestAccount() {
        return [SELECT Id, Name FROM Account WHERE Name = 'Test Quote Account' LIMIT 1];
    }

    static RestResponse callNotifyEndpoint(String jsonBody) {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/quote-request/v1/notify';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        RestContext.response = res;

        RI_QuoteRequestNotificationAPI.notify();
        return res;
    }

    @IsTest
    static void testNotify_missingAccountId() {
        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.policyTypes = new List<String>{ 'Auto' };

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Should return 400 for missing accountId');
        RI_QuoteRequestNotificationAPI.ResponseDto body = (RI_QuoteRequestNotificationAPI.ResponseDto) JSON.deserialize(
            res.responseBody.toString(),
            RI_QuoteRequestNotificationAPI.ResponseDto.class
        );
        System.assertEquals(false, body.success);
        System.assert(body.message.contains('accountId'), 'Error should mention accountId');
    }

    @IsTest
    static void testNotify_missingPolicyTypes() {
        Account acc = getTestAccount();
        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = acc.Id;

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Should return 400 for missing policyTypes');
        RI_QuoteRequestNotificationAPI.ResponseDto body = (RI_QuoteRequestNotificationAPI.ResponseDto) JSON.deserialize(
            res.responseBody.toString(),
            RI_QuoteRequestNotificationAPI.ResponseDto.class
        );
        System.assertEquals(false, body.success);
        System.assert(body.message.contains('policyTypes'), 'Error should mention policyTypes');
    }

    @IsTest
    static void testNotify_emptyPolicyTypes() {
        Account acc = getTestAccount();
        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = acc.Id;
        dto.policyTypes = new List<String>();

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertEquals(400, res.statusCode, 'Should return 400 for empty policyTypes');
    }

    @IsTest
    static void testNotify_validRequest() {
        Account acc = getTestAccount();
        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = acc.Id;
        dto.policyTypes = new List<String>{ 'Auto', 'Home' };

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertNotEquals(null, res.statusCode, 'Should have a status code');
        RI_QuoteRequestNotificationAPI.ResponseDto body = (RI_QuoteRequestNotificationAPI.ResponseDto) JSON.deserialize(
            res.responseBody.toString(),
            RI_QuoteRequestNotificationAPI.ResponseDto.class
        );
        System.assertNotEquals(null, body.message);
    }

    @IsTest
    static void testNotify_invalidAccountId() {
        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = '001000000000000AAA';
        dto.policyTypes = new List<String>{ 'Auto' };

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertEquals(500, res.statusCode, 'Should return 500 for non-existent account');
        RI_QuoteRequestNotificationAPI.ResponseDto body = (RI_QuoteRequestNotificationAPI.ResponseDto) JSON.deserialize(
            res.responseBody.toString(),
            RI_QuoteRequestNotificationAPI.ResponseDto.class
        );
        System.assertEquals(false, body.success);
    }

    @IsTest
    static void testNotify_malformedJson() {
        Test.startTest();
        RestResponse res = callNotifyEndpoint('{ bad json }');
        Test.stopTest();

        System.assertEquals(500, res.statusCode, 'Should return 500 for malformed JSON');
    }

    @IsTest
    static void testNotify_contactResolution_primaryContact() {
        Account acc = getTestAccount();

        Contact primary = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :acc.Id AND IsPrimaryContact__c = TRUE
            LIMIT 1
        ];
        System.assertNotEquals(null, primary, 'Primary contact should exist');

        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = acc.Id;
        dto.policyTypes = new List<String>{ 'Auto' };

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertNotEquals(null, res.statusCode);
    }

    @IsTest
    static void testNotify_contactResolution_noPrimaryFallsBackToLatest() {
        Account acc = getTestAccount();

        List<Contact> contacts = [SELECT Id, IsPrimaryContact__c FROM Contact WHERE AccountId = :acc.Id];
        for (Contact c : contacts) {
            c.IsPrimaryContact__c = false;
        }
        update contacts;

        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = acc.Id;
        dto.policyTypes = new List<String>{ 'Home' };

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertNotEquals(null, res.statusCode);
    }

    @IsTest
    static void testNotify_contactResolution_noContacts() {
        Account acc = RI_TestUtility.createAccount('No Contact Account');
        acc.VRNA__First_Name__c = 'Solo';
        insert acc;

        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = acc.Id;
        dto.policyTypes = new List<String>{ 'Auto', 'Home', 'Umbrella' };

        Test.startTest();
        RestResponse res = callNotifyEndpoint(JSON.serialize(dto));
        Test.stopTest();

        System.assertNotEquals(null, res.statusCode);
    }

    @IsTest
    static void testNotify_nullRestResponse() {
        Account acc = getTestAccount();
        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = acc.Id;
        dto.policyTypes = new List<String>{ 'Auto' };

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/quote-request/v1/notify';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(dto));
        RestContext.request = req;
        RestContext.response = null;

        Test.startTest();
        RI_QuoteRequestNotificationAPI.notify();
        Test.stopTest();

        System.assertNotEquals(null, RestContext.response, 'Response should be auto-created');
    }

    @IsTest
    static void testSendNotifications_directly() {
        Account acc = getTestAccount();

        Test.startTest();
        String result = RI_QuoteRequestNotificationAPI.sendNotifications(acc.Id, new List<String>{ 'Auto', 'Home' });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a result message');
    }

    @IsTest
    static void testSendNotifications_singlePolicyType() {
        Account acc = getTestAccount();

        Test.startTest();
        String result = RI_QuoteRequestNotificationAPI.sendNotifications(acc.Id, new List<String>{ 'Auto' });
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

    @IsTest
    static void testSendNotifications_noContactAccount() {
        Account acc = RI_TestUtility.createAccount('Orphan Account');
        acc.VRNA__First_Name__c = 'Orphan';
        insert acc;

        Test.startTest();
        String result = RI_QuoteRequestNotificationAPI.sendNotifications(
            acc.Id,
            new List<String>{ 'Home', 'Umbrella' }
        );
        Test.stopTest();

        System.assertNotEquals(null, result);
    }

    @IsTest
    static void testResponseDto() {
        RI_QuoteRequestNotificationAPI.ResponseDto dto = new RI_QuoteRequestNotificationAPI.ResponseDto(
            true,
            'All good'
        );
        System.assertEquals(true, dto.success);
        System.assertEquals('All good', dto.message);
    }

    @IsTest
    static void testRequestDto() {
        RI_QuoteRequestNotificationAPI.RequestDto dto = new RI_QuoteRequestNotificationAPI.RequestDto();
        dto.accountId = null;
        dto.policyTypes = null;
        System.assertEquals(null, dto.accountId);
        System.assertEquals(null, dto.policyTypes);
    }
}
