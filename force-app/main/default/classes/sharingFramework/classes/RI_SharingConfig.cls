/**
 * @description Configuration class for sharing framework
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public class RI_SharingConfig {
    /**
     * @description Access level constant for Edit access
     */
    public static final String ACCESS_LEVEL_EDIT = 'Edit';

    /**
     * @description Access level constant for Read access
     */
    public static final String ACCESS_LEVEL_READ = 'Read';

    /**
     * @description Row cause constant for Manual sharing
     */
    public static final String ROW_CAUSE_MANUAL = 'Manual';

    /**
     * @description Object type constant for Account
     */
    public static final String OBJECT_TYPE_ACCOUNT = 'Account';

    /**
     * @description Object type constant for Policy
     */
    public static final String OBJECT_TYPE_POLICY = 'VRNA__Policy__c';

    /**
     * @description Object type constant for Inbound Lead Form
     */
    public static final String OBJECT_TYPE_IBLF = 'Inbound_Lead_Form__c';

    /**
     * @description Object type constant for Partner
     */
    public static final String OBJECT_TYPE_PARTNER = 'Partner__c';

    /**
     * @description Branch field name constant for Account
     */
    public static final String BRANCH_FIELD_ACCOUNT = 'Branch__c';

    /**
     * @description Branch field name constant for Policy
     */
    public static final String BRANCH_FIELD_POLICY = 'VRNA__Branch__c';

    /**
     * @description Branch value constant for Platform branch
     */
    public static final String BRANCH_VALUE_PLATFORM = 'Platform';

    /**
     * @description Gets the branch field name for an object type
     * @param objectType The object type
     * @return String The branch field name
     */
    public static String getBranchFieldName(String objectType) {
        if (objectType == 'Account') {
            return BRANCH_FIELD_ACCOUNT;
        } else if (objectType == 'VRNA__Policy__c') {
            return BRANCH_FIELD_POLICY;
        } else {
            return null;
        }
    }
}
