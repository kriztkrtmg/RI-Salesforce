public class RI_ApiError {
    private final String stacktrace;
    private final String type;
    private final String message;

    //SaveResult Error options 
    private final List<String> fields; 
    private final String statusCode; 

    public RI_ApiError(Exception e){
        this.stacktrace = e.getStacktraceString();
        this.type = e.getTypeName();
        this.message = e.getMessage();
    }

    //Constructor for SaveResult Errors 
    public RI_ApiError(Database.Error error) {
        this.fields = error.getFields(); 
        this.message = error.getMessage(); 
        this.statusCode = error.getStatusCode().name(); 
    }

    public String getMessage(){
        return message;
    }

    public String getType(){
        return type;
    }

    public String getStacktrace(){
        return stacktrace;
    }

    public List<String> getFields(){
        return fields; 
    }

    public String getStatusCode(){
        return statusCode; 
    }
}
