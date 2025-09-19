/**
 * @description Response wrapper for Coverage Gap Analysis API.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.VariableNamingConventions, PMD.ExcessivePublicCount')
public class RI_CoverageGapResponse {
    public Integer status;
    public String message;
    public String timestamp;
    public Data data;

    /**
     * @description Inner class to hold the 'data' object from Coverage Gap Analysis API response
     */
    public class Data {
        public String policy_id;
        public String analysis_id;
        public String compliance_status;
        public List<Violation> violations;
        public List<NonViolation> non_violations;
        public List<CoverageFlag> coverage_flags;
        public String analysis_summary;
    }
    
    /**
     * @description Inner class to hold each violation object from Coverage Gap Analysis API response
     */
    public class Violation {
        public String rule_category;
        public String issue;
        public String recommendation;
        public String justification;
        public String source;
    }
    
    /**
     * @description Inner class to hold each non_violation object from Coverage Gap Analysis API response
     */
    public class NonViolation {
        public String rule_category;
        public String issue;
        public String recommendation;
        public String justification;
        public String source;
    }
    
    /**
     * @description Inner class to hold each coverage flag object from Coverage Gap Analysis API response
     */
    public class CoverageFlag {
        public String coverage_area;
        public String your_coverage;
        public String recommendation;
        public String justification;
    }
}

