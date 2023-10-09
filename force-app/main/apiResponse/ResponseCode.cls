public class ResponseCode {
    public static final ResponseCode OK = new ResponseCode(200, 'OK');
    public static final ResponseCode CREATED = new ResponseCode(201, 'CREATED');
    public static final ResponseCode NO_CONTENT = new ResponseCode(204, 'NO_CONTENT');
    public static final ResponseCode NOT_MODIFIED = new ResponseCode(304, 'NOT_MODIFIED');
    public static final ResponseCode BAD_REQUEST = new ResponseCode(400, 'BAD_REQUEST');
    public static final ResponseCode UNAUTHORIZED = new ResponseCode(401, 'UNAUTHORIZED');
    public static final ResponseCode FORBIDDEN = new ResponseCode(403, 'FORBIDDEN');
    public static final ResponseCode NOT_FOUND = new ResponseCode(404, 'NOT_FOUND');
    public static final ResponseCode CONFLICT = new ResponseCode(409, 'CONFLICT');
    public static final ResponseCode SERVER_ERROR = new ResponseCode(500, 'SERVER_ERROR');
    //Not sure if this is the right code to return here 
    public static final ResponseCode PARTIAL_SUCCESS = new ResponseCode(206, 'PARTIAL_CONTENT');

    private final Integer code;
    private final String type;

    private ResponseCode(Integer code, String type){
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
