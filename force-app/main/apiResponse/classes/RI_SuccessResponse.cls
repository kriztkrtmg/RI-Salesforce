public class RI_SuccessResponse extends RI_ApiResponse{
    private Object data;

    public RI_SuccessResponse(RI_ResponseCode statusCode){
        super(statusCode);
    }

    public RI_SuccessResponse setData(Object data){
        this.data = data;
        return this;
    }
}