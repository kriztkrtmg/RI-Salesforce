@isTest
public class RI_QuestionCalloutService_TEST {
    static final String FAKE_AUTH_TOKEN = '123123123123';
    static final List<String> CARRIER_LIST = new List<String>{'PROGRESSIVE', 'HIPPO'};
    static Quote_Request__c quoteRequest;

    @isTest
    static void getQuestionsTest(){
        quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        RI_QuestionApiResponse apiResponse;
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(QUESTION_PAYLOAD);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            apiResponse = RI_QuestionCalloutService.getQuestionsByCategory(quoteRequest, 'SAGE_DRIVER');
        }
        Test.stopTest();
        System.assert(!apiResponse.questions.isEmpty(), 'There should be questions returned from the API');
    }

    @isTest
    static void getFollowUpQuestionTest(){
        quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        Property__c property = new Property__c();
        quoteRequest.Property__c = property.Id;
        RI_QuestionApiResponse apiResponse;
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(QUESTION_PAYLOAD);
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            apiResponse = RI_QuestionCalloutService.getFollowUpQuestions(quoteRequest, generateAnsweredQuestions());
        }
        Test.stopTest();
        System.assert(!apiResponse.questions.isEmpty(), 'The follow up questions should have been parsed correctly');
    }

    @isTest
    static void getQuestionsErrorTest(){
        quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        RI_QuestionApiResponse apiResponse;
        RI_RenegadeCalloutServiceMockImpl mock = new RI_RenegadeCalloutServiceMockImpl(RI_RenegadeAuthCalloutService_TEST.getAuthResponseMock());
        HttpResponse questionRes = new HttpResponse();
        questionRes.setStatusCode(200);
        questionRes.setBody(ERROR_JSON);
        mock.addResponse(questionRes);
        Test.startTest();
        {
            Test.setMock(HttpCalloutMock.class, mock);
            apiResponse = RI_QuestionCalloutService.getQuestionsByCategory(quoteRequest, 'SAGE_DRIVER');
        }
        Test.stopTest();
        System.assert(apiResponse.hasErrored(), 'There should be errors parsed from the API response');
    }

    public static List<RI_QuestionWrapper> generateAnsweredQuestions(){
        RI_QuestionWrapper qr = new RI_QuestionWrapper();
        qr.answer = 'Truck';
        qr.questionId = 'vehicleType';
        qr.acordPath = 'vehicles[0].vehicleType';
        qr.inputType = 'text';
        RI_QuestionWrapper qa = new RI_QuestionWrapper();
        qa.answer = false;
        qa.questionId = 'blind';
        qa.acordPath = 'vehicles[0].blind';
        qa.inputType = 'boolean';
        RI_QuestionWrapper qt = new RI_QuestionWrapper();
        qt.answer = 'Truck';
        qt.questionId = 'preferedVehicleType';
        qt.acordPath = 'driver.preferedVehicleType';
        qt.inputType = 'text';
        RI_QuestionWrapper qs = new RI_QuestionWrapper();
        qs.answer = '2022-01-01';
        qs.questionId = 'birthdate';
        qs.acordPath = 'driver.birthdate';
        qs.inputType = 'date';
        RI_QuestionWrapper qq = new RI_QuestionWrapper();
        qq.answer = 12;
        qq.questionId = 'age';
        qq.acordPath = 'insured.driver.children[0].age';
        qq.inputType = 'integer';
        return new List<RI_QuestionWrapper>{ qr,qa,qt,qq,qs };
    }
    /** 
     * JSON Payloads
     */
    static final String ERROR_JSON = '{"status":400,"message":"Invalid value","subErrors":[{"fieldName":"carriers","message":"must not be null"}]}';

    @TestVisible 
    static final String CHOICE_JSON = '"choices":[{"name":"Valid","code":"VALID","priority":1,"selected":false,"neglectsOther":false},{"name":"Permit","code":"PERMIT","priority":2,"selected":false,"neglectsOther":false}]';
    static final String PROP_JSON = '{"propagationCondition":{"operator":"EQUAL","constantValue":["SUSPENDED","ACCWITHPEDESTRIAN"]}}';
    static final String VALIDATION_JSON = '"operator":"LESS_THAN","constantValue":"100"';
    static final String PRESENTATION_JSON = '"priority":1,"row":1,"column":1,"label":"License Status","inputType":"SEARCHABLE_LIST","validate":false,"mandatory":true,"validationCondition":{'+VALIDATION_JSON+'},"category":"SAGE_DRIVER"';
    @TestVisible 
    static final String QUESTION_PAYLOAD = '[{"id":"SAGEPL0040", "category":"SAGE_DRIVER", "acordPath":"driver.firstName", "choiceDetail":{'+CHOICE_JSON+'},"type":"SIMPLE","elementName":"driverLicense","defaultAnswer":{},"propagation":['+PROP_JSON+'],"presentation":{'+PRESENTATION_JSON+'},"links":[]}]';
}
