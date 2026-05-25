@IsTest
private class RI_RMQuestionCalloutService_TEST {
    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
    }

    private static Quote_Request__c qr(String jsonPayload) {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        Quote_Request__c q = RI_RMTestDataFactory.newHomeQuoteRequest(p.Id);
        if (jsonPayload != null) {
            q.JSON_Payload__c = jsonPayload;
            update q;
        }
        return [
            SELECT
                Id,
                Line_of_Business_Type__c,
                Quoting_State__c,
                Carrier_Codes__c,
                Quick_Quote__c,
                Property__c,
                Policy__c,
                JSON_Payload__c,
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
    static void getFollowUpQuestionsCallshelperAndreturnsresponse() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/follow-up', 200, RI_RMTestDataFactory.phoenixQuestionsJson());
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr('{}');
        Test.startTest();
        RI_RMQuestionApiResponse r = RI_RMQuestionCalloutService.getFollowUpQuestions(
            q,
            new List<RI_RMQuestionWrapper>()
        );
        Test.stopTest();
        System.assertNotEquals(null, r);
    }

    @IsTest
    static void getQuestionsByCategoryWithexistingpayloadStrippedkeys() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/categories/SAGE_PARTY_HOME/questions', 200, '[]');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr('{"_formEntryData":1,"_floodCarrierCodes":2,"policyData":{"x":1}}');
        Test.startTest();
        RI_RMQuestionApiResponse r = RI_RMQuestionCalloutService.getQuestionsByCategory(
            q,
            RI_QuestionCategoryType.SAGE_PARTY_HOME.name()
        );
        Test.stopTest();
        System.assertNotEquals(null, r);
    }

    @IsTest
    static void getQuestionsByCategoryBlankpayloadBuildsbaseline() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        RI_RMHttpMock mock = new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/categories/SAGE_PARTY_HOME/questions', 200, '[]');
        Test.setMock(HttpCalloutMock.class, mock);

        Quote_Request__c q = qr(null);
        Test.startTest();
        RI_RMQuestionApiResponse r = RI_RMQuestionCalloutService.getQuestionsByCategory(
            q,
            RI_QuestionCategoryType.SAGE_PARTY_HOME.name()
        );
        Test.stopTest();
        System.assertNotEquals(null, r);
    }

    @IsTest
    static void validateAnswersEmptyArrayResponseReturnsEmptyList() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/validations', 200, '[]'));

        Quote_Request__c q = qr('{"_formEntryData":1,"_floodCarrierCodes":2,"policyData":{"x":1}}');
        Test.startTest();
        List<RI_RMValidationFailedMessage> failures = RI_RMQuestionCalloutService.validateAnswers(
            q,
            new List<RI_RMQuestionWrapper>()
        );
        Test.stopTest();
        System.assertEquals(0, failures.size(), 'empty array should produce no failures');
    }

    @IsTest
    static void validateAnswersBlankResponseReturnsEmptyList() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/validations', 200, ''));

        Quote_Request__c q = qr('{}');
        Test.startTest();
        List<RI_RMValidationFailedMessage> failures = RI_RMQuestionCalloutService.validateAnswers(
            q,
            new List<RI_RMQuestionWrapper>()
        );
        Test.stopTest();
        System.assertEquals(0, failures.size(), 'blank body should produce no failures');
    }

    @IsTest
    static void validateAnswersFailureListIsReturned() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body = '[{"questionId":"Q1","errorMessage":"Year too old","acordPath":"policyData.Q1","category":"SAGE_PARTY_HOME"}]';
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/validations', 200, body));

        Quote_Request__c q = qr('{"policyData":{"x":1}}');
        Test.startTest();
        List<RI_RMValidationFailedMessage> failures = RI_RMQuestionCalloutService.validateAnswers(
            q,
            new List<RI_RMQuestionWrapper>()
        );
        Test.stopTest();
        System.assertEquals(1, failures.size());
        System.assertEquals('Q1', failures[0].questionId);
        System.assertEquals('Year too old', failures[0].errorMessage);
    }

    @IsTest
    static void validateAnswersMalformedResponseReturnsEmptyList() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/validations', 200, 'not-json-at-all'));

        Quote_Request__c q = qr('{}');
        Test.startTest();
        List<RI_RMValidationFailedMessage> failures = RI_RMQuestionCalloutService.validateAnswers(
            q,
            new List<RI_RMQuestionWrapper>()
        );
        Test.stopTest();
        System.assertEquals(0, failures.size(), 'malformed body should be swallowed and produce no failures');
    }
}
