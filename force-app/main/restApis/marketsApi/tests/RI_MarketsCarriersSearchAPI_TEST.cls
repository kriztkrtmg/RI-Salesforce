/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 05-26-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_MarketsCarriersSearchAPI_TEST {
    private static Map<String, Object> invoke(String bodyJson) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestURI = '/api/v1/markets/carriers/search';
        if (bodyJson != null) {
            req.requestBody = Blob.valueOf(bodyJson);
        }
        RestContext.request = req;
        RestContext.response = new RestResponse();

        RI_MarketsCarriersSearchAPI.doPost();

        return (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
    }

    @IsTest
    static void doPost_happyPath() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","state":"GA"}');
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size());
        System.assertEquals(null, data.get('pageInfo'), 'Search response has no pageInfo');
    }

    @IsTest
    static void doPost_missingBody_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke(null);
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_malformedJson_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('{this is not json');
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_missingSource_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('{"state":"GA"}');
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_invalidNaics_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","naics":"12"}');
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_invalidRegulation_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","regulation":"Surplus"}');
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_multiFilterConjunction() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        safeco.AH_Appointment_Type__c = 'Just In Time';
        safeco.AMBest_Rating__c = 'A';
        update safeco;

        Carrier_Attribute__c row = RI_MarketsApiTestDataFactory.buildAppetite(
            safeco.Id,
            'FL',
            'Homeowners',
            'Agency Height',
            'Active'
        );
        row.Regulation__c = 'Non-Admitted';
        insert row;

        String bodyJson = JSON.serialize(
            new Map<String, Object>{
                'source' => 'Agency Height',
                'state' => 'FL',
                'lob' => new List<String>{ 'Homeowners' },
                'regulation' => 'Non-Admitted',
                'appointmentType' => 'Just In Time',
                'amBest' => new List<String>{ 'A', 'A+' }
            }
        );

        Test.startTest();
        Map<String, Object> body = invoke(bodyJson);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size());
    }

    @IsTest
    static void doPost_searchText_filtersByName() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","state":"GA","searchText":"Safe"}');
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size());
        System.assertEquals('Safeco', ((Map<String, Object>) carriers[0]).get('name'));
    }

    @IsTest
    static void doPost_searchText_filtersByTags() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        progressive.Tags__c = 'regional';
        update progressive;
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","state":"GA","searchText":"regional"}');
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size(), 'Only the tag-matching carrier is returned');
        System.assertEquals('Progressive', ((Map<String, Object>) carriers[0]).get('name'));
    }

    @IsTest
    static void doPost_searchText_tooLong_returns400() {
        String tooLong = 'a'.repeat(RI_ApiRequestValidator.SEARCH_TEXT_MAX_LENGTH + 1);
        String bodyJson = JSON.serialize(
            new Map<String, Object>{ 'source' => 'Agency Height', 'searchText' => tooLong }
        );

        Test.startTest();
        Map<String, Object> body = invoke(bodyJson);
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_invalidScope_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","scope":"theirs"}');
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @IsTest
    static void doPost_scopeMine_blankAgent_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","scope":"mine"}');
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'scope=mine without agentId is a 400 on search');
    }

    @IsTest
    static void doPost_scopeMine_unresolvedAgent_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('{"source":"Agency Height","scope":"mine","agentId":"no-such-agent"}');
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode, 'scope=mine with unresolved agentId is a 400');
    }

    @IsTest
    static void doPost_scopeMine_filtersToAppointedCarriers() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account appointed = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(appointed.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account unappointed = RI_MarketsApiTestDataFactory.insertCarrier('Hartford');
        RI_MarketsApiTestDataFactory.insertAppetite(unappointed.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Jane Agent', 'AH-123');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, appointed.Id, 'GA', 'Appointed');

        String bodyJson = JSON.serialize(
            new Map<String, Object>{
                'source' => 'Agency Height',
                'state' => 'GA',
                'scope' => 'mine',
                'agentId' => 'AH-123'
            }
        );

        Test.startTest();
        Map<String, Object> body = invoke(bodyJson);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size(), 'Only the appointed carrier should match under scope=mine');
        Map<String, Object> carrier = (Map<String, Object>) carriers[0];
        System.assertEquals(appointed.Id, carrier.get('id'), 'The appointed carrier (Safeco) is the match');
    }

    @IsTest
    static void doPost_scopeAvailable_returnsFullMatchSet() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account appointed = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(appointed.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account unappointed = RI_MarketsApiTestDataFactory.insertCarrier('Hartford');
        RI_MarketsApiTestDataFactory.insertAppetite(unappointed.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Jane Agent', 'AH-123');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, appointed.Id, 'GA', 'Appointed');

        // scope omitted → 'available'; agentId resolves so it only drives enrichment, not filtering.
        String bodyJson = JSON.serialize(
            new Map<String, Object>{ 'source' => 'Agency Height', 'state' => 'GA', 'agentId' => 'AH-123' }
        );

        Test.startTest();
        Map<String, Object> body = invoke(bodyJson);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(2, carriers.size(), 'Both carriers match under default scope regardless of appointments');
    }
}
