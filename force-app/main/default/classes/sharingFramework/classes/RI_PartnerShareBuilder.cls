/**
 * @description Share builder for Partner records
 * @author Sharing Framework
 * @group Sharing Framework
 */
public class RI_PartnerShareBuilder extends RI_AbstractShareBuilder {
    /**
     * @description Constructor
     */
    public RI_PartnerShareBuilder() {
        super();
    }

    /**
     * @description Builds the share record for the partner
     * @param recordId The ID of the partner to share
     * @param userOrGroupId The ID of the user or group to share with
     * @param accessLevel The access level
     * @return SObject The share record
     */
    public override SObject buildShare(Id recordId, Id userOrGroupId, String accessLevel) {
        return new Partner__Share(
            ParentId = recordId,
            UserOrGroupId = userOrGroupId,
            AccessLevel = accessLevel,
            RowCause = this.rowCause
        );
    }
}
