public class SuccessResponse extends ApiResponse{
    private Object data;

    public SuccessResponse(ResponseCode statusCode){
        super(statusCode);
    }

    public SuccessResponse setData(Object data){
        this.data = data;
        return this;
    }
}