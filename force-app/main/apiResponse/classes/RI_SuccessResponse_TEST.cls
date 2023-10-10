@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_SuccessResponse_TEST {

    final static String STATUS_CODE_KEY = 'statusCode';
    final static String DATA_KEY = 'data';
    final static String MESSAGE_KEY = 'message';
    final static String SUCCESS_MESSAGE = 'This was a success.';

    @isTest
    static void successResponse_noData(){
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            RI_ApiResponseHelper.setResponse(new RI_SuccessResponse(RI_ResponseCode.OK).setMessage(SUCCESS_MESSAGE));
        }
        Test.stopTest();
        Map<String, Object> responseFieldsToValue = (Map<String, Object>)JSON.deserializeUntyped(RestContext.response.responseBody.toString());
        Integer statusCode = (Integer)responseFieldsToValue.get(STATUS_CODE_KEY);
        String message = (String)responseFieldsToValue.get(MESSAGE_KEY);
        system.assertEquals(RI_ResponseCode.OK.getCode(), statusCode, 'The status code should have been set correctly for the response');
        system.assertEquals(SUCCESS_MESSAGE, message, 'The response message should have been changed to the success message');
    }

    @isTest
    static void successResponse_withData(){
        List<String> testStrings = new List<String>();
        for( Integer i = 0; i < 10; i++ ){
            testStrings.add('Count: ' + i);
        }
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            RI_ApiResponseHelper.setResponse(new RI_SuccessResponse(RI_ResponseCode.CREATED)
                .setData(new Map<String, List<String>>{
                    'TestClones' => testStrings.clone(),
                    'TestStrings' => testStrings
                }));
        }
        Test.stopTest();
        Map<String, Object> actualResponse = (Map<String, Object>)JSON.deserializeUntyped(RestContext.response.responseBody.toString());
        Object responseContents = actualResponse.get(DATA_KEY);
        system.assert(responseContents != null, 'We expect data to be populated in the response.');
    }
}
