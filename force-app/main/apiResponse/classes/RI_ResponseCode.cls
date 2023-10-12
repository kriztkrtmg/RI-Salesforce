public class RI_ResponseCode {
    public static final RI_ResponseCode OK = new RI_ResponseCode(200, 'OK');
    public static final RI_ResponseCode CREATED = new RI_ResponseCode(201, 'CREATED');
    public static final RI_ResponseCode NO_CONTENT = new RI_ResponseCode(204, 'NO_CONTENT');
    public static final RI_ResponseCode NOT_MODIFIED = new RI_ResponseCode(304, 'NOT_MODIFIED');
    public static final RI_ResponseCode BAD_REQUEST = new RI_ResponseCode(400, 'BAD_REQUEST');
    public static final RI_ResponseCode UNAUTHORIZED = new RI_ResponseCode(401, 'UNAUTHORIZED');
    public static final RI_ResponseCode FORBIDDEN = new RI_ResponseCode(403, 'FORBIDDEN');
    public static final RI_ResponseCode NOT_FOUND = new RI_ResponseCode(404, 'NOT_FOUND');
    public static final RI_ResponseCode CONFLICT = new RI_ResponseCode(409, 'CONFLICT');
    public static final RI_ResponseCode SERVER_ERROR = new RI_ResponseCode(500, 'SERVER_ERROR');
    //Not sure if this is the right code to return here 
    public static final RI_ResponseCode PARTIAL_SUCCESS = new RI_ResponseCode(206, 'PARTIAL_CONTENT');

    private final Integer code;
    private final String type;

    private RI_ResponseCode(Integer code, String type){
        this.code = code;
        this.type = type;
    }

    public Integer getCode(){
        return code;
    }

    public String getType(){
        return type;
    }
}
