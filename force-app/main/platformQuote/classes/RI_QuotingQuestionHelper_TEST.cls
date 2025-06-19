@IsTest
public with sharing class RI_QuotingQuestionHelper_TEST {
    @IsTest
    static void shouldReturnChoicesForQuestion() {
        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        insert quoteRequest;

        String rawChoices = '[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(rawChoices)
        );
        HttpResponse choiceResponse = new HttpResponse();
        choiceResponse.setStatusCode(200);
        List<RI_ChoiceWrapper> expectedResults = (List<RI_ChoiceWrapper>) JSON.deserialize(
            rawChoices,
            List<RI_ChoiceWrapper>.class
        );
        choiceResponse.setBody(rawChoices);
        mock.addResponse(choiceResponse);

        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            List<RI_ChoiceWrapper> result = RI_QuotingQuestionHelper.getChoicesForQuestionWithAnswers(
                quoteRequest.Id,
                'questionId',
                new List<RI_QuestionWrapper>()
            );
            System.assertEquals(expectedResults.size(), result.size(), 'Should return choices for question.');
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnChoicesForTypeahead() {
        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        insert quoteRequest;

        String rawChoices = '[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(rawChoices)
        );
        HttpResponse choiceResponse = new HttpResponse();
        choiceResponse.setStatusCode(200);
        List<RI_ChoiceWrapper> expectedResults = (List<RI_ChoiceWrapper>) JSON.deserialize(
            rawChoices,
            List<RI_ChoiceWrapper>.class
        );
        choiceResponse.setBody(rawChoices);
        mock.addResponse(choiceResponse);

        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            List<RI_ChoiceWrapper> result = RI_QuotingQuestionHelper.getChoicesForTypeahead(
                quoteRequest.Id,
                'questionId',
                'searchText',
                true
            );
            System.assertEquals(expectedResults.size(), result.size(), 'Should return choices for typeahead question.');
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnPlaceDetailsFromPlaceId() {
        Renegade_Org_Settings__c orgSettings = new Renegade_Org_Settings__c(
            Name = 'Setting 1',
            Enigma_IV__c = 'WENQQzFtSE9CT1hkeHVRaw==',
            Google_Api_Key__c = 'Z29vZ2xlLmNvbS9hcGk=',
            Enigma_Key__c = 'UmhhNHJGaE5YMHc1akJGZU5adkdmeTNFQlZrMVBGRks='
        );
        insert orgSettings;

        RI_GoogleApiResponseClasses.GoogleDetailsResponse detailResponse = RI_TestUtility.getMockedDetailsResponse();
        String rawResponse = JSON.serialize(detailResponse);

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(rawResponse, 200);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            Map<String, String> details = RI_QuotingQuestionHelper.getPlaceDetails('placeId');
            System.assert(details.size() > 0, 'Details should not be empty.');
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnPlaceDetailsFromSearchTerm() {
        Renegade_Org_Settings__c orgSettings = new Renegade_Org_Settings__c(
            Name = 'Setting 1',
            Enigma_IV__c = 'WENQQzFtSE9CT1hkeHVRaw==',
            Google_Api_Key__c = 'Z29vZ2xlLmNvbS9hcGk=',
            Enigma_Key__c = 'UmhhNHJGaE5YMHc1akJGZU5adkdmeTNFQlZrMVBGRks='
        );
        insert orgSettings;

        RI_GoogleApiResponseClasses.GooglePlacesResponse detailResponse = RI_TestUtility.getMockedPlacesResponse();
        String rawResponse = JSON.serialize(detailResponse);

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(rawResponse, 200);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            List<Map<String, Object>> details = RI_QuotingPicklistController.getAddressesForTerm('Atlanta');
            System.assert(details.size() > 0, 'Details should not be empty.');
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnFollowupQuestions() {
        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        insert quoteRequest;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(RI_TestUtility.QUESTION_PAYLOAD);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(RI_TestUtility.QUESTION_PAYLOAD)
        );
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            List<RI_QuestionWrapper> questions = RI_QuotingQuestionHelper.getFollowUpQuestion(
                quoteRequest.Id,
                'SAGE_DRIVER',
                RI_QuestionCalloutService_TEST.generateAnsweredQuestions(),
                'assetId',
                false,
                new List<RI_QuestionWrapper>()
            );
            System.assert(questions.size() == 1, 'Should return follow up questions.');
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnSavedVehicleQuestions() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Vehicle__c vehicle = new Vehicle__c();
        vehicle.VIN__c = '5J8TB1H58BA002459';
        vehicle.Account__c = account.Id;
        insert vehicle;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Vehicles__c = String.valueOf(vehicle.Id);
        insert quoteRequest;

        RI_QuestionRequestWrapper requestWrapper = RI_TestUtility.getMockedQuestionRequestWrapper(
            quoteRequest.Id,
            vehicle.Id,
            'Vehicle',
            'SAGE_VEHICLE'
        );
        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Vehicle__c');

        Test.startTest();
        {
            List<RI_QuotingQuestionHelper.PopulatedQuestionWrapper> questions = RI_QuotingQuestionHelper.fetchSavedAssetQuestions(
                requestWrapper
            );
            System.assert(questions.get(0).questions.size() == 2, 'Should return saved vehicle questions.');
            System.assertEquals(
                'VIN: 5J8TB1H58BA002459',
                questions.get(0).displayName,
                'Should return vehicle display name as VIN: 5J8TB1H58BA002459'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnSavedDriverQuestions() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Driver__c driver = new Driver__c();
        driver.First_Name__c = 'Superman';
        driver.Last_Name__c = 'Batman';
        driver.Date_of_Birth__c = Date.today().addDays(-15);
        driver.Account__c = account.Id;
        insert driver;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Drivers__c = String.valueOf(driver.Id);
        insert quoteRequest;

        RI_QuestionRequestWrapper requestWrapper = RI_TestUtility.getMockedQuestionRequestWrapper(
            quoteRequest.Id,
            driver.Id,
            'Driver',
            'SAGE_DRIVER'
        );
        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');

        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(RI_TestUtility.QUESTION_PAYLOAD);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(
            RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock(RI_TestUtility.QUESTION_PAYLOAD)
        );
        mock.addResponse(questionRes);

        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            List<RI_QuotingQuestionHelper.PopulatedQuestionWrapper> questions = RI_QuotingQuestionHelper.fetchSavedAssetQuestions(
                requestWrapper
            );
            System.assert(questions.get(0).questions.size() == 5, 'Should return saved driver questions.');
            System.assertEquals(
                'Batman, Superman',
                questions.get(0).displayName,
                'Should return driver display name as Batman Superman'
            );
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnSavedAccidentViolationQuestions() {
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = 'Accident';
        insert policy;

        Driver__c driver = new Driver__c();
        driver.First_Name__c = 'Superman';
        driver.Last_Name__c = 'Batman';
        driver.Date_of_Birth__c = Date.today().addDays(-15);
        driver.Account__c = account.Id;
        insert driver;

        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        quoteRequest.Policy__c = policy.Id;
        quoteRequest.Drivers__c = String.valueOf(driver.Id);
        insert quoteRequest;

        RI_QuestionRequestWrapper requestWrapper = RI_TestUtility.getMockedQuestionRequestWrapper(
            quoteRequest.Id,
            driver.Id,
            'Accident_Violation',
            'SAGE_DRIVER'
        );
        requestWrapper.questions.get(0).questionId = 'SAGE_PLAUTO_00018';
        requestWrapper.questions.get(0).hasFormQuestions = true;
        List<List<RI_QuestionWrapper>> formQuestions = new List<List<RI_QuestionWrapper>>();
        formQuestions.add(getMockedQuestions());
        requestWrapper.formEntries = formQuestions;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_TestUtility.generateQuoteFieldDefinitionObjects('Driver__c');

        Test.startTest();
        {
            List<RI_QuotingQuestionHelper.PopulatedQuestionWrapper> questions = RI_QuotingQuestionHelper.fetchSavedAssetQuestions(
                requestWrapper
            );
            System.assert(questions.size() == 1, 'Should return saved driver questions.');
            System.assert(
                questions.get(0).questions.size() == 4,
                'Should return accident violation question in form entries'
            );
            System.assertEquals('Violation#1', questions.get(0).displayName, 'Should return violation as Violation#1.');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetFirstQuestionHeaderApi() {
        String lob = 'AUTO';

        Test.startTest();
        String apiName = RI_QuotingQuestionHelper.getFirstQuestionHeaderApi(lob);
        Test.stopTest();

        System.assertEquals('FIRST_HEADER', apiName, 'API Name should be returned for valid metadata match');
    }

    @isTest
    static void failTestGetFirstQuestionHeaderApi() {
        String lob = 'NonexistentLOB';

        Test.startTest();
        String apiName = RI_QuotingQuestionHelper.getFirstQuestionHeaderApi(lob);
        Test.stopTest();

        System.assertEquals(null, apiName, 'Should return null if no matching record');
    }

    private static List<RI_QuestionWrapper> getMockedQuestions() {
        List<RI_QuestionWrapper> testAnsweredQuestions = new List<RI_QuestionWrapper>();
        RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
        questionWrapper2.inputType = 'boolean';
        questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
        questionWrapper2.sourceObjectType = 'Vehicle__c';
        questionWrapper2.questionId = 'SAGEPL0043';
        questionWrapper2.acordPath = 'vehicles[0].brakes';
        questionWrapper2.answer = 'NO';
        testAnsweredQuestions.add(questionWrapper2);
        return testAnsweredQuestions;
    }
}
