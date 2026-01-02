/**
 * @description Share builder for Policy records
 * @author Sharing Framework
 * @group Sharing Framework
 */
public class RI_PolicyShareBuilder extends RI_AbstractShareBuilder {
    /**
     * @description Constructor
     */
    public RI_PolicyShareBuilder() {
        super();
    }

    /**
     * @description Builds the share record for the policy
     * @param recordId The ID of the policy to share
     * @param userOrGroupId The ID of the user or group to share with
     * @param accessLevel The access level
     * @return SObject The share record
     */
    public override SObject buildShare(Id recordId, Id userOrGroupId, String accessLevel) {
        return new VRNA__Policy__Share(
            ParentId = recordId,
            UserOrGroupId = userOrGroupId,
            AccessLevel = accessLevel,
            RowCause = this.rowCause
        );
    }
}
