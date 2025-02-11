@IsTest
private class RI_LOBCarrierService_TEST {
	@TestVisible
	static final String CARRIER_RESPONSE = '[{"jurisdictions":[{"stateOrProvinceName":"Alabama","stateOrProvinceCode":"AL","integrationType":"RENEGADE_APPOINTED","links":[],"excludedPostalCodes":null}],"carrierWebsite":"https://dashboard.encompassinsurance.com/foragents","carrierName":"Encompass","carrierLogo":"https://sage-image.s3.amazonaws.com/sage_icons/carriers/ic_encompass.png","carrierCode":"ENCOMPASS"}]';

	@IsTest
	private static void testGetLOBCarriersSuccess() {
		HttpResponse carrierResponse = new HttpResponse();
		carrierResponse.setStatusCode(200);
		carrierResponse.setBody(CARRIER_RESPONSE);
		RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
			RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(CARRIER_RESPONSE)
		);
		mock.addResponse(carrierResponse);

		List<RI_LOBCarrier> lobCarriers;

		Test.setMock(HttpCalloutMock.class, mock);
		Test.startTest();
		lobCarriers = RI_LOBCarrierService.getCarriersByStateAndlobType('TX', 'HOME');
		Test.stopTest();

		System.assertEquals(1, lobCarriers.size(), 'Carrier response did not return carriers.');
	}

	@IsTest
	private static void testgetCarriersByStateLobTypeAndIntegrationTypeSuccess() {
		HttpResponse carrierResponse = new HttpResponse();
		carrierResponse.setStatusCode(200);
		carrierResponse.setBody(CARRIER_RESPONSE);
		RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
			RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(CARRIER_RESPONSE)
		);
		mock.addResponse(carrierResponse);

		List<RI_LOBCarrier> lobCarriers;

		Test.setMock(HttpCalloutMock.class, mock);
		Test.startTest();
		lobCarriers = RI_LOBCarrierService.getCarriersByStateLobTypeAndIntegrationType('HOME','TX','RENEGADE_APPOINTED');
		Test.stopTest();

		System.assertEquals(1, lobCarriers.size(), 'Carrier response did not return carriers.');
		System.assertEquals('RENEGADE_APPOINTED', lobCarriers[0].jurisdictions[0].integrationType, 'Carrier response did not return integration type.');
	}
    
    @IsTest
	private static void testgetCarriersByStateLobTypeAndIntegrationTypeFailure() {

		List<RI_LOBCarrier> lobCarriers;

		Test.startTest();
        try{
            lobCarriers = RI_LOBCarrierService.getCarriersByStateLobTypeAndIntegrationType('BAD_LOB','TX','RENEGADE_APPOINTED');
        }catch(Exception e){
            System.assertEquals(true, String.isNotBlank(e.getMessage()));
        }
		Test.stopTest();
	}

	@IsTest
	private static void testGetAllLOBCarriersSuccess() {
		HttpResponse carrierResponse = new HttpResponse();
		carrierResponse.setStatusCode(200);
		carrierResponse.setBody(CARRIER_RESPONSE);
		RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
			RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(CARRIER_RESPONSE)
		);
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
		RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
			RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(CARRIER_RESPONSE)
		);
		mock.addResponse(carrierResponse);
		Map<String, RI_LOBCarrier> lobCarriersByCarrierCodes = new Map<String, RI_LOBCarrier>();

		Test.setMock(HttpCalloutMock.class, mock);
		Test.startTest();
		lobCarriersByCarrierCodes = RI_LOBCarrierService.getLOBCarriersByCarrierCode('HOME');
		Test.stopTest();

		System.assertEquals(1, lobCarriersByCarrierCodes.size(), 'Carrier response did not return carriers.');
	}
}
