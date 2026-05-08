/**
 * @description Thrown by RI_SubmissionApiValidator when validation fails.
 *              Carries one or more structured ValidationError entries with
 *              `code`, `message`, and `fields[]`. The REST endpoint translates
 *              these into the response envelope's `errors[]` array.
 *              See ADR-007.
 */
public virtual class RI_SubmissionValidationException extends Exception {
    private List<ValidationError> errors;

    public RI_SubmissionValidationException(List<ValidationError> errors) {
        this(buildSummaryMessage(errors));
        this.errors = errors;
    }

    public List<ValidationError> getValidationErrors() {
        return errors == null ? new List<ValidationError>() : errors;
    }

    private static String buildSummaryMessage(List<ValidationError> errors) {
        if (errors == null || errors.isEmpty()) {
            return 'Submission validation failed';
        }
        List<String> parts = new List<String>();
        for (ValidationError e : errors) {
            parts.add(e.message);
        }
        return 'Submission validation failed: ' + String.join(parts, '; ');
    }

    public class ValidationError {
        public String code;
        public String message;
        public List<String> fields;

        public ValidationError(String code, String message, List<String> fields) {
            this.code = code;
            this.message = message;
            this.fields = fields == null ? new List<String>() : fields;
        }

        public ValidationError(String code, String message, String fieldPath) {
            this(code, message, new List<String>{ fieldPath });
        }
    }
}
