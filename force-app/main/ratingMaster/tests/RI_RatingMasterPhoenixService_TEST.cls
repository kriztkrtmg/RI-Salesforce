@IsTest
private class RI_RatingMasterPhoenixService_TEST {
    private static final String STATE = RI_RMTestDataFactory.DEFAULT_STATE;
    private static final String LOB_HOME = RI_RMTestDataFactory.LOB_HOME;
    private static final String LOB_FLOOD = RI_RMTestDataFactory.LOB_FLOOD;

    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
    }

    private static String carriersJson() {
        return '[{"carrierCode":"TRAV","carrierName":"Travelers","carrierLogo":"l",' +
            '"jurisdictions":[{"stateOrProvinceCode":"' + STATE + '","integrationType":"EZLYNX"}]},' +
            '{"carrierCode":"OTHER","carrierName":"Other",' +
            '"jurisdictions":[{"stateOrProvinceCode":"' + STATE + '","integrationType":"DIRECT"}]}]';
    }

    private static String carriersPath(String lob) {
        return '/phoenix/api/v2/line-of-business/' + lob + '/carriers';
    }

    private static RI_RMHttpMock baseMock() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        return new RI_RMHttpMock().route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson());
    }

    @IsTest
    static void getCarriersFilterstoezlynxFornonflood() {
        Test.setMock(HttpCalloutMock.class, baseMock().route(carriersPath(LOB_HOME), 200, carriersJson()));

        Test.startTest();
        List<RI_RatingMasterDTO.PhoenixCarrier> result = RI_RatingMasterPhoenixService.getCarriers(LOB_HOME, STATE);
        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertEquals('TRAV', result[0].carrierCode);
    }

    @IsTest
    static void getCarriersIncludesdirectForflood() {
        Test.setMock(HttpCalloutMock.class, baseMock().route(carriersPath(LOB_FLOOD), 200, carriersJson()));

        Test.startTest();
        List<RI_RatingMasterDTO.PhoenixCarrier> result = RI_RatingMasterPhoenixService.getCarriers(LOB_FLOOD, STATE);
        Test.stopTest();

        System.assertEquals(2, result.size());
    }

    @IsTest
    static void getCarriersBlankstateOmitsstateparam() {
        Test.setMock(HttpCalloutMock.class, baseMock().route(carriersPath(LOB_HOME), 200, '[]'));

        Test.startTest();
        List<RI_RatingMasterDTO.PhoenixCarrier> result = RI_RatingMasterPhoenixService.getCarriers(LOB_HOME, null);
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @IsTest
    static void nonSuccessThrowscalloutexception() {
        Test.setMock(HttpCalloutMock.class, baseMock().route(carriersPath(LOB_HOME), 503, '{"err":"x"}'));

        Test.startTest();
        try {
            RI_RatingMasterPhoenixService.getCarriers(LOB_HOME, STATE);
            System.assert(false, 'expected throw');
        } catch (CalloutException e) {
            System.assert(e.getMessage().contains('Phoenix API error'));
        }
        Test.stopTest();
    }

    @IsTest
    static void extractCarrierCodesFiltersblanks() {
        RI_RatingMasterDTO.PhoenixCarrier c1 = new RI_RatingMasterDTO.PhoenixCarrier();
        c1.carrierCode = 'A';
        RI_RatingMasterDTO.PhoenixCarrier c2 = new RI_RatingMasterDTO.PhoenixCarrier();
        c2.carrierCode = '';
        Set<String> codes = RI_RatingMasterPhoenixService.extractCarrierCodes(
            new List<RI_RatingMasterDTO.PhoenixCarrier>{ c1, c2 }
        );
        System.assertEquals(1, codes.size());
        System.assert(codes.contains('A'));
    }
}
