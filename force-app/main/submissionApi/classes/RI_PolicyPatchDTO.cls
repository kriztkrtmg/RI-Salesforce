/**
 * @description Partial Policy update payload for PATCH /api/v2/policies/{legacyPolicyId}.
 *              Also holds the collection wrappers for the child-collection PATCH routes.
 */
@SuppressWarnings('PMD.TooManyFields, PMD.FieldNamingConventions')
public class RI_PolicyPatchDTO {
    public String policyNumber;
    public String status;
    public String effectiveDate;
    public String expirationDate;
    public String boundDate;
    public String remarks;
    public RI_SubmissionPolicyDTO.Carrier carrier;
    public RI_SubmissionPolicyDTO.Premium premium;
    public RI_SubmissionPolicyDTO.Billing billing;
    public RI_SubmissionPolicyDTO.Flags flags;

    public class CoverageCollection {
        public List<RI_SubmissionPolicyDTO.Coverage> coverages;
    }

    public class DriverCollection {
        public List<RI_SubmissionPolicyDTO.Driver> drivers;
    }

    public class VehicleCollection {
        public List<RI_SubmissionPolicyDTO.Vehicle> vehicles;
    }
}
