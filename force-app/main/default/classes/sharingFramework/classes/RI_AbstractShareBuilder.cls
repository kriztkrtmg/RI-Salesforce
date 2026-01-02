/**
 * @description Abstract base class for share builders
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public abstract class RI_AbstractShareBuilder implements RI_IShareBuilder {
    /**
     * @description The access level
     */
    protected String accessLevel;

    /**
     * @description The row cause
     */
    protected String rowCause;

    /**
     * @description Constructor
     */
    public RI_AbstractShareBuilder() {
        this.accessLevel = RI_SharingConfig.ACCESS_LEVEL_EDIT;
        this.rowCause = RI_SharingConfig.ROW_CAUSE_MANUAL;
    }

    /**
     * @description Builds a share record
     * @param recordId The ID of the record to share
     * @param userOrGroupId The user or group ID to share with
     * @param accessLevel The access level
     * @return SObject The share record
     */
    public abstract SObject buildShare(Id recordId, Id userOrGroupId, String accessLevel);
}
