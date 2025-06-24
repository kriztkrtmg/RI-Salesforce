/**
 * Response wrapper for Kaleidoscope policy summary.
 */
@SuppressWarnings('PMD.FieldNamingConventions,  PMD.VariableNamingConventions')
public class RI_KaleidoscopeSummaryResponse {
    public Integer status;
    public String message;
    public String timestamp;
    public Data data;

    public class Data {
        public String doc_id;
        public String policy_id;
        public String summary_id;
        public String human_summary;
        public String comparison_id;
        public String comparison_result;
    }
}
