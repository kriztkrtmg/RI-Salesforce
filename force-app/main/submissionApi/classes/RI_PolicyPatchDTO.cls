/**
 * @description Partial Policy update payload for PATCH /api/v2/policies/{policyId}.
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
    public RI_CapPolicyDTO.Carrier carrier;
    public RI_CapPolicyDTO.Premium premium;
    public RI_CapPolicyDTO.Billing billing;
    public RI_CapPolicyDTO.Flags flags;

    public class CoverageCollection {
        public List<RI_CapPolicyDTO.Coverage> coverages;
    }

    public class DriverCollection {
        public List<RI_CapPolicyDTO.Driver> drivers;
    }

    public class VehicleCollection {
        public List<RI_CapPolicyDTO.Vehicle> vehicles;
    }
}
