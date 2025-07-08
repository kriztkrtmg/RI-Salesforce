public class RI_Lookup_Remote_Exception extends Exception {
    public Integer statusCode;
    public String responseBody;

    public RI_Lookup_Remote_Exception(String message, Integer statusCode, String responseBody) {
        this.setMessage(message);
        this.statusCode = statusCode;
        this.responseBody = responseBody;
    }
}
