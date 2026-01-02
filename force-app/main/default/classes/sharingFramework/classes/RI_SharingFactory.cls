/**
 * @description Factory class for creating share builders and strategies
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public class RI_SharingFactory {
    private static Map<String, Type> shareBuilderMap = new Map<String, Type>{
        RI_SharingConfig.OBJECT_TYPE_ACCOUNT => RI_AccountShareBuilder.class,
        RI_SharingConfig.OBJECT_TYPE_POLICY => RI_PolicyShareBuilder.class,
        RI_SharingConfig.OBJECT_TYPE_IBLF => RI_IBLFShareBuilder.class,
        RI_SharingConfig.OBJECT_TYPE_PARTNER => RI_PartnerShareBuilder.class
    };

    /**
     * @description Creates a share builder for the given object type
     * @param objectType The object type
     * @return RI_IShareBuilder The share builder instance
     */
    public static RI_IShareBuilder createShareBuilder(String objectType) {
        if (!shareBuilderMap.containsKey(objectType)) {
            throw new RI_SharingFrameworkException('Unsupported object type: ' + objectType);
        }
        return (RI_IShareBuilder) shareBuilderMap.get(objectType).newInstance();
    }

    /**
     * @description Creates a sharing strategy based on agency type
     * @param agencyType The agency type
     * @param agencyName The agency name (for retail strategy)
     * @param branchValue The branch value (for retail strategy)
     * @return RI_ISharingStrategy The sharing strategy instance
     */
    public static RI_ISharingStrategy createSharingStrategy(String agencyType, String agencyName, String branchValue) {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            return new RI_RetailOrFranchiseSharingStrategy(agencyName, branchValue);
        } else if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE
        ) {
            return new RI_PlatformOrHiveSharingStrategy();
        } else {
            throw new RI_SharingFrameworkException('Unsupported agency type: ' + agencyType);
        }
    }

    /**
     * @description Gets the object type from an SObject
     * @param record The SObject record
     * @return String The object type
     */
    public static String getObjectType(SObject record) {
        return String.valueOf(record.getSObjectType());
    }
}
