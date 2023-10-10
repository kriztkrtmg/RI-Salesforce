@IsTest
private class RI_InboundLeadFormPostQueueable_TEST {
    static final String INBOUND_LEAD_FORM_POST_RESPONSE = '{"status":200,"httpStatus":"OK","data":{"formName":"DV Testing","insuredFormId":"a1L8M000000Md3wUAC","type":"PERSONAL","templates":["AUTO"],"source":"Personal","link":"https://u.rngd.io/e5kjc","qrCode":"https://dms-non-prod.s3.ap-south-1.amazonaws.com/insured/campaign/qr/DV%20Testing/20230502/20230502232203426/1/DV%20Testing.jpeg","agent":{"email":"daimi.verstraete@renegadeinsurance.com","phoneNumber":"(555) 555-5559","firstName":"Daimi","lastName":"Verstraete","avatar":"https://renegadeinsurance--uat.sandbox.file.force.com/profilephoto/005/M"},"active":true,"campaignId":"64519b187573e87dfc8c9db2"}}';

    @IsTest
    private static void testExecute() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(
            DeveloperName = 'Role',
            Name = 'Role'
        );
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

        Inbound_Lead_Form__c inboundLeadForm1 = RI_TestUtility.createInboundLeadForm(adminUser);
        inboundLeadForm1.Id = null;
        System.runAs(adminUser) {
            insert inboundLeadForm1;
        }

        RI_InboundLeadFormPostRequest postRequest = new RI_InboundLeadFormPostRequest();
        postRequest.active = true;
        postRequest.insuredFormId = inboundLeadForm1.Id;
        postRequest.source = 'personal';
        postRequest.formName = 'DV Testing';
        postRequest.type = 'PERSONAL';
        postRequest.templates = new List<String>{'AUTO'};

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(INBOUND_LEAD_FORM_POST_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(httpResponse);

        Map<Id, RI_InboundLeadFormPostRequest> requestMap = new Map<Id, RI_InboundLeadFormPostRequest>();
        requestMap.put(inboundLeadForm1.Id, postRequest);

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        System.enqueueJob(new RI_InboundLeadFormPostQueueable(requestMap));
        Test.stopTest();

        List<Inbound_Lead_Form__c> inboundLeadForms = [SELECT Id, QR_Code__c, Link__c FROM Inbound_Lead_Form__c];

        System.assertEquals(1, inboundLeadForms.size(), 'Inbound Lead Forms size does not match.');
        System.assert(String.isNotBlank(inboundLeadForms[0].QR_Code__c), 'QR Code was not populated.');
        System.assert(String.isNotBlank(inboundLeadForms[0].Link__c), 'Link was not populated');
    }
}