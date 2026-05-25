/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 05-25-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_MarketsCarrierDetailAPI_TEST {
    private static Map<String, Object> invoke(String uriId, String source, String agentId) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/services/apexrest/api/v1/markets/carriers/' + uriId;
        if (source != null)
            req.params.put('source', source);
        if (agentId != null)
            req.params.put('agentId', agentId);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        RI_MarketsCarrierDetailAPI.doGet();

        return (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
    }

    @IsTest
    static void doGet_happyPath_returnsCarrierWithAppetites() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'FL', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke(carrier.Id, 'Agency Height', null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> appetites = (List<Object>) data.get('appetites');
        System.assertEquals(2, appetites.size());
    }

    @IsTest
    static void doGet_missingSource_returns400() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');

        Test.startTest();
        Map<String, Object> body = invoke(carrier.Id, null, null);
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doGet_invalidCarrierId_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('NotAnId', 'Agency Height', null);
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doGet_carrierWithNoActiveAppetites_returns404() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;
        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        // Only an RNG appetite — caller asks for Agency Height → 404
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Renegade', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke(carrier.Id, 'Agency Height', null);
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode);
    }

    @IsTest
    static void doGet_searchSegment_defensive404() {
        Test.startTest();
        Map<String, Object> body = invoke('search', 'Agency Height', null);
        Test.stopTest();

        System.assertEquals(404, RestContext.response.statusCode);
    }
}
