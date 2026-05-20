/**
 * @description Outbound projection of a User's effective roles/permissions.
 *              Salesforce Ids (Profile, Role, PermissionSet, User) are not
 *              exposed — only DeveloperNames/Names. SObject API names ARE
 *              returned (consumers need them to make decisions).
 *
 *              Apex reserved words (`create`, `delete`) are renamed to
 *              `create_x`/`delete_x`. The REST handler swaps them back to
 *              JSON-friendly keys before sending the response.
 */
@SuppressWarnings('PMD.FieldNamingConventions, PMD.TooManyFields, PMD.ExcessivePublicCount')
public class RI_UserPermissionsDTO {
    public String username;
    public String fullName;
    public String email;
    public Boolean isActive;
    public ProfileBlock profile;
    public RoleBlock role;
    public BusinessFlags businessFlags;
    public List<String> permissionSets;
    public List<String> customPermissions;
    public Map<String, ObjectPerm> objectPermissions;
    public Map<String, Map<String, FieldPerm>> fieldPermissions;
    public List<AgencyMembership> agencyMemberships;

    public class ProfileBlock {
        public String name;
        public String userType;
    }

    public class RoleBlock {
        public String name;
        public String developerName;
    }

    public class BusinessFlags {
        public Boolean isProducer;
        public Boolean isCsr;
        public Boolean isTestUser;
    }

    public class ObjectPerm {
        public Boolean read = false;
        public Boolean create_x = false;
        public Boolean edit = false;
        public Boolean delete_x = false;
        public Boolean viewAll = false;
        public Boolean modifyAll = false;
    }

    public class FieldPerm {
        public Boolean read = false;
        public Boolean edit = false;
    }

    public class AgencyMembership {
        public String externalAgencyId;
        public String agencyName;
        public String agencyStatus;
        public String role;
        public String primaryProducerUsername;
        public String activeStatus;
        public String vendorType;
    }
}
