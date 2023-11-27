@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_ErrorResponse_TEST {

    final static String EXCEPTION_MESSAGE = 'The exception has been thrown with this message.';

    @isTest
    static void errorResponseTest(){
        QueryException responseException = new QueryException(EXCEPTION_MESSAGE);
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(responseException));
        }
        Test.stopTest();
        RI_ErrorResponse actualResponse = (RI_ErrorResponse)JSON.deserialize(RestContext.response.responseBody.toString(), RI_ErrorResponse.class);
        List<RI_ApiError> errors = actualResponse.getErrors();
        RI_ApiError error = errors[0];

        system.assertEquals(EXCEPTION_MESSAGE, error.getMessage(), 'The response message should be set for the error');
        system.assertEquals(responseException.getTypeName(), error.getType(), 'The exception type should be set.');
        system.assert(String.isNotBlank(error.getStacktrace()), 'The stacktrace should be populated.');
    }
    
    @isTest
    static void errorResponseTest1(){
        Account account = new Account();
        List<Database.SaveResult> results = Database.insert(new List<Account> { account }, false);
        
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(results[0].getErrors()));
        }
        Test.stopTest();
        RI_ErrorResponse actualResponse = (RI_ErrorResponse)JSON.deserialize(RestContext.response.responseBody.toString(), RI_ErrorResponse.class);
        List<RI_ApiError> errors = actualResponse.getErrors();
        RI_ApiError error = errors[0];
        
        System.assertNotEquals(null, error.getMessage(), 'The message should not be null');
    }
    
    @isTest
    static void errorResponseTest2(){
        Account account1 = new Account();
        Account account2 = new Account();
        List<Database.SaveResult> results = Database.insert(new List<Account> { account1, account2 }, false);
        
        Test.startTest();
        {
            RestContext.response = new RestResponse();
            RI_ApiResponseHelper.setResponse(new RI_ErrorResponse(results[0].getErrors(), true));
        }
        Test.stopTest();
        RI_ErrorResponse actualResponse = (RI_ErrorResponse)JSON.deserialize(RestContext.response.responseBody.toString(), RI_ErrorResponse.class);
        List<RI_ApiError> errors = actualResponse.getErrors();
        RI_ApiError error = errors[0];
        
        System.assertNotEquals(null, error.getMessage(), 'The message should not be null');
    }
}