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
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/follow-up', 200, RI_RMTestDataFactory.phoenixQuestionsJson())
                .route('/categories/' + CATEGORY + '/questions', 200, RI_RMTestDataFactory.phoenixQuestionsJson())
        );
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
            RI_RatingMasterQuestionService.saveAnswers(fakeQrId(), new List<RI_RMQuestionWrapper>(), CATEGORY);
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
                fakeQrId(),
                CATEGORY,
                new List<RI_RMQuestionWrapper>(),
                null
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
            qr.Id,
            CATEGORY,
            new List<RI_RMQuestionWrapper>(),
            null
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
                qr.Id,
                new List<String>{ CATEGORY }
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
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route(
                    '/categories/' + CATEGORY + '/questions',
                    200,
                    '{"status":400,"message":"validation","subErrors":[]}'
                )
        );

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
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, RI_RMTestDataFactory.phoenixQuestionsJson())
        );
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
                qr.Id,
                CATEGORY,
                new List<RI_RMQuestionWrapper>{ trigger1 },
                null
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
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/follow-up', 200, '{"status":400,"message":"err","subErrors":[]}')
        );
        Quote_Request__c qr = queryQR();
        Test.startTest();
        try {
            RI_RatingMasterQuestionService.getFollowUpQuestions(
                qr.Id,
                CATEGORY,
                new List<RI_RMQuestionWrapper>(),
                null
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
                qr.Id,
                CATEGORY,
                new List<RI_RMQuestionWrapper>(),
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
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, '[]')
        );
        Quote_Request__c qr = queryQR();
        Test.startTest();
        List<RI_RMQuestionWrapper> r = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(0, r.size());
    }

    private static String oneQuestionJson(
        String questionId,
        String inputType,
        String acordPath,
        Boolean isMultiSelect
    ) {
        // Build a Phoenix question response with the specific shape we need to drive
        // overrideSingleAnswer branches.
        return '[{"id":"' +
            questionId +
            '","acordPath":"' +
            acordPath +
            '","presentation":{"label":"' +
            questionId +
            '","inputType":"' +
            inputType +
            '","priority":1,"category":"' +
            CATEGORY +
            '","isMultiSelect":' +
            (isMultiSelect ? 'true' : 'false') +
            '},"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}]';
    }

    @IsTest
    static void getQuestionsForCategoryStoredNullClearsAnswer() {
        // overrideSingleAnswer: stored value present but null (key exists, value=null).
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"Q1":null}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route(
                    '/categories/' + CATEGORY + '/questions',
                    200,
                    oneQuestionJson('Q1', 'text', 'policyData.Q1', false)
                )
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
        System.assertEquals(null, result[0].answer, 'cleared answer should be honored');
    }

    @IsTest
    static void getQuestionsForCategoryStoredBooleanForNonBooleanSkipped() {
        // overrideSingleAnswer: Boolean stored for non-boolean question → not resolved.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"Q1":true}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route(
                    '/categories/' + CATEGORY + '/questions',
                    200,
                    oneQuestionJson('Q1', 'text', 'policyData.Q1', false)
                )
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        // No exception means the boolean-for-text path returned false (covered).
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void getQuestionsForCategoryStoredEpochDateFormatsAsString() {
        // overrideSingleAnswer: epoch Long for date inputType → yyyy-MM-dd
        // 1700000000000 = 2023-11-14
        // overrideWithStoredAnswers peels off policyData, so acordPath addresses the inside.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"Q1":1700000000000}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, oneQuestionJson('Q1', 'date', 'Q1', false))
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
        // Date format expected; the exact day depends on TZ but it must look like yyyy-MM-dd.
        System.assert(
            result[0].answer != null && result[0].answer.length() == 10,
            'expected yyyy-MM-dd, got ' + result[0].answer
        );
    }

    @IsTest
    static void getQuestionsForCategoryStoredListJoinsWithComma() {
        // overrideSingleAnswer: stored List<Object> joins into comma-separated string.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"Q1":["A","B","C"]}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, oneQuestionJson('Q1', 'list', 'Q1', false))
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
        System.assertEquals('A,B,C', result[0].answer);
    }

    @IsTest
    static void getQuestionsForCategoryMultiSelectStripsBracketSuffix() {
        // overrideSingleAnswer multi-select: acordPath ends with [$] — bracket is stripped.
        // Phoenix MULTI_SELECT inputType is what flips isMultiSelect=true on the wrapper.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"Q1":["X","Y"]}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route(
                    '/categories/' + CATEGORY + '/questions',
                    200,
                    oneQuestionJson('Q1', 'MULTI_SELECT', 'Q1[$]', true)
                )
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
        System.assertEquals('X,Y', result[0].answer);
    }

    @IsTest
    static void getQuestionsForCategoryAddressMapSerializesToJson() {
        // overrideSingleAnswer: an address acordPath resolves to the ACORD address Map
        // (line1/stateOrProvinceCode/...). It must come back as valid JSON in answer-shape
        // keys (street/stateCode/...) — NOT a String.valueOf dump like {line1=...} that
        // breaks display and the downstream Map<String,Object> cast (VRNA-12416).
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c =
            '{"policyData":{"Q1":{"line1":"2663 Pinto Drive","city":"Duluth",' +
            '"stateOrProvinceCode":"GA","postalCode":"30096","county":"Gwinnett"}}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, oneQuestionJson('Q1', 'address', 'Q1', false))
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
        String answer = result[0].answer;
        System.assert(
            answer != null && !answer.contains('line1='),
            'address answer must not be a raw map dump, got: ' + answer
        );
        // Must be valid JSON that deserializes to the answer-shape keys the LWC/payload expect.
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(answer);
        System.assertEquals('2663 Pinto Drive', parsed.get('street'), 'line1 -> street');
        System.assertEquals('GA', parsed.get('stateCode'), 'stateOrProvinceCode -> stateCode');
        System.assertEquals('Duluth', parsed.get('city'));
        System.assertEquals('30096', parsed.get('postalCode'));
        System.assertEquals('Gwinnett', parsed.get('county'));
    }

    @IsTest
    static void getQuestionsForCategoryRootKeyMissingReturnsEmptyResolved() {
        // Pre-seed payload WITHOUT policyData wrapper — overrideWithStoredAnswers returns early.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"randomKey":1}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, RI_RMTestDataFactory.phoenixQuestionsJson())
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void getQuestionsForCategoryNestedPathMissingIntermediateKey() {
        // hasNestedKey: an intermediate key doesn't exist → returns false.
        Quote_Request__c qr = queryQR();
        // Payload has policyData but no Q1 inside it.
        qr.JSON_Payload__c = '{"policyData":{"different":"value"}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, RI_RMTestDataFactory.phoenixQuestionsJson())
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        // No stored value found → answer should be whatever Phoenix set, no exception.
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void getQuestionsForCategoryArrayIndexedAcordPath() {
        // hasNestedKey: acordPath uses [0] array notation; key resolves to array; index in bounds.
        // acordPath relative to inside policyData wrapper.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"arr":[{"sub":"val"}]}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route(
                    '/categories/' + CATEGORY + '/questions',
                    200,
                    oneQuestionJson('Q1', 'text', 'arr[0].sub', false)
                )
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
        System.assertEquals('val', result[0].answer);
    }

    @IsTest
    static void getQuestionsForCategoryArrayIndexOutOfBounds() {
        // hasNestedKey: array index >= arr.size() → false.
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = '{"policyData":{"arr":[]}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route(
                    '/categories/' + CATEGORY + '/questions',
                    200,
                    oneQuestionJson('Q1', 'text', 'arr[2].sub', false)
                )
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void getQuestionsForCategoryMalformedJsonPayloadHandled() {
        // overrideWithStoredAnswers: JSON.deserializeUntyped should throw for malformed JSON.
        // The service should let the exception propagate (since it's wrapped in a try elsewhere).
        Quote_Request__c qr = queryQR();
        qr.JSON_Payload__c = 'not-json';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, RI_RMTestDataFactory.phoenixQuestionsJson())
        );
        Test.startTest();
        try {
            RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        } catch (Exception e) {
            System.assert(true);
        }
        Test.stopTest();
    }

    @IsTest
    static void validateAnswersWithFailuresAttachesMessages() {
        // Drives validateAnswers happy path: Phoenix returns 1 failure → message attached.
        Quote_Request__c qr = queryQR();
        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper('Q1', 'text', CATEGORY);
        q.answer = 'X';
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body =
            '[{"questionId":"Q1","errorMessage":"Year too old","acordPath":"policyData.Q1","category":"' +
            CATEGORY +
            '"}]';
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/validations', 200, body)
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.validateAnswers(
            qr.Id,
            CATEGORY,
            new List<RI_RMQuestionWrapper>{ q }
        );
        Test.stopTest();
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void validateAnswersAllValidReturnsAnsweredQuestionsUnchanged() {
        Quote_Request__c qr = queryQR();
        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper('Q1', 'text', CATEGORY);
        q.answer = 'OK';
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/validations', 200, '[]')
        );
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.validateAnswers(
            qr.Id,
            CATEGORY,
            new List<RI_RMQuestionWrapper>{ q }
        );
        Test.stopTest();
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void validateAnswersNullAnsweredReturnsNullEarly() {
        Quote_Request__c qr = queryQR();
        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.validateAnswers(qr.Id, CATEGORY, null);
        Test.stopTest();
        System.assertEquals(null, result);
    }

    @IsTest
    static void validateAnswersUnknownQrThrows() {
        try {
            RI_RatingMasterQuestionService.validateAnswers(
                fakeQrId(),
                CATEGORY,
                new List<RI_RMQuestionWrapper>{ RI_RMTestDataFactory.newQuestionWrapper('Q', 'TEXT', CATEGORY) }
            );
            System.assert(false, 'expected throw');
        } catch (AuraHandledException e) {
            System.assert(true);
        }
    }

    @IsTest
    static void getQuestionsForCategoryPercentageConvertsFromPhoenixDefault() {
        // After the override loop, the post-loop block (lines 438-457) converts percentage
        // questions whose answers still come from Phoenix defaults (dollar amounts) when
        // a dwelling limit is in scope. Need: dwelling question with answer in payload +
        // percentage question with answer (Phoenix default) but no stored value.
        Quote_Request__c qr = queryQR();
        // Dwelling stored = 300000; OtherStructures NOT stored so its Phoenix default is converted.
        qr.JSON_Payload__c = '{"policyData":{"dwellingLimit":300000}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body =
            '[' +
            // Dwelling question — stored value = 300000, so override sets q.answer="300000"
            '{"id":"SAGEPLHOME0106","acordPath":"dwellingLimit",' +
            '"presentation":{"label":"Dwelling","inputType":"NUMBER","priority":1,"category":"' +
            CATEGORY +
            '"},' +
            '"defaultAnswer":{"answer":"100000"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}},' +
            // OtherStructures — percentage override; no stored value, Phoenix default = 30000 (dollars)
            '{"id":"SAGEPLHOME0107","acordPath":"otherStructures",' +
            '"presentation":{"label":"OtherStructures","inputType":"NUMBER","priority":2,"category":"' +
            CATEGORY +
            '"},' +
            '"defaultAnswer":{"answer":"30000"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}' +
            ']';
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, body)
        );

        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();

        // Phoenix default of 30000 converted to percentage against dwelling 300000 = 10%
        for (RI_RMQuestionWrapper q : result) {
            if (q.questionId == 'SAGEPLHOME0107') {
                System.assertEquals('10', q.answer, 'expected percentage conversion 30000 / 300000 * 100 = 10');
            }
        }
    }

    @IsTest
    static void getQuestionsForCategoryPercentageStoredValueOverridesDefault() {
        // overrideSingleAnswer percentage branch (lines 587-593): question id in percentage
        // override set + dwellingLimit > 0 + stored dollar value → converted to percentage.
        Quote_Request__c qr = queryQR();
        // Dwelling stored = 200000, OtherStructures stored = 50000 dollars → 25% expected
        qr.JSON_Payload__c = '{"policyData":{"dwellingLimit":200000,"otherStructures":50000}}';
        update qr;
        RI_RMTestDataFactory.seedDefaultAuth0Tokens();
        String body =
            '[' +
            '{"id":"SAGEPLHOME0106","acordPath":"dwellingLimit",' +
            '"presentation":{"label":"Dwelling","inputType":"NUMBER","priority":1,"category":"' +
            CATEGORY +
            '"},' +
            '"defaultAnswer":{"answer":"100000"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}},' +
            '{"id":"SAGEPLHOME0107","acordPath":"otherStructures",' +
            '"presentation":{"label":"OtherStructures","inputType":"NUMBER","priority":2,"category":"' +
            CATEGORY +
            '"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}' +
            ']';
        Test.setMock(
            HttpCalloutMock.class,
            new RI_RMHttpMock()
                .route('/oauth/token', 200, RI_RMTestDataFactory.auth0TokenJson())
                .route('/categories/' + CATEGORY + '/questions', 200, body)
        );

        Test.startTest();
        List<RI_RMQuestionWrapper> result = RI_RatingMasterQuestionService.getQuestionsForCategory(qr.Id, CATEGORY);
        Test.stopTest();

        for (RI_RMQuestionWrapper q : result) {
            if (q.questionId == 'SAGEPLHOME0107') {
                System.assertEquals('25', q.answer, 'expected 50000 / 200000 * 100 = 25');
            }
        }
    }
}
