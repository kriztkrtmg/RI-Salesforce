@IsTest
private class RI_RMChoiceCalloutService_TEST {
    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
    }

    private static Quote_Request__c qr() {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        Quote_Request__c q = RI_RMTestDataFactory.newHomeQuoteRequest(p.Id);
        // hydrate Policy__r relationship for buildAddressNode
        return [
            SELECT
                Id,
                Quoting_State__c,
                Carrier_Codes__c,
                Quick_Quote__c,
                Line_of_Business_Type__c,
                Policy__c,
                Property__c,
                Policy__r.VRNA__Account__c,
                Policy__r.Risk_Address__Street__s,
                Policy__r.Risk_Address__City__s,
                Policy__r.Risk_Address__StateCode__s,
                Policy__r.Risk_Address__PostalCode__s,
                Policy__r.Risk_Address_County__c
            FROM Quote_Request__c
            WHERE Id = :q.Id
        ];
    }

    @IsTest
    static void getChoicesForQuestionEmptybodyReturnsemptylist() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/choices', 200, '');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        List<RI_RMChoiceWrapper> result = RI_RMChoiceCalloutService.getChoicesForQuestion(
            q,
            'someQuestionId',
            new List<RI_RMQuestionWrapper>()
        );
        Test.stopTest();
        System.assertEquals(0, result.size());
    }

    @IsTest
    static void getChoicesForTypeaheadParsesarray() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/choices', 200, '[{"name":"Yes","code":"Y","priority":1}]');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        List<RI_RMChoiceWrapper> result = RI_RMChoiceCalloutService.getChoicesForTypeahead(q, 'qid', 'val');
        Test.stopTest();
        System.assertEquals(1, result.size());
        System.assertEquals('Y', result[0].code);
    }

    @IsTest
    static void getChoiceForTypeaheadCodeParsesarray() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/choices', 200, '[{"name":"Item","code":"X","priority":1}]');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        List<RI_RMChoiceWrapper> result = RI_RMChoiceCalloutService.getChoiceForTypeaheadCode(q, 'qid', 'X');
        Test.stopTest();
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void httpNonSuccessThrowscalloutexception() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/choices', 500, '{"err":"x"}');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr();
        Test.startTest();
        try {
            RI_RMChoiceCalloutService.getChoicesForTypeahead(q, 'qid', 'v');
            System.assert(false, 'expected throw');
        } catch (CalloutException e) {
            System.assert(e.getMessage().contains('Phoenix choices'));
        }
        Test.stopTest();
    }
}
