/**
 * @description Closed catalog of error codes emitted by the Submission API.
 *              Codes are stable contracts; messages are free to evolve.
 *              See ADR-007 for the catalog and HTTP-status mapping.
 */
public class RI_SubmissionErrorCode {
    public static final String MISSING_REQUIRED_FIELD = 'MISSING_REQUIRED_FIELD';
    public static final String MISSING_CONDITIONAL_FIELD = 'MISSING_CONDITIONAL_FIELD';
    public static final String MISSING_LOB_BLOCK = 'MISSING_LOB_BLOCK';
    public static final String INVALID_ENUM_VALUE = 'INVALID_ENUM_VALUE';
    public static final String INCONSISTENT_FIELDS = 'INCONSISTENT_FIELDS';
    public static final String DUPLICATE_IN_REQUEST = 'DUPLICATE_IN_REQUEST';
    public static final String DUPLICATE_EXTERNAL_ID = 'DUPLICATE_EXTERNAL_ID';
    public static final String EXTERNAL_ID_NATURAL_KEY_CONFLICT = 'EXTERNAL_ID_NATURAL_KEY_CONFLICT';
    public static final String SSN_NOT_ACCEPTED = 'SSN_NOT_ACCEPTED';
    public static final String INVALID_FORMAT = 'INVALID_FORMAT';
    public static final String UNKNOWN_FIELD = 'UNKNOWN_FIELD';
    public static final String NOT_FOUND = 'NOT_FOUND';
    public static final String INTERNAL_ERROR = 'INTERNAL_ERROR';
}
