public class RI_ApiResponseHelper {

    public static final String SUCCESS_MESSAGE = 'Success'; 
    public static final String PARTIAL_SUCCESS_MESSAGE = 'Partial Success'; 
    public static final String ERROR_MESSAGE = 'Error'; 
    
    public static void setResponse(RI_ApiResponse responseToSet){
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(responseToSet, false));
        RestContext.response.statusCode = responseToSet.getCode();
    }

    public static void setResponse(String response){
        RestContext.response.responseBody = Blob.valueOf(response);
        RestContext.response.statusCode = 200;
    }

    public static RI_ResponseCode getResponseCodeForException(Exception error){
        try{
            throw error;
        }catch (QueryException e){
            return RI_ResponseCode.CONFLICT;
        }catch (RI_MissingParamException e){
            return RI_ResponseCode.BAD_REQUEST;
        }catch (RI_ConflictException e){
            return RI_ResponseCode.CONFLICT;
        }catch (Exception e){
            return RI_ResponseCode.SERVER_ERROR;
        }
    }

    public static RI_ResponseCode getResponseCodeForDatabaseError(Database.Error[] errors) {
        //TODO map DatabaseError codes to better ResponseCodes 
        return RI_ResponseCode.PARTIAL_SUCCESS; 
    }

    public static RI_ResponseCode getResponseCodeForDatabaseError(Database.Error[] errors, Boolean allFailed) {
        //TODO map DatabaseError codes to better ResponseCodes 
        return RI_ResponseCode.SERVER_ERROR; 
    }
}
