/**
 * @description Handler class for Agency Member
 */
public with sharing class RI_Agency_Member {
    public static final String AGENCY_MEMBER_STATUS_ACTIVE = 'Active';

    public static final String AGENCY_MEMBER_TYPE_RETAIL = 'Retail';
    public static final String AGENCY_MEMBER_TYPE_PLATFORM = 'Platform';
    public static final String AGENCY_MEMBER_TYPE_FRANCHISE = 'Franchise';
    public static final String AGENCY_MEMBER_TYPE_HIVE = 'Hive';

    public static final String AGENCY_MEMBER_ROLE_SUB_PRODUCER = 'Subproducer';
    public static final String AGENCY_MEMBER_ROLE_PRODUCER = 'Producer';
    public static final String AGENCY_MEMBER_ROLE_HIVE_MANAGER = 'Hive Manager';
    public static final String AGENCY_MEMBER_ROLE_AGENCY_MANAGER = 'Agency Manager';
    public static final String AGENCY_MEMBER_ROLE_ACCOUNT_MANAGER = 'Account Manager';
    public static final String AGENCY_MEMBER_ROLE_CSR = 'CSR';

    /**
     * @description Set of manager roles
     */
    public static final Set<String> MANAGER_ROLES = new Set<String>{
        AGENCY_MEMBER_ROLE_HIVE_MANAGER,
        AGENCY_MEMBER_ROLE_AGENCY_MANAGER,
        AGENCY_MEMBER_ROLE_ACCOUNT_MANAGER,
        AGENCY_MEMBER_ROLE_CSR
    };
}
