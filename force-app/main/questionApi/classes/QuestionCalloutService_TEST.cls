@isTest
public class QuestionCalloutService_TEST {
    static final String FAKE_AUTH_TOKEN = '123123123123';
    static final List<String> CARRIER_LIST = new List<String>{'PROGRESSIVE', 'HIPPO'};
    static Quote_Request__c quoteRequest;

    @isTest
    static void getQuestionsTest(){
        quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = LineOfBusinessType.HOME.name();
        QuestionApiResponse apiResponse;
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(QUESTION_PAYLOAD);
        RenegadeCalloutServiceMockImpl mock = new RenegadeCalloutServiceMockImpl(RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            apiResponse = QuestionCalloutService.getQuestionsByCategory(quoteRequest, 'SAGE_DRIVER');
        }
        Test.stopTest();
        System.assert(!apiResponse.questions.isEmpty(), 'There should be questions returned from the API');
    }

    @isTest
    static void getFollowUpQuestionTest(){
        quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = LineOfBusinessType.HOME.name();
        Property__c property = new Property__c();
        quoteRequest.Property__c = property.Id;
        QuestionApiResponse apiResponse;
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(QUESTION_PAYLOAD);
        RenegadeCalloutServiceMockImpl mock = new RenegadeCalloutServiceMockImpl(RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            apiResponse = QuestionCalloutService.getFollowUpQuestions(quoteRequest, generateAnsweredQuestions());
        }
        Test.stopTest();
        System.assert(!apiResponse.questions.isEmpty(), 'The follow up questions should have been parsed correctly');
    }

    @isTest
    static void getQuestionsErrorTest(){
        quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = LineOfBusinessType.HOME.name();
        QuestionApiResponse apiResponse;
        RenegadeCalloutServiceMockImpl mock = new RenegadeCalloutServiceMockImpl(RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(ERROR_JSON);
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            apiResponse = QuestionCalloutService.getQuestionsByCategory(quoteRequest, 'SAGE_DRIVER');
        }
        Test.stopTest();
        System.assert(apiResponse.hasErrored(), 'There should be errors parsed from the API response');
    }

    static List<QuestionWrapper> generateAnsweredQuestions(){
        QuestionWrapper qr = new QuestionWrapper();
        qr.answer = 'Truck';
        qr.questionId = 'vehicleType';
        qr.acordPath = 'vehicles[0].vehicleType';
        qr.inputType = 'text';
        QuestionWrapper qa = new QuestionWrapper();
        qa.answer = false;
        qa.questionId = 'blind';
        qa.acordPath = 'vehicles[0].blind';
        qa.inputType = 'boolean';
        QuestionWrapper qt = new QuestionWrapper();
        qt.answer = 'Truck';
        qt.questionId = 'preferedVehicleType';
        qt.acordPath = 'driver.preferedVehicleType';
        qt.inputType = 'text';
        QuestionWrapper qs = new QuestionWrapper();
        qs.answer = '2022-01-01';
        qs.questionId = 'birthdate';
        qs.acordPath = 'driver.birthdate';
        qs.inputType = 'date';
        QuestionWrapper qq = new QuestionWrapper();
        qq.answer = 12;
        qq.questionId = 'age';
        qq.acordPath = 'insured.driver.children[0].age';
        qq.inputType = 'integer';
        return new List<QuestionWrapper>{ qr,qa,qt,qq,qs };
    }
    /** 
     * JSON Payloads
     */
    static final String ERROR_JSON = '{"status":400,"message":"Invalid value","subErrors":[{"fieldName":"carriers","message":"must not be null"}]}';

    static final String CHOICE_JSON = '"choices":[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
    static final String PROP_JSON = '{"propagationCondition":{"operator":"EQUAL","constantValue":["SUSPENDED","ACCWITHPEDESTRIAN"]}}';
    static final String VALIDATION_JSON = '"operator":"LESS_THAN","constantValue":"100"';
    static final String PRESENTATION_JSON = '"priority":1,"row":1,"column":1,"label":"License Status","inputType":"SEARCHABLE_LIST","validate":false,"mandatory":true,"validationCondition":{'+VALIDATION_JSON+'},"category":"SAGE_DRIVER"';
    @TestVisible 
    static final String QUESTION_PAYLOAD = '[{"id":"SAGEPL0040", "acordPath":"driver.firstName", "choiceDetail":{'+CHOICE_JSON+'},"type":"SIMPLE","elementName":"driverLicense","defaultAnswer":{},"propagation":['+PROP_JSON+'],"presentation":{'+PRESENTATION_JSON+'},"links":[]}]';
}
