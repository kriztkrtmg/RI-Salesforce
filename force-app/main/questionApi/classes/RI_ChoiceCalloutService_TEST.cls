@isTest
public class RI_ChoiceCalloutService_TEST {
    
    static final String FAKE_AUTH_TOKEN = '123123123123';
    static final String CHOICE_RESPONSE_BODY = '[{"name":"response body","code":"RESPONSE_BODY"}]';
    static final String QUESTION_ID = 'SAGE_100004';
    static final String QUESTION_TO_GET_CHOICES_FOR = 'SAGE_1099834';

    @isTest
    static void choiceCalloutTest(){
        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        RI_QuestionWrapper answeredQuestion = new RI_QuestionWrapper();
        answeredQuestion.questionId = QUESTION_ID;
        answeredQuestion.answer = 'ANDSDDFE';
        List<RI_QuestionWrapper> answeredQuestions = new List<RI_QuestionWrapper>{ answeredQuestion };
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(CHOICE_RESPONSE_BODY);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(questionRes);
        List<RI_ChoiceWrapper> choices;
        Test.startTest();
        {
            
            Test.setMock(HttpCalloutMock.class, mock);
            choices = RI_ChoiceCalloutService.getChoicesForQuestion(quoteRequest, QUESTION_TO_GET_CHOICES_FOR, answeredQuestions);

        }
        Test.stopTest();
        System.assert(!choices.isEmpty(), 'Choices should be returned and parsed from the api');
    }
}
