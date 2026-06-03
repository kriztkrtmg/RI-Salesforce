/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 05-25-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_MarketsCarriersListAPI_TEST {
    private static Map<String, Object> invoke(String source, String agentId, String offset, String size) {
        return invoke(source, null, agentId, offset, size);
    }

    private static Map<String, Object> invoke(String source, String scope, String agentId, String offset, String size) {
        return invoke(source, scope, agentId, null, offset, size);
    }

    private static Map<String, Object> invoke(
        String source,
        String scope,
        String agentId,
        String searchText,
        String offset,
        String size
    ) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'GET';
        req.requestURI = '/api/v1/markets/carriers';
        if (source != null)
            req.params.put('source', source);
        if (scope != null)
            req.params.put('scope', scope);
        if (agentId != null)
            req.params.put('agentId', agentId);
        if (searchText != null)
            req.params.put('searchText', searchText);
        if (offset != null)
            req.params.put('offset', offset);
        if (size != null)
            req.params.put('size', size);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        RI_MarketsCarriersListAPI.doGet();

        return (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
    }

    @IsTest
    static void doGet_happyPath() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', null, '0', '25');
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        System.assertEquals(200, body.get('code'));
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size());
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(1, pageInfo.get('total'));
    }

    @IsTest
    static void doGet_missingSource_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke(null, null, null, null);
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
        System.assertEquals(400, body.get('code'));
    }

    @IsTest
    static void doGet_invalidSource_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('Wholesale', null, null, null);
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
        System.assertEquals(400, body.get('code'));
    }

    @IsTest
    static void doGet_withResolvedAgent_includesAppointments() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'ah-555');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, carrier.Id, 'GA', 'Completed; Appointed');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', 'ah-555', null, null);
        Test.stopTest();

        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        Map<String, Object> first = (Map<String, Object>) carriers[0];
        System.assertNotEquals(null, first.get('appointments'));
    }

    @IsTest
    static void doGet_scopeAvailable_explicit_matchesDefault() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', 'available', null, null, null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(1, pageInfo.get('total'));
    }

    @IsTest
    static void doGet_scopeMine_resolvedAgent_filtersToAppointedCarriers() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        Account travelers = RI_MarketsApiTestDataFactory.insertCarrier('Travelers');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(
            progressive.Id,
            'GA',
            'Business Automobile',
            'Agency Height',
            'Active'
        );
        RI_MarketsApiTestDataFactory.insertAppetite(travelers.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'ah-555');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, safeco.Id, 'GA', 'Completed; Appointed');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, progressive.Id, 'FL', 'Completed; Terminated');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', 'mine', 'ah-555', null, null);
        Test.stopTest();

        Map<String, Object> data = (Map<String, Object>) body.get('data');
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(2, pageInfo.get('total'));
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(2, carriers.size());
    }

    @IsTest
    static void doGet_scopeMine_noAgentId_returnsEmptyPage200() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', 'mine', null, null, null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(0, pageInfo.get('total'));
        System.assertEquals(false, pageInfo.get('hasMore'));
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(0, carriers.size());
    }

    @IsTest
    static void doGet_scopeMine_unresolvedAgent_returnsEmptyPage200() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', 'mine', 'no-such-agent', null, null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(0, pageInfo.get('total'));
    }

    @IsTest
    static void doGet_scopeMixedCase_accepted() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account carrier = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(carrier.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'ah-777');
        RI_MarketsApiTestDataFactory.insertAppointment(agent.Id, carrier.Id, 'GA', 'Completed; Appointed');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', 'MINE', 'ah-777', null, null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(1, pageInfo.get('total'));
    }

    @IsTest
    static void doGet_searchText_filtersByName() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', null, null, 'Safe', null, null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(1, pageInfo.get('total'), 'Only the name-matching carrier counts toward total');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size());
        System.assertEquals('Safeco', ((Map<String, Object>) carriers[0]).get('name'));
    }

    @IsTest
    static void doGet_searchText_filtersByTags() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        Account progressive = RI_MarketsApiTestDataFactory.insertCarrier('Progressive');
        // Distinct tag on Progressive so the match is by tag, not by name.
        progressive.Tags__c = 'regional';
        update progressive;
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');
        RI_MarketsApiTestDataFactory.insertAppetite(progressive.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', null, null, 'regional', null, null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        List<Object> carriers = (List<Object>) data.get('carriers');
        System.assertEquals(1, carriers.size(), 'Only the tag-matching carrier is returned');
        System.assertEquals('Progressive', ((Map<String, Object>) carriers[0]).get('name'));
    }

    @IsTest
    static void doGet_searchText_noMatch_returnsEmpty() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account safeco = RI_MarketsApiTestDataFactory.insertCarrier('Safeco');
        RI_MarketsApiTestDataFactory.insertAppetite(safeco.Id, 'GA', 'Homeowners', 'Agency Height', 'Active');

        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', null, null, 'NoSuchCarrierXYZ', null, null);
        Test.stopTest();

        System.assertEquals(200, RestContext.response.statusCode);
        Map<String, Object> data = (Map<String, Object>) body.get('data');
        Map<String, Object> pageInfo = (Map<String, Object>) data.get('pageInfo');
        System.assertEquals(0, pageInfo.get('total'));
    }

    @IsTest
    static void doGet_invalidScope_returns400() {
        Test.startTest();
        Map<String, Object> body = invoke('Agency Height', 'foo', null, null, null);
        Test.stopTest();

        System.assertEquals(400, RestContext.response.statusCode);
        System.assertEquals(400, body.get('code'));
    }

    @IsTest
    static void doGet_scopeMine_pagination_walksFilteredSet() {
        if (!RI_MarketsApiTestDataFactory.isSchemaPresent())
            return;

        Account agent = RI_MarketsApiTestDataFactory.insertAgent('Agent One', 'ah-pgn');
        List<Carrier_Attribute__c> appetites = new List<Carrier_Attribute__c>();
        List<Appointment__c> appointments = new List<Appointment__c>();
        for (Integer i = 0; i < 3; i++) {
            Account c = RI_MarketsApiTestDataFactory.insertCarrier('MyCarrier-' + String.valueOf(i).leftPad(2, '0'));
            appetites.add(
                RI_MarketsApiTestDataFactory.buildAppetite(c.Id, 'GA', 'Homeowners', 'Agency Height', 'Active')
            );
            Appointment__c appt = new Appointment__c();
            appt.Agent__c = agent.Id;
            appt.Carrier__c = c.Id;
            appt.State__c = 'GA';
            appt.Carrier_Appointment_Status__c = 'Completed; Appointed';
            appointments.add(appt);
        }
        insert appetites;
        insert appointments;

        Test.startTest();
        Map<String, Object> first = invoke('Agency Height', 'mine', 'ah-pgn', '0', '2');
        Map<String, Object> second = invoke('Agency Height', 'mine', 'ah-pgn', '2', '2');
        Test.stopTest();

        Map<String, Object> firstInfo = (Map<String, Object>) ((Map<String, Object>) first.get('data')).get('pageInfo');
        Map<String, Object> secondInfo = (Map<String, Object>) ((Map<String, Object>) second.get('data'))
            .get('pageInfo');
        System.assertEquals(3, firstInfo.get('total'));
        System.assertEquals(true, firstInfo.get('hasMore'));
        System.assertEquals(3, secondInfo.get('total'));
        System.assertEquals(false, secondInfo.get('hasMore'));
        System.assertEquals(1, ((List<Object>) ((Map<String, Object>) second.get('data')).get('carriers')).size());
    }
}
