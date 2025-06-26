@IsTest
public with sharing class RI_QuotingCredsController_TEST {
    public static final String QUOTING_CREDS_RESPONSE = '[{"username":"user@testrenegade.com","product":"HOME","password":"PlZuCI0PHiCeUeq/FZyzXw==","id":"externalID123","carrierCode":"FOREMOST","agentProducerCode":"SubProd231"}]';
    public static final String QUOTING_CREDS_RESPONSE_EDIT_HOME = '[{"username":"user@testrenegade.com","product":"HOME","password":"PlZuCI0PHiCeUeq/FZyzXw==","id":"externalID123","carrierCode":"LEMONADE","agentProducerCode":"SubProd231"}]';
    public static final String QUOTING_CREDS_RESPONSE_EDIT_AUTO = '[{"username":"user@testrenegade.com","product":"AUTO","password":"PlZuCI0PHiCeUeq/FZyzXw==","id":"externalID456","carrierCode":"LEMONADE","agentProducerCode":"SubProd231"}]';
    public static final String QUOTING_CREDS_CURRENT_USER_CARRIER_RESPONSE = '[{"product":"AUTO","carrierCode":"LEMONADE","username":"user@renegadetest.com","password":"aNZtirGY0JkUXrlpqhZkXg==","id":"6501db9de9adbd6674cced40"},{"product":"HOME","carrierCode":"LEMONADE","username":"user@renegadetest.com","password":"aNZtirGY0JkUXrlpqhZkXg==","id":"6501db9de9adbd6674cced41"}]';
    public static final String QUOTING_CREDS_DELETE_RESPONSE = '{"matchedCount":1, "modifiedCount":1, "upsertedId":null}';
    public static final String ALL_CARRIERS_RESPONSE = '[{"carrierCode":"LEMONADE","carrierName":"Lemonade","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://dashboard.lemonade.com/login#email","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_lemonade.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"New York","stateOrProvinceCode":"NY","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Virginia","stateOrProvinceCode":"VA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Indiana","stateOrProvinceCode":"IN","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Wisconsin","stateOrProvinceCode":"WI","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Colorado","stateOrProvinceCode":"CO","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"New Jersey","stateOrProvinceCode":"NJ","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Oklahoma","stateOrProvinceCode":"OK","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Arizona","stateOrProvinceCode":"AZ","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Ohio","stateOrProvinceCode":"OH","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Tennessee","stateOrProvinceCode":"TN","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Nevada","stateOrProvinceCode":"NV","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Maryland","stateOrProvinceCode":"MD","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Oregon","stateOrProvinceCode":"OR","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Illinois","stateOrProvinceCode":"IL","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Texas","stateOrProvinceCode":"TX","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"California","stateOrProvinceCode":"CA","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"FOREMOST","carrierName":"Foremost","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"http://client1.foremoststar.com/","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_foremost.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Maryland","stateOrProvinceCode":"MD","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"North Carolina","stateOrProvinceCode":"NC","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Connecticut","stateOrProvinceCode":"CT","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Pennsylvania","stateOrProvinceCode":"PA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"South Carolina","stateOrProvinceCode":"SC","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"New York","stateOrProvinceCode":"NY","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Virginia","stateOrProvinceCode":"VA","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Ohio","stateOrProvinceCode":"OH","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Tennessee","stateOrProvinceCode":"TN","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Kansas","stateOrProvinceCode":"KS","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Mississippi","stateOrProvinceCode":"MS","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Illinois","stateOrProvinceCode":"IL","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Delaware","stateOrProvinceCode":"DE","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Minnesota","stateOrProvinceCode":"MN","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Texas","stateOrProvinceCode":"TX","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"New Jersey","stateOrProvinceCode":"NJ","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"STILLWATER","carrierName":"Stillwater","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://qua.stillwaterinsurance.com","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_stillwater.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"New Jersey","stateOrProvinceCode":"NJ","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Ohio","stateOrProvinceCode":"OH","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Tennessee","stateOrProvinceCode":"TN","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"North Carolina","stateOrProvinceCode":"NC","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Florida","stateOrProvinceCode":"FL","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Pennsylvania","stateOrProvinceCode":"PA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"South Carolina","stateOrProvinceCode":"SC","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Alabama","stateOrProvinceCode":"AL","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"CABRILLO","carrierName":"Cabrillo Coastal","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://portal.openly.com","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_cabrillo.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Florida","stateOrProvinceCode":"FL","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"South Carolina","stateOrProvinceCode":"SC","integrationType":"RENEGADE_APPOINTED","links":[]}]},{"carrierCode":"NATIONWIDE","carrierName":"Nationwide","lineOfBusiness":"HOME","broadLineBusinessCode":"Personal Lines","carrierWebsite":"https://agentcenter.nationwide.com","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_nationwide.png","enabled":true,"jurisdictions":[{"stateOrProvinceName":"Alabama","stateOrProvinceCode":"AL","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Virginia","stateOrProvinceCode":"VA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"New Hampshire","stateOrProvinceCode":"NH","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Nebraska","stateOrProvinceCode":"NE","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Rhode Island","stateOrProvinceCode":"RI","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"North Dakota","stateOrProvinceCode":"ND","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Arkansas","stateOrProvinceCode":"AR","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Pennsylvania","stateOrProvinceCode":"PA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Kentucky","stateOrProvinceCode":"KY","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Ohio","stateOrProvinceCode":"OH","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Montana","stateOrProvinceCode":"MT","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Mississippi","stateOrProvinceCode":"MS","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Oregon","stateOrProvinceCode":"OR","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Minnesota","stateOrProvinceCode":"MN","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Wyoming","stateOrProvinceCode":"WY","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"West Virginia","stateOrProvinceCode":"WV","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Washington","stateOrProvinceCode":"WA","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Iowa","stateOrProvinceCode":"IA","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Maine","stateOrProvinceCode":"ME","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"South Dakota","stateOrProvinceCode":"SD","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Wisconsin","stateOrProvinceCode":"WI","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"South Carolina","stateOrProvinceCode":"SC","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Arizona","stateOrProvinceCode":"AZ","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Tennessee","stateOrProvinceCode":"TN","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"Nevada","stateOrProvinceCode":"NV","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"North Carolina","stateOrProvinceCode":"NC","integrationType":"EZLYNX","links":[]},{"stateOrProvinceName":"New Mexico","stateOrProvinceCode":"NM","integrationType":"RENEGADE_APPOINTED","links":[]},{"stateOrProvinceName":"Vermont","stateOrProvinceCode":"VT","integrationType":"RENEGADE_APPOINTED","links":[]}]}]';

    @IsTest
    private static void testCreateQuotingCredentialSuccess() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(DeveloperName = 'Role', Name = 'Role');
        insert role;

        Product2 productA;
        Product2 productB;
        List<Product2> productList;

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

        System.runAs(adminUser) {
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;

            productList = new List<Product2>();
            productA = RI_TestUtility.createProduct('HOME', 'Homeowners');
            productA.Id = null;
            productList.add(productA);
            productB = RI_TestUtility.createProduct('AUTO', 'Personal Automobile');
            productB.Id = null;
            productList.add(productB);
            insert productList;
        }

        HttpResponse httpResponseforhome = new HttpResponse();
        httpResponseforhome.setStatusCode(200);
        httpResponseforhome.setBody(QUOTING_CREDS_RESPONSE);

        HttpResponse httpResponseforauto = new HttpResponse();
        httpResponseforauto.setStatusCode(200);
        httpResponseforauto.setBody(QUOTING_CREDS_RESPONSE);

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(QUOTING_CREDS_RESPONSE)
        );
        mock.addResponse(httpResponseforhome);
        mock.addResponse(httpResponseforauto);

        Map<String, String> payloadMap = new Map<String, String>();
        payloadMap.put('providerId', 'LEMONADE');
        payloadMap.put('username', 'user@renegadetest.com');
        payloadMap.put('password', 'thisismypassword123');
        payloadMap.put('agentProducerCode', 'Code-A');

        List<RI_QuotingCredsResponse> credsResponse;

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        System.runAs(adminUser) {
            credsResponse = RI_QuotingCredsController.createQuotingCredential(JSON.serialize(payloadMap));
        }
        Test.stopTest();

        System.assertEquals(2, credsResponse.size(), 'Quoting Credential was not inserted.');
    }

    @IsTest
    private static void testCreateQuotingCredentialFailure() {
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

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(QUOTING_CREDS_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock()
        );
        mock.addResponse(httpResponse);

        List<RI_QuotingCredsResponse> quotingCredsResponse;
        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        quotingCredsResponse = RI_QuotingCredsController.createQuotingCredential('');
        Test.stopTest();

        System.assertEquals(null, quotingCredsResponse, 'Response should be null.');
    }

    @IsTest
    private static void testEditCredentialSuccess() {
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
        System.runAs(adminUser) {
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;

            Product2 product = RI_TestUtility.createProduct('HOME', 'Homeowners');
            product.Id = null;
            insert product;
        }
        HttpResponse httpResponsecurrentcreds = new HttpResponse();
        httpResponsecurrentcreds.setStatusCode(200);
        httpResponsecurrentcreds.setBody(QUOTING_CREDS_CURRENT_USER_CARRIER_RESPONSE);

        HttpResponse httpResponseauto = new HttpResponse();
        httpResponseauto.setStatusCode(200);
        httpResponseauto.setBody(QUOTING_CREDS_RESPONSE_EDIT_AUTO);

        HttpResponse httpResponsehome = new HttpResponse();
        httpResponsehome.setStatusCode(200);
        httpResponsehome.setBody(QUOTING_CREDS_RESPONSE_EDIT_HOME);

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(QUOTING_CREDS_RESPONSE_EDIT_HOME)
        );
        mock.addResponse(httpResponsecurrentcreds);
        mock.addResponse(httpResponseauto);
        mock.addResponse(httpResponsehome);

        Map<String, String> payloadMap = new Map<String, String>();
        payloadMap.put('providerId', 'LEMONADE');
        payloadMap.put('username', 'user@renegadetest.com');
        payloadMap.put('password', 'thisismypassword123');
        payloadMap.put('agentProducerCode', 'Code-B');

        List<RI_QuotingCredsResponse> credsResponse;

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        System.runAs(adminUser) {
            credsResponse = RI_QuotingCredsController.editQuotingCredential(JSON.serialize(payloadMap));
        }
        Test.stopTest();
        System.assertEquals(true, credsResponse.size() > 0, 'The size of the response should be greater than 0');
    }

    @IsTest
    private static void testEditCredentialsEmptyPayload() {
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

        System.runAs(adminUser) {
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;

            Product2 product = RI_TestUtility.createProduct('HOME', 'Homeowners');
            product.Id = null;
            insert product;
        }

        List<RI_QuotingCredsResponse> credsResponse;
        Test.startTest();
        System.runAs(adminUser) {
            credsResponse = RI_QuotingCredsController.editQuotingCredential('');
        }
        Test.stopTest();

        System.assertEquals(null, credsResponse, 'The response should be null.');
    }

    @IsTest
    private static void testDeleteCredentialSuccess() {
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

        System.runAs(adminUser) {
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;

            Product2 product = RI_TestUtility.createProduct('HOME', 'Homeowners');
            product.Id = null;
            insert product;
        }

        HttpResponse httpResponsecurrentcreds = new HttpResponse();
        httpResponsecurrentcreds.setStatusCode(200);
        httpResponsecurrentcreds.setBody(QUOTING_CREDS_CURRENT_USER_CARRIER_RESPONSE);

        HttpResponse httpResponse1 = new HttpResponse();
        httpResponse1.setStatusCode(200);
        httpResponse1.setBody(QUOTING_CREDS_DELETE_RESPONSE);

        HttpResponse httpResponse2 = new HttpResponse();
        httpResponse2.setStatusCode(200);
        httpResponse2.setBody(QUOTING_CREDS_DELETE_RESPONSE);

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(QUOTING_CREDS_CURRENT_USER_CARRIER_RESPONSE)
        );
        mock.addResponse(httpResponsecurrentcreds);
        mock.addResponse(httpResponse1);
        mock.addResponse(httpResponse2);

        List<String> response;

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        System.runAs(adminUser) {
            response = RI_QuotingCredsController.deleteQuotingCredential('LEMONADE');
        }
        Test.stopTest();

        System.assertEquals(2, response.size(), 'The list of response should be 1.');
    }

    @IsTest
    private static void testDeleteCredentialsEmptyPayload() {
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

        System.runAs(adminUser) {
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;

            Product2 product = RI_TestUtility.createProduct('HOME', 'Homeowners');
            product.Id = null;
            insert product;
        }
        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(QUOTING_CREDS_DELETE_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock()
        );
        mock.addResponse(httpResponse);

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        List<String> response;
        System.runAs(adminUser) {
            response = RI_QuotingCredsController.deleteQuotingCredential('');
        }
        Test.stopTest();

        System.assertEquals(null, response, 'The response should be null.');
    }

    @IsTest
    private static void testGetCarriersListForCredentials() {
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

        System.runAs(adminUser) {
            HttpResponse httpResponse = new HttpResponse();
            httpResponse.setStatusCode(200);
            httpResponse.setBody(ALL_CARRIERS_RESPONSE);

            HttpResponse currentcredshttpResponse = new HttpResponse();
            currentcredshttpResponse.setStatusCode(200);
            currentcredshttpResponse.setBody(QUOTING_CREDS_CURRENT_USER_CARRIER_RESPONSE);

            RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
                RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(ALL_CARRIERS_RESPONSE)
            );
            mock.addResponse(httpResponse);
            mock.addResponse(currentcredshttpResponse);

            Test.setMock(HttpCalloutMock.class, mock);

            Test.startTest();
            List<RI_QuotingCredsController.CarrierCredentialsWrapper> wrapperList = RI_QuotingCredsController.getCarriersListForCredentials();
            Test.stopTest();

            System.assertEquals(5, wrapperList.size(), 'The size of the list should be 5.');
        }
    }

    @IsTest
    private static void testGetCarriersForQuoting() {
        // create admin user
        User adminUser = RI_TestUtility.createAdminUser();

        System.runAs(adminUser) {
            // Setup test data
            Renegade_Org_Settings__c settings = new Renegade_Org_Settings__c();
            settings.Enigma_Key__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAKEY32BYTES1234561234566546'));
            settings.Enigma_IV__c = EncodingUtil.base64Encode(Blob.valueOf('ENIGMAIV16BYTES1'));
            insert settings;

            // Mock HTTP responses
            HttpResponse carriersResponse = new HttpResponse();
            carriersResponse.setStatusCode(200);
            carriersResponse.setBody(ALL_CARRIERS_RESPONSE);

            HttpResponse currentCredsResponse = new HttpResponse();
            currentCredsResponse.setStatusCode(200);
            currentCredsResponse.setBody(QUOTING_CREDS_CURRENT_USER_CARRIER_RESPONSE);

            RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
                RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(ALL_CARRIERS_RESPONSE)
            );
            mock.addResponse(carriersResponse);
            mock.addResponse(currentCredsResponse);

            Test.setMock(HttpCalloutMock.class, mock);

            Test.startTest();

            // Test successful case with valid LOB and state
            List<RI_QuotingCredsController.CarrierCredentialsWrapper> result = RI_QuotingCredsController.getCarriersForQuoting(
                'Homeowners',
                'CA'
            );

            // Verify results
            System.assertNotEquals(null, result, 'Result should not be null');
            System.assert(result.size() > 0, 'Should return at least one carrier');

            // Test error case with invalid LOB
            try {
                RI_QuotingCredsController.getCarriersForQuoting('InvalidLOB', 'CA');
                System.assert(false, 'Should have thrown an exception for invalid LOB');
            } catch (AuraHandledException e) {
                System.assert(!String.isBlank(e.getMessage()), 'Exception should occur');
            }

            Test.stopTest();
        }
    }
}
