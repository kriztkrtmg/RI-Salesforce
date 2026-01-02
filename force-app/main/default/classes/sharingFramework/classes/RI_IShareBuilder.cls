/**
 * @description Interface for building share records
 * @author Sharing Framework
 * @group Sharing Framework
 */
public interface RI_IShareBuilder {
    /**
     * @description Builds a share record for the given record and user
     * @param recordId The ID of the record to share
     * @param userOrGroupId The user or group ID to share with
     * @param accessLevel The access level (e.g., 'Edit', 'Read')
     * @return SObject The share record
     */
    SObject buildShare(Id recordId, Id userOrGroupId, String accessLevel);
}
