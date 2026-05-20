/**
 * @description CRUD service for the Agency REST mirror.
 *              External callers identify Agency rows by External_Agency_Id__c
 *              (Text, Unique, External Id). Salesforce Ids are not exposed.
 *              Soft-delete sets Agency_Status__c = 'Closed'.
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.CyclomaticComplexity')
public without sharing class RI_AgencyService {
    @TestVisible
    private static final Integer DEFAULT_LIMIT = 50;
    @TestVisible
    private static final Integer MAX_LIMIT = 200;
    private static final String SOFT_DELETE_STATUS = 'Closed';

    public static Agency__c create(RI_AgencyDTO dto) {
        if (dto == null) {
            throw new RI_MissingParamException('Request body is required');
        }
        List<String> missing = new List<String>();
        if (String.isBlank(dto.externalAgencyId)) {
            missing.add('externalAgencyId');
        }
        if (String.isBlank(dto.name)) {
            missing.add('name');
        }
        if (String.isBlank(dto.agencyStatus)) {
            missing.add('agencyStatus');
        }
        if (String.isBlank(dto.agencyType)) {
            missing.add('agencyType');
        }
        if (!missing.isEmpty()) {
            throw new RI_MissingParamException('Required: ' + String.join(missing, ', '));
        }
        if (existsByExternalId(dto.externalAgencyId)) {
            throw new RI_ConflictException('Agency already exists with externalAgencyId=' + dto.externalAgencyId);
        }
        Agency__c a = new Agency__c(External_Agency_Id__c = dto.externalAgencyId);
        applyFields(a, dto);
        Database.insert(a, true);
        return a;
    }

    public static Agency__c read(String externalAgencyId) {
        if (String.isBlank(externalAgencyId)) {
            throw new RI_MissingParamException('externalAgencyId is required');
        }
        String trimmed = externalAgencyId.trim();
        String whereClause = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? 'WHERE (Id = :externalAgencyId OR External_Agency_Id__c = :externalAgencyId) LIMIT 1'
            : 'WHERE External_Agency_Id__c = :externalAgencyId LIMIT 1';
        List<Agency__c> found = querySelect(whereClause, new Map<String, Object>{ 'externalAgencyId' => trimmed });
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Agency matches externalAgencyId=' + externalAgencyId);
        }
        return found[0];
    }

    public static Map<String, Object> findAll(
        Integer queryLimit,
        Integer queryOffset,
        String agencyStatus,
        String agencyType
    ) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>{ 'External_Agency_Id__c != NULL' };
        Map<String, Object> binds = new Map<String, Object>();
        if (String.isNotBlank(agencyStatus)) {
            wheres.add('Agency_Status__c = :agencyStatus');
            binds.put('agencyStatus', agencyStatus);
        }
        if (String.isNotBlank(agencyType)) {
            wheres.add('Agency_Type__c = :agencyType');
            binds.put('agencyType', agencyType);
        }
        String whereClause = 'WHERE ' + String.join(wheres, ' AND ');

        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);
        List<Agency__c> items = querySelect(
            whereClause + ' ORDER BY LastModifiedDate DESC LIMIT :queryLimit OFFSET :queryOffset',
            binds
        );
        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM Agency__c ' + whereClause,
            binds,
            AccessLevel.SYSTEM_MODE
        );

        Map<String, Object> result = new Map<String, Object>();
        result.put('items', items);
        result.put('totalCount', total);
        result.put('queryLimit', effectiveLimit);
        result.put('queryOffset', effectiveOffset);
        return result;
    }

    public static Agency__c patch(String externalAgencyId, RI_AgencyDTO dto) {
        if (dto == null) {
            throw new RI_MissingParamException('PATCH body is required');
        }
        Agency__c a = read(externalAgencyId);
        applyFieldsForPatch(a, dto);
        Database.update(a, true);
        return a;
    }

    public static Agency__c softDelete(String externalAgencyId) {
        Agency__c a = read(externalAgencyId);
        a.Agency_Status__c = SOFT_DELETE_STATUS;
        Database.update(a, true);
        return a;
    }

    @TestVisible
    private static Integer clampLimit(Integer requested) {
        if (requested == null || requested <= 0) {
            return DEFAULT_LIMIT;
        }
        return requested > MAX_LIMIT ? MAX_LIMIT : requested;
    }

    private static Boolean existsByExternalId(String externalAgencyId) {
        return ![SELECT Id FROM Agency__c WHERE External_Agency_Id__c = :externalAgencyId LIMIT 1].isEmpty();
    }

    private static void applyFields(Agency__c a, RI_AgencyDTO dto) {
        a.Name = dto.name;
        a.Agency_Status__c = dto.agencyStatus;
        a.Agency_Type__c = dto.agencyType;
        a.DBA_Name__c = dto.dbaName;
        a.Tier__c = dto.tier;
        a.Type_Of_Office__c = dto.typeOfOffice;
        a.Franchise_Plan__c = dto.franchisePlan;
        if (dto.financed != null) {
            a.Financed__c = dto.financed;
        }
        if (dto.pendingPayment != null) {
            a.Pending_Payment__c = dto.pendingPayment;
        }
        a.Onboarding_Date__c = parseDate(dto.onboardingDate);
        a.Contract_Signing_Date__c = parseDate(dto.contractSigningDate);
        a.Agency_Landing_Page__c = dto.agencyLandingPage;
        a.Facebook_Page__c = dto.facebookPage;
        a.Other_External_Page__c = dto.otherExternalPage;
        a.GMB_Profile__c = dto.gmbProfile;
        if (String.isNotBlank(dto.gmbRating)) {
            a.GMB_Rating__c = dto.gmbRating;
        }
        a.Team_Photo__c = dto.teamPhoto;
        a.Biz_Dev_Link__c = dto.bizDevLink;
    }

    private static void applyFieldsForPatch(Agency__c a, RI_AgencyDTO dto) {
        if (String.isNotBlank(dto.name)) {
            a.Name = dto.name;
        }
        if (String.isNotBlank(dto.agencyStatus)) {
            a.Agency_Status__c = dto.agencyStatus;
        }
        if (String.isNotBlank(dto.agencyType)) {
            a.Agency_Type__c = dto.agencyType;
        }
        if (String.isNotBlank(dto.dbaName)) {
            a.DBA_Name__c = dto.dbaName;
        }
        if (String.isNotBlank(dto.tier)) {
            a.Tier__c = dto.tier;
        }
        if (String.isNotBlank(dto.typeOfOffice)) {
            a.Type_Of_Office__c = dto.typeOfOffice;
        }
        if (String.isNotBlank(dto.franchisePlan)) {
            a.Franchise_Plan__c = dto.franchisePlan;
        }
        if (dto.financed != null) {
            a.Financed__c = dto.financed;
        }
        if (dto.pendingPayment != null) {
            a.Pending_Payment__c = dto.pendingPayment;
        }
        if (String.isNotBlank(dto.onboardingDate)) {
            a.Onboarding_Date__c = parseDate(dto.onboardingDate);
        }
        if (String.isNotBlank(dto.contractSigningDate)) {
            a.Contract_Signing_Date__c = parseDate(dto.contractSigningDate);
        }
        if (String.isNotBlank(dto.agencyLandingPage)) {
            a.Agency_Landing_Page__c = dto.agencyLandingPage;
        }
        if (String.isNotBlank(dto.facebookPage)) {
            a.Facebook_Page__c = dto.facebookPage;
        }
        if (String.isNotBlank(dto.otherExternalPage)) {
            a.Other_External_Page__c = dto.otherExternalPage;
        }
        if (String.isNotBlank(dto.gmbProfile)) {
            a.GMB_Profile__c = dto.gmbProfile;
        }
        if (String.isNotBlank(dto.gmbRating)) {
            a.GMB_Rating__c = dto.gmbRating;
        }
        if (String.isNotBlank(dto.teamPhoto)) {
            a.Team_Photo__c = dto.teamPhoto;
        }
        if (String.isNotBlank(dto.bizDevLink)) {
            a.Biz_Dev_Link__c = dto.bizDevLink;
        }
    }

    private static List<Agency__c> querySelect(String tail, Map<String, Object> binds) {
        String soql =
            'SELECT Id, External_Agency_Id__c, Unique_Agency_ID__c, Name, DBA_Name__c, ' +
            'Agency_Status__c, Agency_Type__c, Current_Status__c, ' +
            'Tier__c, Type_Of_Office__c, Franchise_Plan__c, Agency_Sequence__c, ' +
            'Financed__c, Pending_Payment__c, ' +
            'Onboarding_Date__c, Contract_Signing_Date__c, ' +
            'Agency_Landing_Page__c, Facebook_Page__c, Other_External_Page__c, ' +
            'GMB_Profile__c, GMB_Rating__c, Team_Photo__c, Biz_Dev_Link__c, ' +
            'CreatedDate, LastModifiedDate ' +
            'FROM Agency__c ' +
            tail;
        return Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
    }

    private static Date parseDate(String iso) {
        if (String.isBlank(iso)) {
            return null;
        }
        try {
            return Date.valueOf(iso);
        } catch (Exception e) {
            return null;
        }
    }
}
