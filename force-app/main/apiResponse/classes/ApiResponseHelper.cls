public class ApiResponseHelper {

    public static final String SUCCESS_MESSAGE = 'Success'; 
    public static final String PARTIAL_SUCCESS_MESSAGE = 'Partial Success'; 
    public static final String ERROR_MESSAGE = 'Error'; 
    
    public static void setResponse(ApiResponse responseToSet){
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(responseToSet, false));
        RestContext.response.statusCode = responseToSet.getCode();
    }

    public static ResponseCode getResponseCodeForException(Exception error){
        try{
            throw error;
        }catch (QueryException e){
            return ResponseCode.CONFLICT;
        }catch (MissingParamException e){
            return ResponseCode.BAD_REQUEST;
        }catch (ConflictException e){
            return ResponseCode.CONFLICT;
        }catch (Exception e){
            return ResponseCode.SERVER_ERROR;
        }
    }

    public static ResponseCode getResponseCodeForDatabaseError(Database.Error[] errors) {
        //TODO map DatabaseError codes to better ResponseCodes 
        return ResponseCode.PARTIAL_SUCCESS; 
    }

    public static ResponseCode getResponseCodeForDatabaseError(Database.Error[] errors, Boolean allFailed) {
        //TODO map DatabaseError codes to better ResponseCodes 
        return ResponseCode.SERVER_ERROR; 
    }
}
