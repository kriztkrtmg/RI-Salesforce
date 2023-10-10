public abstract class ApiResponse {
    
    private String message;
    private Integer statusCode;

    public ApiResponse(ResponseCode responseCode){
        this.message = responseCode.getType();
        this.statusCode = responseCode.getCode();
    }
    
    public Integer getCode(){
        return statusCode;
    }
    
    public ApiResponse setMessage(String message){
        this.message = message;
        return this;
    }
}
