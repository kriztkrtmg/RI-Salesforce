@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class ErrorResponse_TEST {

    final static String EXCEPTION_MESSAGE = 'The exception has been thrown with this message.';

    @isTest
    static void errorResponseTest(){
        QueryException responseException = new QueryException(EXCEPTION_MESSAGE);
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            ApiResponseHelper.setResponse(new ErrorResponse(responseException));
        }
        Test.stopTest();
        ErrorResponse actualResponse = (ErrorResponse)JSON.deserialize(RestContext.response.responseBody.toString(), ErrorResponse.class);
        List<ApiError> errors = actualResponse.getErrors();
        ApiError error = errors[0];

        system.assertEquals(EXCEPTION_MESSAGE, error.getMessage(), 'The response message should be set for the error');
        system.assertEquals(responseException.getTypeName(), error.getType(), 'The exception type should be set.');
        system.assert(String.isNotBlank(error.getStacktrace()), 'The stacktrace should be populated.');
    }
}