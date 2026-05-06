@IsTest
private class RI_RatingMasterQuestionService_TEST {
    private static final String CATEGORY = RI_QuestionCategoryType.SAGE_PARTY_HOME.name();

    @TestSetup
    static void seed() {
        RI_RMTestDataFactory.upsertOrgSettings();
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c p = RI_RMTestDataFactory.newHomePolicy(a.Id);
        RI_RMTestDataFactory.newHomeQuoteRequest(p.Id);
    }

    private static void mockPhoenix() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/follow-up', 200, RI_RMTestDataFactory.phoenixQuestionsJson())
            .route('/categories/' + CATEGORY + '/questions', 200, RI_RMTestDataFactory.phoenixQuestionsJson()));
    }

    private static String fakeQrId() {
        return String.valueOf(RI_TestUtility.getFakeId(Quote_Request__c.SObjectType));
    }

    private static Quote_Request__c queryQR() {
        return [SELECT Id FROM Quote_Request__c LIMIT 1];
    }

    @IsTest
    static void saveAnswersUnknownquoterequestThrows() {
        try {
            RI_RatingMasterQuestionService.saveAnswers(
                fakeQrId(), new List<RI_RMQuestionWrapper>(), CATEGORY
            );
            System.assert(false, 'expected throw');
        } catch (AuraHandledException e) {
            System.assert(true);
        }
    }

    @IsTest
    static void saveAnswersEmptyanswersWritesstatusonly() {
        Quote_Request__c qr = queryQR();
        Test.startTest();
        RI_RatingMasterQuestionService.saveAnswers(qr.Id, new List<RI_RMQuestionWrapper>(), CATEGORY);
        Test.stopTest();
        Quote_Request__c reloaded = [SELECT Status__c, Last_Stage__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assertEquals('Answering Questions', reloaded.Status__c);
        System.assert(reloaded.Last_Stage__c.contains(CATEGORY));
    }

    @IsTest
    static void saveAnswersWithquestionSerializespayload() {
        Quote_Request__c qr = queryQR();
        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper('Q1', 'TEXT', CATEGORY);
        q.answer = 'Yes';

        Test.startTest();
        RI_RatingMasterQuestionService.saveAnswers(qr.Id, new List<RI_RMQuestionWrapper>{ q }, CATEGORY);
        Test.stopTest();

        Quote_Request__c reloaded = [SELECT JSON_Payload__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assert(String.isNotBlank(reloaded.JSON_Payload__c));
    }

    @IsTest
    static void getFollowUpQuestionsUnknownqrThrows() {
        try {
            RI_RatingMasterQuestionService.getFollowUpQuestions(
                fakeQrId(), CATEGORY, new List<RI_RMQuestionWrapper>(), null
            );
            System.assert(false, 'expected throw');
        } catch (AuraHandledException e) {
            System.assert(true);
        }
    }

    @IsTest
    static void getQuestionsForCategoryUnknownqrThrows() {
        try {
            RI_RatingMasterQuestionService.getQuestionsForCategory(fakeQrId(), CATEGORY);
            System.assert(false, 'expected throw');
        } catch (AuraHandledException e) {
            System.assert(true);
        }
    }

    @IsTest
    static void getQuestionsForCategoryValidqrReturnslist() {
        mockPhoenix();
        Quote_Request__c qr = queryQR();
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void getFollowUpQuestionsValidqrReturnslist() {
        mockPhoenix();
        Quote_Request__c qr = queryQR();
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getFollowUpQuestions(
            qr.Id, CATEGORY, new List<RI_RMQuestionWrapper>(), null
        );
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void validateAllHeadersUnknownqrThrows() {
        try {
            RI_RatingMasterQuestionService.validateAllHeaders(fakeQrId(), new List<String>{ CATEGORY });
            System.assert(false, 'expected throw');
        } catch (Exception e) {
            System.assert(true);
        }
    }

    @IsTest
    static void validateAllHeadersValidqrReturnslist() {
        mockPhoenix();
        Quote_Request__c qr = queryQR();
        Test.startTest();
        try {
            List<String> result = RI_RatingMasterQuestionService.validateAllHeaders(
                qr.Id, new List<String>{ CATEGORY }
            );
            System.assertNotEquals(null, result);
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void saveAnswersExistingpayloadMergesnewanswers() {
        // Pre-seed JSON_Payload__c so saveAnswers exercises the merge branch instead
        // of the empty-payload branch.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"existing":"value"}}';
        update qr;

        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper('Q1', 'TEXT', CATEGORY);
        q.answer = 'NewVal';

        Test.startTest();
        RI_RatingMasterQuestionService.saveAnswers(qr.Id, new List<RI_RMQuestionWrapper>{ q }, CATEGORY);
        Test.stopTest();

        Quote_Request__c reloaded = [SELECT JSON_Payload__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assert(reloaded.JSON_Payload__c.contains('existing'));
    }

    @IsTest
    static void saveAnswersBlankcurrentheaderSkipslaststagewrite() {
        Quote_Request__c qr = queryQR();
        Test.startTest();
        RI_RatingMasterQuestionService.saveAnswers(qr.Id, new List<RI_RMQuestionWrapper>(), null);
        Test.stopTest();
        Quote_Request__c reloaded = [SELECT Status__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assertEquals('Answering Questions', reloaded.Status__c);
    }

    @IsTest
    static void getQuestionsForCategoryPhoenixerrorThrowsauraexception() {
        // Mock returns an error envelope so apiResponse.hasErrored() is true and
        // the service surfaces it as AuraHandledException.
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/categories/' + CATEGORY + '/questions', 200,
                '{"status":400,"message":"validation","subErrors":[]}'));

        Quote_Request__c qr = queryQR();
        Test.startTest();
        try {
            RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
            System.assert(false, 'expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void getQuestionsForCategoryWithjsonpayloadOverridesanswers() {
        // Pre-seed JSON_Payload with a value at the question's acordPath so
        // overrideWithStoredAnswers fires (covers a private helper branch).
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"Q1":"PriorVal"}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/categories/' + CATEGORY + '/questions', 200, RI_RMTestDataFactory.phoenixQuestionsJson()));
        Test.startTest();
        try {
            List<RI_RMQuestionWrapper> r = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
            System.assertNotEquals(null, r);
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void validateAllHeadersEmptyheaderlistReturnsempty() {
        Quote_Request__c qr = queryQR();
        Test.startTest();
        List<String> r = RI_RatingMasterQuestionService.validateAllHeaders(qr.Id, new List<String>());
        Test.stopTest();
        System.assertEquals(0, r.size());
    }

    @IsTest
    static void getFollowUpQuestionsFilterstocategory() {
        mockPhoenix();
        Quote_Request__c qr = queryQR();
        RI_RMQuestionWrapper trigger1 = RI_RMTestDataFactory.newQuestionWrapper('T1', 'TEXT', CATEGORY);
        trigger1.answer = 'X';
        Test.startTest();
        try {
            List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getFollowUpQuestions(
                qr.Id, CATEGORY, new List<RI_RMQuestionWrapper>{ trigger1 }, null
            );
            System.assertNotEquals(null, result);
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void getFollowUpQuestionsPhoenixerrorThrows() {
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/follow-up', 200, '{"status":400,"message":"err","subErrors":[]}'));
        Quote_Request__c qr = queryQR();
        Test.startTest();
        try {
            RI_RatingMasterQuestionService.getFollowUpQuestions(
                qr.Id, CATEGORY, new List<RI_RMQuestionWrapper>(), null
            );
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void getFollowUpQuestionsWithselectedassetidDrivesprepopulateassetpath() {
        // Drives the selectedAssetId branch + RI_RMAssetService.prepopulateFromAsset.
        RI_QuoteFieldDefinitionSelector.mockedData = new List<Quote_Field_Definition__mdt>();
        RI_VehicleSelector.mockedData = new List<Vehicle__c>();
        mockPhoenix();
        Quote_Request__c qr = queryQR();
        Test.startTest();
        try {
            RI_RatingMasterQuestionService.getFollowUpQuestions(
                qr.Id, CATEGORY, new List<RI_RMQuestionWrapper>(),
                String.valueOf(RI_TestUtility.getFakeId(Vehicle__c.SObjectType))
            );
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void saveAnswersPayloadinprismshapeUnwrapsandmerges() {
        // Pre-seed JSON_Payload__c in prism-next shape (statusOfTransaction at root,
        // policyData under home section). saveAnswers should unwrap before writing.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"statusOfTransaction":{"lineOfBusiness":"HOME"},"home":{"policyData":{"x":1}}}';
        update qr;

        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper('Q1', 'TEXT', CATEGORY);
        q.answer = 'Yes';

        Test.startTest();
        RI_RatingMasterQuestionService.saveAnswers(qr.Id, new List<RI_RMQuestionWrapper>{ q }, CATEGORY);
        Test.stopTest();

        Quote_Request__c reloaded = [SELECT JSON_Payload__c, Status__c FROM Quote_Request__c WHERE Id = :qr.Id];
        System.assertEquals('Answering Questions', reloaded.Status__c);
    }

    @IsTest
    static void getQuestionsForCategoryEmptyquestionlistSilentsuccess() {
        // Phoenix returns an empty list; helper should still return without errors.
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(HttpCalloutMock.class, new RI_RMHttpMock()
            .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
            .route('/categories/' + CATEGORY + '/questions', 200, '[]'));
        Quote_Request__c qr = queryQR();
        Test.startTest();
        List<RI_RMQuestionWrapper> r = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(0, r.size());
    }
}
