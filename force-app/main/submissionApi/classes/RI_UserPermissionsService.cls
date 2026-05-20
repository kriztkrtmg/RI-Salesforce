/**
 * @description Service that computes the effective roles/permissions snapshot
 *              for a User, used by downstream services to make authorization
 *              decisions without granting them broader Salesforce metadata access.
 *
 *              The caller (the running Apex user processing the REST request)
 *              must hold the RNG_Read_User_Permissions custom permission. The
 *              {username} path parameter is the SUBJECT of the query — the
 *              caller is authenticated separately by the REST framework.
 *
 *              Field-Level Security is omitted by default (large payload) and
 *              opt-in via the includeFls flag.
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.CyclomaticComplexity, PMD.CognitiveComplexity, PMD.ExcessivePublicCount')
public without sharing class RI_UserPermissionsService {
    @TestVisible
    private static final String READ_PERMS_CUSTOM_PERMISSION = 'RNG_Read_User_Permissions';

    /**
     * @description Curated default set of business objects whose permissions
     *              are surfaced when the caller doesn't pass ?objects=.
     *              Restricting to a known list keeps the payload bounded.
     */
    @TestVisible
    private static final Set<String> DEFAULT_OBJECT_FILTER = new Set<String>{
        'Account',
        'Contact',
        'VRNA__Policy__c',
        'Submission__c',
        'Quote_Request__c',
        'Agency__c',
        'Agency_Member__c'
    };

    @TestVisible
    private static Boolean callerCheckEnabled = true;

    /**
     * @description Returns the effective permissions snapshot for {username}.
     * @param username Username of the User being queried (subject)
     * @param objectFilter SObject API names to compute object permissions for; null/empty → default set
     * @param includeFls When true, includes field-level permissions per surfaced object
     * @throws RI_ForbiddenException when the caller lacks RNG_Read_User_Permissions
     * @throws RI_ConflictException when no User matches username (handler maps to 404)
     */
    public static RI_UserPermissionsDTO snapshot(String username, Set<String> objectFilter, Boolean includeFls) {
        requireCallerCanRead();
        if (String.isBlank(username)) {
            throw new RI_MissingParamException('username is required');
        }
        Set<String> objects = (objectFilter == null || objectFilter.isEmpty())
            ? new Set<String>(DEFAULT_OBJECT_FILTER)
            : objectFilter;

        User u = loadUser(username);
        Set<Id> permSetIds = collectPermissionSetIds(u);

        RI_UserPermissionsDTO dto = new RI_UserPermissionsDTO();
        dto.username = u.Username;
        dto.fullName = u.Name;
        dto.email = u.Email;
        dto.isActive = u.IsActive;
        dto.profile = buildProfileBlock(u);
        dto.role = buildRoleBlock(u);
        dto.businessFlags = buildBusinessFlags(u);
        dto.permissionSets = listAssignedPermissionSetNames(u.Id);
        dto.customPermissions = resolveCustomPermissions(permSetIds);
        dto.objectPermissions = resolveObjectPermissions(permSetIds, objects);
        if (includeFls == true) {
            dto.fieldPermissions = resolveFieldPermissions(permSetIds, objects);
        }
        dto.agencyMemberships = resolveAgencyMemberships(u.Id);
        return dto;
    }

    /**
     * @description Boolean check helper for hot paths. action ∈ {read, create, edit, delete, viewAll, modifyAll}.
     * @return true when the user has the requested action on the SObject through any assigned permission set.
     */
    public static Boolean check(String username, String objectName, String action) {
        requireCallerCanRead();
        if (String.isBlank(username)) {
            throw new RI_MissingParamException('username is required');
        }
        if (String.isBlank(objectName)) {
            throw new RI_MissingParamException('object is required');
        }
        if (String.isBlank(action)) {
            throw new RI_MissingParamException('action is required');
        }
        String normalizedAction = action.toLowerCase();
        if (!ACTION_FIELD_MAP.containsKey(normalizedAction)) {
            throw new RI_MissingParamException(
                'action must be one of: ' + String.join(new List<String>(ACTION_FIELD_MAP.keySet()), ', ')
            );
        }
        User u = loadUser(username);
        Set<Id> permSetIds = collectPermissionSetIds(u);
        Map<String, RI_UserPermissionsDTO.ObjectPerm> perms = resolveObjectPermissions(
            permSetIds,
            new Set<String>{ objectName }
        );
        RI_UserPermissionsDTO.ObjectPerm op = perms.get(objectName);
        if (op == null) {
            return false;
        }
        switch on normalizedAction {
            when 'read' {
                return op.read == true;
            }
            when 'create' {
                return op.create_x == true;
            }
            when 'edit' {
                return op.edit == true;
            }
            when 'delete' {
                return op.delete_x == true;
            }
            when 'viewall' {
                return op.viewAll == true;
            }
            when 'modifyall' {
                return op.modifyAll == true;
            }
        }
        return false;
    }

    private static final Map<String, String> ACTION_FIELD_MAP = new Map<String, String>{
        'read' => 'PermissionsRead',
        'create' => 'PermissionsCreate',
        'edit' => 'PermissionsEdit',
        'delete' => 'PermissionsDelete',
        'viewall' => 'PermissionsViewAllRecords',
        'modifyall' => 'PermissionsModifyAllRecords'
    };

    @TestVisible
    private static void requireCallerCanRead() {
        if (!callerCheckEnabled) {
            return;
        }
        if (!FeatureManagement.checkPermission(READ_PERMS_CUSTOM_PERMISSION)) {
            throw new RI_ForbiddenException(
                'Caller lacks the ' +
                    READ_PERMS_CUSTOM_PERMISSION +
                    ' custom permission required to read user permissions.'
            );
        }
    }

    private static User loadUser(String username) {
        String trimmed = username == null ? null : username.trim();
        Boolean internalForm = RI_RestPathUtil.looksLikeInternalId(trimmed);
        String soql =
            'SELECT Id, Username, Name, FirstName, LastName, Email, IsActive, ' +
            'ProfileId, Profile.Name, Profile.UserType, UserRoleId, UserRole.Name, ' +
            'UserRole.DeveloperName, VRNA__Producer__c, CSR__c, Is_Test_User__c ' +
            'FROM User ' +
            (internalForm ? 'WHERE (Id = :trimmed OR Username = :trimmed) ' : 'WHERE Username = :trimmed ') +
            'LIMIT 1';
        List<User> found = Database.queryWithBinds(
            soql,
            new Map<String, Object>{ 'trimmed' => trimmed },
            AccessLevel.SYSTEM_MODE
        );
        if (found.isEmpty()) {
            throw new RI_ConflictException('No User matches username=' + username);
        }
        return found[0];
    }

    private static Set<Id> collectPermissionSetIds(User u) {
        Set<Id> ids = new Set<Id>();
        for (PermissionSet ps : [SELECT Id FROM PermissionSet WHERE ProfileId = :u.ProfileId]) {
            ids.add(ps.Id);
        }
        for (PermissionSetAssignment psa : [
            SELECT PermissionSetId
            FROM PermissionSetAssignment
            WHERE AssigneeId = :u.Id
        ]) {
            if (psa.PermissionSetId != null) {
                ids.add(psa.PermissionSetId);
            }
        }
        return ids;
    }

    private static RI_UserPermissionsDTO.ProfileBlock buildProfileBlock(User u) {
        if (u.ProfileId == null) {
            return null;
        }
        RI_UserPermissionsDTO.ProfileBlock p = new RI_UserPermissionsDTO.ProfileBlock();
        p.name = u.Profile == null ? null : u.Profile.Name;
        p.userType = u.Profile == null ? null : u.Profile.UserType;
        return p;
    }

    private static RI_UserPermissionsDTO.RoleBlock buildRoleBlock(User u) {
        if (u.UserRoleId == null || u.UserRole == null) {
            return null;
        }
        RI_UserPermissionsDTO.RoleBlock r = new RI_UserPermissionsDTO.RoleBlock();
        r.name = u.UserRole.Name;
        r.developerName = u.UserRole.DeveloperName;
        return r;
    }

    private static RI_UserPermissionsDTO.BusinessFlags buildBusinessFlags(User u) {
        RI_UserPermissionsDTO.BusinessFlags f = new RI_UserPermissionsDTO.BusinessFlags();
        f.isProducer = u.VRNA__Producer__c == true;
        f.isCsr = u.CSR__c == true;
        f.isTestUser = u.Is_Test_User__c == true;
        return f;
    }

    private static List<String> listAssignedPermissionSetNames(Id userId) {
        List<String> names = new List<String>();
        for (PermissionSetAssignment psa : [
            SELECT PermissionSet.Name, PermissionSet.IsOwnedByProfile
            FROM PermissionSetAssignment
            WHERE AssigneeId = :userId
            ORDER BY PermissionSet.Name
        ]) {
            // Skip the synthetic profile-backing permission set; that's surfaced via dto.profile.
            if (psa.PermissionSet != null && psa.PermissionSet.IsOwnedByProfile != true) {
                names.add(psa.PermissionSet.Name);
            }
        }
        return names;
    }

    private static List<String> resolveCustomPermissions(Set<Id> permSetIds) {
        if (permSetIds.isEmpty()) {
            return new List<String>();
        }
        Set<Id> customPermIds = new Set<Id>();
        for (SetupEntityAccess sea : [
            SELECT SetupEntityId
            FROM SetupEntityAccess
            WHERE ParentId IN :permSetIds AND SetupEntityType = 'CustomPermission'
        ]) {
            customPermIds.add(sea.SetupEntityId);
        }
        if (customPermIds.isEmpty()) {
            return new List<String>();
        }
        List<String> names = new List<String>();
        for (CustomPermission cp : [
            SELECT DeveloperName, NamespacePrefix
            FROM CustomPermission
            WHERE Id IN :customPermIds
            ORDER BY DeveloperName
        ]) {
            names.add(
                String.isBlank(cp.NamespacePrefix) ? cp.DeveloperName : cp.NamespacePrefix + '__' + cp.DeveloperName
            );
        }
        return names;
    }

    private static Map<String, RI_UserPermissionsDTO.ObjectPerm> resolveObjectPermissions(
        Set<Id> permSetIds,
        Set<String> objectFilter
    ) {
        Map<String, RI_UserPermissionsDTO.ObjectPerm> out = new Map<String, RI_UserPermissionsDTO.ObjectPerm>();
        if (permSetIds.isEmpty() || objectFilter == null || objectFilter.isEmpty()) {
            return out;
        }
        for (ObjectPermissions op : [
            SELECT
                SObjectType,
                PermissionsRead,
                PermissionsCreate,
                PermissionsEdit,
                PermissionsDelete,
                PermissionsViewAllRecords,
                PermissionsModifyAllRecords
            FROM ObjectPermissions
            WHERE ParentId IN :permSetIds AND SObjectType IN :objectFilter
        ]) {
            RI_UserPermissionsDTO.ObjectPerm bools = out.get(op.SObjectType);
            if (bools == null) {
                bools = new RI_UserPermissionsDTO.ObjectPerm();
                out.put(op.SObjectType, bools);
            }
            bools.read = bools.read || op.PermissionsRead;
            bools.create_x = bools.create_x || op.PermissionsCreate;
            bools.edit = bools.edit || op.PermissionsEdit;
            bools.delete_x = bools.delete_x || op.PermissionsDelete;
            bools.viewAll = bools.viewAll || op.PermissionsViewAllRecords;
            bools.modifyAll = bools.modifyAll || op.PermissionsModifyAllRecords;
        }
        // Surface the requested objects even if no entry exists (effective = no access).
        for (String name : objectFilter) {
            if (!out.containsKey(name)) {
                out.put(name, new RI_UserPermissionsDTO.ObjectPerm());
            }
        }
        return out;
    }

    private static Map<String, Map<String, RI_UserPermissionsDTO.FieldPerm>> resolveFieldPermissions(
        Set<Id> permSetIds,
        Set<String> objectFilter
    ) {
        Map<String, Map<String, RI_UserPermissionsDTO.FieldPerm>> out = new Map<String, Map<String, RI_UserPermissionsDTO.FieldPerm>>();
        if (permSetIds.isEmpty() || objectFilter == null || objectFilter.isEmpty()) {
            return out;
        }
        for (FieldPermissions fp : [
            SELECT SobjectType, Field, PermissionsRead, PermissionsEdit
            FROM FieldPermissions
            WHERE ParentId IN :permSetIds AND SobjectType IN :objectFilter
        ]) {
            // FieldPermissions.Field is "SObject.FieldName" — strip the prefix.
            String fieldName = fp.Field;
            Integer dotIdx = fieldName.indexOf('.');
            if (dotIdx > 0) {
                fieldName = fieldName.substring(dotIdx + 1);
            }
            Map<String, RI_UserPermissionsDTO.FieldPerm> byField = out.get(fp.SobjectType);
            if (byField == null) {
                byField = new Map<String, RI_UserPermissionsDTO.FieldPerm>();
                out.put(fp.SobjectType, byField);
            }
            RI_UserPermissionsDTO.FieldPerm fperm = byField.get(fieldName);
            if (fperm == null) {
                fperm = new RI_UserPermissionsDTO.FieldPerm();
                byField.put(fieldName, fperm);
            }
            fperm.read = fperm.read || fp.PermissionsRead;
            fperm.edit = fperm.edit || fp.PermissionsEdit;
        }
        return out;
    }

    private static List<RI_UserPermissionsDTO.AgencyMembership> resolveAgencyMemberships(Id userId) {
        List<RI_UserPermissionsDTO.AgencyMembership> out = new List<RI_UserPermissionsDTO.AgencyMembership>();
        for (Agency_Member__c m : [
            SELECT
                Id,
                Active_Status__c,
                Agency_Member_Role__c,
                Primary_Producer__c,
                Primary_Producer__r.Username,
                Agency__r.Name,
                Agency__r.External_Agency_Id__c,
                Agency__r.Agency_Status__c,
                Employee_Record_Account__r.VRNA__Vendor_Type__c
            FROM Agency_Member__c
            WHERE User__c = :userId
        ]) {
            RI_UserPermissionsDTO.AgencyMembership am = new RI_UserPermissionsDTO.AgencyMembership();
            if (m.Agency__r != null) {
                am.externalAgencyId = m.Agency__r.External_Agency_Id__c;
                am.agencyName = m.Agency__r.Name;
                am.agencyStatus = m.Agency__r.Agency_Status__c;
            }
            am.role = m.Agency_Member_Role__c;
            am.primaryProducerUsername = m.Primary_Producer__r == null ? null : m.Primary_Producer__r.Username;
            am.activeStatus = m.Active_Status__c;
            am.vendorType = m.Employee_Record_Account__r == null
                ? null
                : m.Employee_Record_Account__r.VRNA__Vendor_Type__c;
            out.add(am);
        }
        return out;
    }
}
