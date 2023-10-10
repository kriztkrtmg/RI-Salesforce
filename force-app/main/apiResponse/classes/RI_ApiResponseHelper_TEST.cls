@isTest
public class RI_ApiResponseHelper_TEST {

    final static RI_ResponseCode EXPECTED_RESPONSE_CODE = RI_ResponseCode.OK;
    final static String STATUS_CODE_KEY = 'statusCode';
    
    @isTest
    static void exceptionsTest(){
        Test.startTest();
        {
            system.assertEquals(RI_ResponseCode.CONFLICT, RI_ApiResponseHelper.getResponseCodeForException(new QueryException()));
            system.assertEquals(RI_ResponseCode.BAD_REQUEST, RI_ApiResponseHelper.getResponseCodeForException(new RI_MissingParamException()));
            system.assertEquals(RI_ResponseCode.CONFLICT, RI_ApiResponseHelper.getResponseCodeForException(new RI_ConflictException()));
            system.assertEquals(RI_ResponseCode.SERVER_ERROR, RI_ApiResponseHelper.getResponseCodeForException(new DmlException()));
        }
        Test.stopTest();
    }

    @isTest
    static void setResponseTest(){
        
        RI_SuccessResponse responseToSet = new RI_SuccessResponse(EXPECTED_RESPONSE_CODE);
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            RI_ApiResponseHelper.setResponse(responseToSet);
        }
        Test.stopTest();
        system.assertEquals(EXPECTED_RESPONSE_CODE.getCode(), RestContext.response.statusCode, 'The restcontext should have the correct status code set.');
        Map<String, Object> responseBody = (Map<String, Object>)JSON.deserializeUntyped(RestContext.response.responseBody.toString());
        Integer responseBodyCode = (Integer)responseBody.get(STATUS_CODE_KEY);
        system.assertEquals(EXPECTED_RESPONSE_CODE.getCode(), responseBodyCode, 'The response body\'s code should match the restcontext code');
        
    }
}
