@IsTest
public with sharing class RI_QuotingQuestionHelper_TEST {

    @IsTest
    static void shouldReturnChoicesForQuestion() {
        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        insert quoteRequest;

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        HttpResponse choiceResponse = new HttpResponse();
        choiceResponse.setStatusCode(200);
        String rawChoices = '[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
        List<RI_ChoiceWrapper> expectedResults = ( List<RI_ChoiceWrapper> ) JSON.deserialize(rawChoices, List<RI_ChoiceWrapper>.class);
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

        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        HttpResponse choiceResponse = new HttpResponse();
        choiceResponse.setStatusCode(200);
        String rawChoices = '[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
        List<RI_ChoiceWrapper> expectedResults = ( List<RI_ChoiceWrapper> ) JSON.deserialize(rawChoices, List<RI_ChoiceWrapper>.class);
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
        Renegade_Org_Settings__c orgSettings = 
            new Renegade_Org_Settings__c(Name = 'Setting 1', Enigma_IV__c = 'WENQQzFtSE9CT1hkeHVRaw==', Google_Api_Key__c = 'Z29vZ2xlLmNvbS9hcGk=',
                                         Enigma_Key__c = 'UmhhNHJGaE5YMHc1akJGZU5adkdmeTNFQlZrMVBGRks=');
        insert orgSettings;

        RI_GoogleApiResponseClasses.GoogleDetailsResponse detailResponse = RI_AddressHelpers_TEST.getMockedDetailsResponse();
        String rawResponse = JSON.serialize(detailResponse); 
        
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(rawResponse, 200);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            Map<String,String> details = RI_QuotingQuestionHelper.getPlaceDetails('placeId');
            System.assert(details.size() > 0, 'Details should not be empty.');
        }
        Test.stopTest();
    }

    @IsTest
    static void shouldReturnFollowupQuestions() {
        Quote_Request__c quoteRequest = RI_TestUtility.createQuoteRequest();
        insert quoteRequest;

        RI_QuoteFieldDefinitionSelector.mockedData = RI_QuotingController_TEST.generateQuoteFieldDefinitionObjects();
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(RI_QuestionCalloutService_TEST.QUESTION_PAYLOAD);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            List<RI_QuestionWrapper> questions = RI_QuotingQuestionHelper.getFollowUpQuestion(quoteRequest.Id, 'SAGE_DRIVER', RI_QuestionCalloutService_TEST.generateAnsweredQuestions(), 'assetId', false, new List<RI_QuestionWrapper>());
            System.assert(questions.size() == 1, 'Should return follow up questions.');
        }
        Test.stopTest();
    }

    private static List<RI_QuestionWrapper> getMockedQuestions() {
        List<RI_QuestionWrapper> testAnsweredQuestions = new List<RI_QuestionWrapper>();
        RI_QuestionWrapper questionWrapper2 = new RI_QuestionWrapper();
        questionWrapper2.inputType = 'boolean';
        questionWrapper2.sfObjectFieldSource = 'Anti_Lock_Brakes__c';
        questionWrapper2.sourceObjectType = 'Vehicle__c';
        questionWrapper2.questionId = 'SAGEPL0043';
        questionWrapper2.answer = 'NO';
        testAnsweredQuestions.add(questionWrapper2);
        return testAnsweredQuestions;
    }

}