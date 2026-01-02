/**
 * @description Share builder for Inbound Lead Form records
 * @author Sharing Framework
 * @group Sharing Framework
 */
public class RI_IBLFShareBuilder extends RI_AbstractShareBuilder {
    /**
     * @description Constructor
     */
    public RI_IBLFShareBuilder() {
        super();
    }

    /**
     * @description Builds the share record for the inbound lead form
     * @param recordId The ID of the inbound lead form to share
     * @param userOrGroupId The ID of the user or group to share with
     * @param accessLevel The access level
     * @return SObject The share record
     */
    public override SObject buildShare(Id recordId, Id userOrGroupId, String accessLevel) {
        return new Inbound_Lead_Form__Share(
            ParentId = recordId,
            UserOrGroupId = userOrGroupId,
            AccessLevel = accessLevel,
            RowCause = this.rowCause
        );
    }
}
