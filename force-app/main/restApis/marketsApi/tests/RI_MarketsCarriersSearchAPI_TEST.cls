/**
 * @description       :
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 05-25-2026
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class RI_MarketsCarriersSearchAPI_TEST {
    private static Map<String, Object> invoke(String bodyJson) {
        RestRequest req = new RestRequest();
        req.httpMethod = 'POST';
        req.requestURI = '/services/apexrest/api/v1/markets/carriers/search';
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
        safeco.AH_Appointment_Type__c = 'JustInTime';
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
                'appointmentType' => 'JustInTime',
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
}
