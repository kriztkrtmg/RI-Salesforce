@isTest
public class RI_QuoteSubmissionPayloadGenerator_TEST {
    static final String STREET_ADDRESS = '123 Sample Street';
    
    @isTest
    static void testDateConversionQuestion(){
        Object dateString = '2022-01-01';
        String questionType = 'DATE';
        Test.startTest();
            RI_QuoteSubmissionPayloadGenerator generator = new RI_QuoteSubmissionPayloadGenerator();
            Object finalDate = generator.convertAnswerForType(dateString, questionType);
        Test.stopTest();
        //We have to test this way and not for a specific value, since we use Time.Now in the conversion
        //Depending on how long the test takes to run the seconds could be off throwing an incorrect failure.
        System.assert(finalDate != null, 'The epoch time should be returned.');
    }

    @isTest
    static void addressCreationTest(){
        Object addressData = new Map<Object, Object>{
            'city' => 'New york',
            'state' => 'ny',
            'street' => STREET_ADDRESS,
            'postalCode' => '10001',
            'county' => 'New York County'
        };
        Test.startTest();
            RI_QuoteSubmissionPayloadGenerator generator = new RI_QuoteSubmissionPayloadGenerator();
            Object answer = generator.convertAnswerForType(addressData, 'address');
        Test.stopTest();
        System.assert(answer instanceof Map<String, Object>, 'The answer should be a map.');
        Map<String, Object> convertedAnswer = ( Map<String, Object> ) answer;
        System.assertEquals(STREET_ADDRESS, convertedAnswer.get('line1'), 'The answer should have been built with the correct street name');
    }

    //UNKNOW-USAGE
    /*@IsTest
    static void testBuildQuoteSubmissionFromQuestions() {
        Contact contact = TestUtility.createContact();
        contact.Id = null;
        contact.MailingState = 'Texas';
        contact.MailingStateCode = 'TX';
        insert contact;

        Opportunity opportunity = TestUtility.createOpportunity(
            Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Personal').getRecordTypeId()
        );
        opportunity.Id = null;
        opportunity.Primary_Contact__c = contact.Id;
        insert opportunity;

        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ENCOMPASS,PROGRESSIVE';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.HOME.name();
        quoteRequest.Opportunity__c = opportunity.Id;
        insert quoteRequest;

        List<RI_QuestionWrapper> questions = new List<RI_QuestionWrapper>();
        RI_QuestionWrapper dwell = new RI_QuestionWrapper();
        dwell.questionId = 'SAGEPLHOME0106';
        dwell.answer = 100000;
        dwell.inputType = 'Integer';
        dwell.acordPath = 'home.dwell';
        questions.add(dwell);
        RI_QuestionWrapper os = new RI_QuestionWrapper();
        os.questionId = 'SAGEPLHOME0107';
        os.answer = '25';
        os.inputType = 'Percentage';
        os.acordPath = 'home.os';
        questions.add(os);
        RI_QuestionWrapper personal = new RI_QuestionWrapper();
        personal.questionId = 'SAGEPLHOME0108';
        personal.answer = '28';
        personal.inputType = 'Percentage';
        personal.acordPath = 'home.personal';
        questions.add(personal);
        RI_QuestionWrapper lou = new RI_QuestionWrapper();
        lou.questionId = 'SAGEPLHOME0109';
        lou.answer = '39';
        lou.inputType = 'Percentage';
        lou.acordPath = 'home.lou';
        questions.add(lou);

        RI_QuoteSubmissionPayloadGenerator payloadGenerator = new RI_QuoteSubmissionPayloadGenerator();
        payloadGenerator.setQuestions(questions);
        payloadGenerator.setQuoteRequest(quoteRequest);

        Map<String, Object> quoteSubmissions = new Map<String, Object>();
        Test.startTest();
        quoteSubmissions = payloadGenerator.buildQuoteSubmissionFromQuestions(null);
        Test.stopTest();

        System.assertNotEquals(0, quoteSubmissions.size(), 'Map is empty.');
    }*/
}
