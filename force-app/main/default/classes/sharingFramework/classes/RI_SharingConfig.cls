/**
 * @description Configuration class for sharing framework
 * @author Sharing Framework
 * @group Sharing Framework
 */
public class RI_SharingConfig {
    public static final String ACCESS_LEVEL_EDIT = 'Edit';
    public static final String ACCESS_LEVEL_READ = 'Read';
    public static final String ROW_CAUSE_MANUAL = 'Manual';

    // Object type constants
    public static final String OBJECT_TYPE_ACCOUNT = 'Account';
    public static final String OBJECT_TYPE_POLICY = 'VRNA__Policy__c';
    public static final String OBJECT_TYPE_IBLF = 'Inbound_Lead_Form__c';
    public static final String OBJECT_TYPE_PARTNER = 'Partner__c';

    // Branch field names
    public static final String BRANCH_FIELD_ACCOUNT = 'Branch__c';
    public static final String BRANCH_FIELD_POLICY = 'VRNA__Branch__c';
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
