/**
 * @description Share builder for Account records
 * @author Sharing Framework
 * @group Sharing Framework
 */
public class RI_AccountShareBuilder extends RI_AbstractShareBuilder {
    /**
     * @description Constructor
     */
    public RI_AccountShareBuilder() {
        super();
    }

    /**
     * @description Builds the share record for the account
     * @param recordId The ID of the account to share
     * @param userOrGroupId The ID of the user or group to share with
     * @param accessLevel The access level
     * @return SObject The share record
     */
    public override SObject buildShare(Id recordId, Id userOrGroupId, String accessLevel) {
        return new AccountShare(
            AccountId = recordId,
            UserOrGroupId = userOrGroupId,
            AccountAccessLevel = accessLevel,
            OpportunityAccessLevel = accessLevel,
            RowCause = this.rowCause
        );
    }
}
