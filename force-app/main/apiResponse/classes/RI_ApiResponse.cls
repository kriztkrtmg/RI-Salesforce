public abstract class RI_ApiResponse {
    
    private String message;
    private Integer statusCode;

    public RI_ApiResponse(RI_ResponseCode responseCode){
        this.message = responseCode.getType();
        this.statusCode = responseCode.getCode();
    }
    
    public Integer getCode(){
        return statusCode;
    }
    
    public RI_ApiResponse setMessage(String message){
        this.message = message;
        return this;
    }
}
