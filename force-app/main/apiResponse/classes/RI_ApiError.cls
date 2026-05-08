public class RI_ApiError {
    private final String stacktrace;
    private final String type;
    private final String message;
    // Submission API structured error code (e.g. MISSING_REQUIRED_FIELD). See ADR-007.
    private final String code;

    //SaveResult Error options
    private final List<String> fields;
    private final String statusCode;

    public RI_ApiError(Exception e) {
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

    /**
     * @description Structured-error constructor for the Submission API validator.
     *              Carries a stable error code, a human message, and a list of
     *              JSON-pointer-ish field paths into the request body.
     */
    public RI_ApiError(String code, String message, List<String> fields) {
        this.code = code;
        this.message = message;
        this.fields = fields == null ? new List<String>() : fields;
    }

    public String getCode() {
        return code;
    }

    public String getMessage() {
        return message;
    }

    public String getType() {
        return type;
    }

    public String getStacktrace() {
        return stacktrace;
    }

    public List<String> getFields() {
        return fields;
    }

    public String getStatusCode() {
        return statusCode;
    }
}
