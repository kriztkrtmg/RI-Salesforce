@isTest
public class ApiResponseHelper_TEST {

    final static ResponseCode EXPECTED_RESPONSE_CODE = ResponseCode.OK;
    final static String STATUS_CODE_KEY = 'statusCode';
    
    @isTest
    static void exceptionsTest(){
        Test.startTest();
        {
            system.assertEquals(ResponseCode.CONFLICT, ApiResponseHelper.getResponseCodeForException(new QueryException()));
            system.assertEquals(ResponseCode.BAD_REQUEST, ApiResponseHelper.getResponseCodeForException(new MissingParamException()));
            system.assertEquals(ResponseCode.CONFLICT, ApiResponseHelper.getResponseCodeForException(new ConflictException()));
            system.assertEquals(ResponseCode.SERVER_ERROR, ApiResponseHelper.getResponseCodeForException(new DmlException()));
        }
        Test.stopTest();
    }

    @isTest
    static void setResponseTest(){
        
        SuccessResponse responseToSet = new SuccessResponse(EXPECTED_RESPONSE_CODE);
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            ApiResponseHelper.setResponse(responseToSet);
        }
        Test.stopTest();
        system.assertEquals(EXPECTED_RESPONSE_CODE.getCode(), RestContext.response.statusCode, 'The restcontext should have the correct status code set.');
        Map<String, Object> responseBody = (Map<String, Object>)JSON.deserializeUntyped(RestContext.response.responseBody.toString());
        Integer responseBodyCode = (Integer)responseBody.get(STATUS_CODE_KEY);
        system.assertEquals(EXPECTED_RESPONSE_CODE.getCode(), responseBodyCode, 'The response body\'s code should match the restcontext code');
        
    }
}
