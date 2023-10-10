public class RI_ErrorResponse extends RI_ApiResponse{
    
    private final List<RI_ApiError> errors = new List<RI_ApiError>();

    public RI_ErrorResponse(RI_ResponseCode statusCode, List<RI_ApiError> errors){
        super(statusCode);
        this.errors.addAll(errors);
    }

    public RI_ErrorResponse(Exception e){
        this(RI_ApiResponseHelper.getResponseCodeForException(e), new List<RI_ApiError>{ new RI_ApiError(e) });
    }

    public RI_ErrorResponse(Database.Error[] errors) {
        super(RI_ApiResponseHelper.getResponseCodeForDatabaseError(errors)); 
        for(Database.Error error: errors) {
            this.errors.add(new RI_ApiError(error)); 
        }
    }

    public RI_ErrorResponse(Database.Error[] errors, Boolean allFailed) {
        super(RI_ApiResponseHelper.getResponseCodeForDatabaseError(errors, allFailed)); 
        for(Database.Error error: errors) {
            this.errors.add(new RI_ApiError(error)); 
        }
    }

    public List<RI_ApiError> getErrors(){
        return errors;
    }
}
