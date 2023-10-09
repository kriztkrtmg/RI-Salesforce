@IsTest
private class InboundLeadFormService_TEST {
    static final String INBOUND_LEAD_FORM_POST_RESPONSE = '{"status":200,"httpStatus":"OK","data":{"formName":"DV Testing","insuredFormId":"a1L8M000000Md3wUAC","type":"PERSONAL","templates":["AUTO"],"source":"Personal","link":"https://u.rngd.io/e5kjc","qrCode":"https://dms-non-prod.s3.ap-south-1.amazonaws.com/insured/campaign/qr/DV%20Testing/20230502/20230502232203426/1/DV%20Testing.jpeg","agent":{"email":"daimi.verstraete@renegadeinsurance.com","phoneNumber":"(555) 555-5559","firstName":"Daimi","lastName":"Verstraete","avatar":"https://renegadeinsurance--uat.sandbox.file.force.com/profilephoto/005/M"},"active":true,"campaignId":"64519b187573e87dfc8c9db2"}}';
    static final String INBOUND_LEAD_FORM_PUT_RESPONSE = '{"status":200,"httpStatus":"OK","data":{"formName":"DV Testing","insuredFormId":"a1L8M000000Md3wUAC","type":"PERSONAL","templates":["AUTO"],"source":"Personal","link":"https://u.rngd.io/e5kjc","qrCode":"https://dms-non-prod.s3.ap-south-1.amazonaws.com/insured/campaign/qr/DV%20Testing/20230502/20230502232203426/1/DV%20Testing.jpeg","agent":{"email":"daimi.verstraete@renegadeinsurance.com","phoneNumber":"(555) 555-5559","firstName":"Daimi","lastName":"Verstraete","avatar":"https://renegadeinsurance--uat.sandbox.file.force.com/profilephoto/005/M"},"active":true,"campaignId":"64519b187573e87dfc8c9db2"}}';

    @IsTest
    private static void testMakeInboundLeadFormPostCallout() {
        InboundLeadFormPostRequest postRequest = new InboundLeadFormPostRequest();
        postRequest.active = true;
        postRequest.insuredFormId = TestUtility.createInboundLeadForm().Id;
        postRequest.source = 'personal';
        postRequest.formName = 'DV Testing';
        postRequest.type = 'PERSONAL';
        postRequest.templates = new List<String>{'AUTO'};

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(INBOUND_LEAD_FORM_POST_RESPONSE);
        RenegadeCalloutServiceMockImpl mock = new RenegadeCalloutServiceMockImpl(RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(httpResponse);

        InboundLeadFormPostResponse postResponse;
        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        postResponse = InboundLeadFormService.makeInboundLeadFormPostCallout(postRequest);
        Test.stopTest();

        System.assert(String.isNotBlank(postResponse.source), 'source was not populated.');
        System.assert(String.isNotBlank(postResponse.formName), 'formName was not populated.');
        System.assert(String.isNotBlank(postResponse.insuredFormId), 'insuredFormId was not populated.');
        System.assert(String.isNotBlank(postResponse.link), 'link was not populated.');
        System.assert(String.isNotBlank(postResponse.qrCode), 'qrCode was not populated.');
    }

    @IsTest
    private static void testMakeInboundLeadFormPutCallout(){
        InboundLeadFormPutRequest putRequest = new InboundLeadFormPutRequest();
        putRequest.active = true;
        putRequest.insuredFormId = TestUtility.createInboundLeadForm().Id;
        putRequest.source = 'personal';
        putRequest.formName = 'DV Testing';
        putRequest.type = 'PERSONAL';
        putRequest.templates = new List<String>{'AUTO'};

        HttpResponse httpResponse = new HttpResponse();
        httpResponse.setStatusCode(200);
        httpResponse.setBody(INBOUND_LEAD_FORM_PUT_RESPONSE);
        RenegadeCalloutServiceMockImpl mock = new RenegadeCalloutServiceMockImpl(RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(httpResponse);

        InboundLeadFormPutResponse putResponse;
        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        putResponse = InboundLeadFormService.makeInboundLeadFormPutCallout(putRequest);
        Test.stopTest();

        System.assert(String.isNotBlank(putResponse.source), 'source was not populated.');
        System.assert(String.isNotBlank(putResponse.formName), 'formName was not populated.');
        System.assert(String.isNotBlank(putResponse.insuredFormId), 'insuredFormId was not populated.');
        System.assert(String.isNotBlank(putResponse.link), 'link was not populated.');
        System.assert(String.isNotBlank(putResponse.qrCode), 'qrCode was not populated.');
    }
}