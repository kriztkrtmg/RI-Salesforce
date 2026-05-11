/**
 * @description DTOs for read-only Policy-related sub-resources surfaced via
 *              GET /api/v2/policies/{policyId}/{quotes|documents|changes}.
 *              No write paths are exposed — these mirror downstream artifacts
 *              that originate from MCP / internal workflows.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.ExcessivePublicCount')
public class RI_PolicyRelatedDTO {
    public class QuoteRef {
        public String name;
        public String code;
        public Decimal premium;
        public String status;
        public String term;
        public String comments;
        public String source;
        public Boolean competitive;
        public Datetime createdAt;
        public Datetime updatedAt;
    }

    public class DocumentRef {
        public String documentType;
        public String customerLabel;
        public String agentLabel;
        public String status;
        public Boolean isRequired;
        public Boolean isInternal;
        public Boolean needsESign;
        public String requestDate;
        public String uploadDate;
        public String completedDate;
        public String notes;
        public String source;
        public String parentObjectType;
        public Datetime createdAt;
        public Datetime updatedAt;
    }

    public class ChangeRef {
        public String name;
        public String type;
        public String cancellationMethod;
        public String cancellationReason;
        public String endorsementEffectiveDate;
        public Datetime createdAt;
        public Datetime updatedAt;
    }
}
