public class ErrorResponse extends ApiResponse{
    
    private final List<ApiError> errors = new List<ApiError>();

    public ErrorResponse(ResponseCode statusCode, List<ApiError> errors){
        super(statusCode);
        this.errors.addAll(errors);
    }

    public ErrorResponse(Exception e){
        this(ApiResponseHelper.getResponseCodeForException(e), new List<ApiError>{ new ApiError(e) });
    }

    public ErrorResponse(Database.Error[] errors) {
        super(ApiResponseHelper.getResponseCodeForDatabaseError(errors)); 
        for(Database.Error error: errors) {
            this.errors.add(new APIError(error)); 
        }
    }

    public ErrorResponse(Database.Error[] errors, Boolean allFailed) {
        super(ApiResponseHelper.getResponseCodeForDatabaseError(errors, allFailed)); 
        for(Database.Error error: errors) {
            this.errors.add(new APIError(error)); 
        }
    }

    public List<ApiError> getErrors(){
        return errors;
    }
}
