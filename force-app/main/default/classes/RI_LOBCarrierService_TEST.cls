@IsTest
private class RI_LOBCarrierService_TEST {
    @TestVisible
    static final String CARRIER_RESPONSE = '[{ "jurisdictions": [{ "stateOrProvinceName": "Alabama", "stateOrProvinceCode": "AL", "links": [], "excludedPostalCodes": null }, { "stateOrProvinceName": "Georgia", "stateOrProvinceCode": "GA", "links": [], "excludedPostalCodes": null }, { "stateOrProvinceName": "New Jersey", "stateOrProvinceCode": "NJ", "links": [], "excludedPostalCodes": null }, { "stateOrProvinceName": "Ohio", "stateOrProvinceCode": "OH", "links": [], "excludedPostalCodes": null }, { "stateOrProvinceName": "Tennessee", "stateOrProvinceCode": "TN", "links": [], "excludedPostalCodes": null }, { "stateOrProvinceName": "Texas", "stateOrProvinceCode": "TX", "links": [], "excludedPostalCodes": null }], "carrierWebsite": "https://dashboard.encompassinsurance.com/foragents", "carrierName": "Encompass", "carrierLogo": "https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_encompass.png", "carrierCode": "ENCOMPASS"}]';

    @IsTest
    private static void testGetLOBCarriersSuccess() {
        HttpResponse carrierResponse = new HttpResponse();
        carrierResponse.setStatusCode(200);
        carrierResponse.setBody(CARRIER_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(carrierResponse);

        List<RI_LOBCarrier> lobCarriers;

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        lobCarriers = RI_LOBCarrierService.getCarriersByStateAndlobType('TX', 'HOME');
        Test.stopTest();

        System.assertEquals(1, lobCarriers.size(), 'Carrier response did not return carriers.');
    }
    
    @IsTest
    private static void testGetAllLOBCarriersSuccess() {
        HttpResponse carrierResponse = new HttpResponse();
        carrierResponse.setStatusCode(200);
        carrierResponse.setBody(CARRIER_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(carrierResponse);

        List<RI_LOBCarrier> lobCarriers;

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        lobCarriers = RI_LOBCarrierService.getAllCarriers();
        Test.stopTest();

        System.assertNotEquals(0, lobCarriers.size(), 'Carrier response did not return carriers.');
    }

    @IsTest
    private static void testCarrierResponseSuccess() {
        HttpResponse carrierResponse = new HttpResponse();
        carrierResponse.setStatusCode(200);
        carrierResponse.setBody(CARRIER_RESPONSE);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(carrierResponse);
        Map<String, RI_LOBCarrier> lobCarriersByCarrierCodes = new Map<String, RI_LOBCarrier>();

        Test.setMock(HttpCalloutMock.class, mock);
        Test.startTest();
        lobCarriersByCarrierCodes = RI_LOBCarrierService.getLOBCarriersByCarrierCode('HOME');
        Test.stopTest();

        System.assertEquals(1, lobCarriersByCarrierCodes.size(), 'Carrier response did not return carriers.');
    }
}