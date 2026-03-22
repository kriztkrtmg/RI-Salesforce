/**
 * @description Controller for the Goal Setting feature. Provides @AuraEnabled methods consumed
 *              by the ri_GoalSetting LWC. Data structures and shared constants live in
 *              RI_GoalSettingDTO; this class contains only business logic and data access.
 *
 *              Public utility methods (resolveProducerMemberIds) are reused by
 *              RI_NbPremiumGoalService and RI_RenewalRateGoalService to handle both
 *              Agency Manager and Producer contexts without duplicating logic.
 *
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
public without sharing class RI_GoalSettingController {

    /**
     * @description Returns the Agency__c IDs for all agencies where the given user holds an active
     *              Agency Manager membership. Filters to memberships with a linked, active
     *              Employee_Record_Account__c to exclude ghost/inactive manager records.
     * @param       userId  The Salesforce User Id to look up.
     * @return      List<Id> — Agency__c record IDs managed by the user (empty if not a manager).
     */
    private static List<Id> getManagerAgencyIds(Id userId) {
        List<Id> agencyIds = new List<Id>();
        for (Agency_Member__c am : [
            SELECT Agency__c
            FROM Agency_Member__c
            WHERE User__c = :userId
                AND Agency_Member_Role__c = :RI_GoalSettingDTO.AGENCY_MANAGER
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = true
        ]) {
            agencyIds.add(am.Agency__c);
        }
        // Fallback: recognize manager by role alone if employee record is missing/inactive
        if (agencyIds.isEmpty()) {
            for (Agency_Member__c am : [
                SELECT Agency__c
                FROM Agency_Member__c
                WHERE User__c = :userId
                    AND Agency_Member_Role__c = :RI_GoalSettingDTO.AGENCY_MANAGER
            ]) {
                agencyIds.add(am.Agency__c);
            }
        }
        return agencyIds;
    }

    private static Boolean isSystemAdmin(Id userId) {
        return [SELECT Profile.PermissionsModifyAllData
                FROM User WHERE Id = :userId LIMIT 1].Profile.PermissionsModifyAllData;
    }

    private static List<Id> getAllAgencyIds() {
        Set<Id> ids = new Set<Id>();
        for (Agency_Member__c am : [SELECT Agency__c FROM Agency_Member__c WHERE Agency__c != NULL]) {
            ids.add(am.Agency__c);
        }
        return new List<Id>(ids);
    }

    private static Set<Id> getSystemAdminUserIds(Set<Id> userIds) {
        Set<Id> adminIds = new Set<Id>();
        if (userIds == null || userIds.isEmpty()) {
            return adminIds;
        }
        for (User u : [SELECT Id FROM User WHERE Id IN :userIds AND Profile.PermissionsModifyAllData = true]) {
            adminIds.add(u.Id);
        }
        return adminIds;
    }

    private static Id getEmployeeAccountId(Id userId) {
        for (Agency_Member__c am : [
            SELECT Employee_Record_Account__c FROM Agency_Member__c
            WHERE User__c = :userId AND Employee_Record_Account__c != NULL
            LIMIT 1
        ]) {
            return am.Employee_Record_Account__c;
        }
        return null;
    }

    private static List<Id> getUserAgencyIds(Id userId) {
        Set<Id> ids = new Set<Id>();
        Id empAccountId = getEmployeeAccountId(userId);
        for (Agency_Member__c am : [
            SELECT Agency__c FROM Agency_Member__c
            WHERE Agency__c != NULL
                AND (User__c = :userId
                     OR (Employee_Record_Account__c != NULL AND Employee_Record_Account__c = :empAccountId))
        ]) {
            ids.add(am.Agency__c);
        }
        return new List<Id>(ids);
    }

    /**
     * @description Resolves all Agency_Member__c IDs for the user's agencies using the same
     *              membership logic as getDashboardData: all non-sys-admin members, deduped by user.
     *              Used by RI_NbPremiumGoalService to ensure the pipeline indicator matches the
     *              Goal Settings dashboard totals exactly.
     * @param       userId  The Salesforce User Id to resolve members for.
     * @return      Set<Id> — Agency_Member__c record IDs; empty if no agencies found.
     */
    public static Set<Id> resolveAllMemberIds(Id userId) {
        List<Id> agencyIds;
        Boolean sysAdminMode = isSystemAdmin(userId);
        if (sysAdminMode) {
            agencyIds = getAllAgencyIds();
        } else {
            agencyIds = getManagerAgencyIds(userId);
            if (agencyIds.isEmpty()) {
                agencyIds = getUserAgencyIds(userId);
            }
        }
        if (agencyIds.isEmpty()) {
            return new Set<Id>();
        }
        List<Agency_Member__c> queryResults = [
            SELECT Id, User__c
            FROM Agency_Member__c
            WHERE Agency__c IN :agencyIds AND User__c != NULL
        ];
        Set<Id> excludeUserIds = new Set<Id>();
        if (sysAdminMode) {
            excludeUserIds.add(userId);
        } else {
            Set<Id> allUserIds = new Set<Id>();
            for (Agency_Member__c am : queryResults) {
                allUserIds.add(am.User__c);
            }
            excludeUserIds = getSystemAdminUserIds(allUserIds);
        }
        Set<Id> memberIds = new Set<Id>();
        Set<Id> seenUserIds = new Set<Id>();
        for (Agency_Member__c am : queryResults) {
            if (excludeUserIds.contains(am.User__c)) {
                continue;
            }
            if (!sysAdminMode && seenUserIds.contains(am.User__c)) {
                continue;
            }
            seenUserIds.add(am.User__c);
            memberIds.add(am.Id);
        }
        return memberIds;
    }

    /**
     * @description Resolves the set of producer Agency_Member__c IDs relevant to the given user:
     *              - Agency Manager → all active producer memberships across managed agencies.
     *              - Producer → the user's own Agency_Member__c IDs (any non-manager role).
     *              Called by RI_RenewalRateGoalService.
     * @param       userId  The Salesforce User Id to resolve members for.
     * @return      Set<Id> — Agency_Member__c record IDs; empty if no relevant members found.
     */
    public static Set<Id> resolveProducerMemberIds(Id userId) {
        List<Id> agencyIds = getManagerAgencyIds(userId);
        Set<Id> memberIds = new Set<Id>();

        if (!agencyIds.isEmpty()) {
            for (Agency_Member__c am : [
                SELECT Id
                FROM Agency_Member__c
                WHERE Agency__c IN :agencyIds
                    AND Agency_Member_Role__c != :RI_GoalSettingDTO.AGENCY_MANAGER
                    AND User__c != NULL
                    AND Employee_Record_Account__c != NULL
                    AND Employee_Record_Account__r.VRNA__Active_Employee__c = true
            ]) {
                memberIds.add(am.Id);
            }
        } else {
            for (Agency_Member__c am : [
                SELECT Id
                FROM Agency_Member__c
                WHERE User__c = :userId AND Agency_Member_Role__c != :RI_GoalSettingDTO.AGENCY_MANAGER
            ]) {
                memberIds.add(am.Id);
            }
        }

        return memberIds;
    }

    /**
     * @description Returns basic identity and role information for the given user.
     *              isAdmin is true when the user holds an active Agency Manager membership;
     *              falls back to checking the "System Administrator" profile.
     * @param       userId  The Salesforce User Id to look up.
     * @return      RI_GoalSettingDTO.UserInfoDTO containing isAdmin, agencyId, and agencyName.
     */
    @AuraEnabled(cacheable=true)
    public static RI_GoalSettingDTO.UserInfoDTO getUserInfo(Id userId) {
        RI_GoalSettingDTO.UserInfoDTO result = new RI_GoalSettingDTO.UserInfoDTO();

        List<Agency_Member__c> adminMembers = [
            SELECT Id, Agency__c, Agency__r.Name
            FROM Agency_Member__c
            WHERE User__c = :userId
                AND Agency_Member_Role__c = :RI_GoalSettingDTO.AGENCY_MANAGER
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = true
            LIMIT 1
        ];

        if (adminMembers.isEmpty()) {
            // Fallback: recognize manager by role alone if employee record is missing/inactive
            adminMembers = [
                SELECT Id, Agency__c, Agency__r.Name
                FROM Agency_Member__c
                WHERE User__c = :userId
                    AND Agency_Member_Role__c = :RI_GoalSettingDTO.AGENCY_MANAGER
                LIMIT 1
            ];
        }

        if (!adminMembers.isEmpty()) {
            result.isAdmin = true;
            result.agencyId = adminMembers[0].Agency__c;
            result.agencyName = adminMembers[0].Agency__r.Name;
        } else {
            // Fallback: treat Salesforce System Administrators as admins
            User u = [SELECT Profile.Name FROM User WHERE Id = :userId LIMIT 1];
            result.isAdmin = u.Profile.Name == 'System Administrator';
        }

        return result;
    }

    /**
     * @description Returns all active producer Agency_Member__c records for every agency managed
     *              by the given user. Returns an empty list if the user is not a manager.
     * @param       userId  The Salesforce User Id of the Agency Manager.
     * @return      List<RI_GoalSettingDTO.AgencyMemberDTO> sorted by member name ascending.
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_GoalSettingDTO.AgencyMemberDTO> getAgencyMembers(Id userId) {
        List<RI_GoalSettingDTO.AgencyMemberDTO> members = new List<RI_GoalSettingDTO.AgencyMemberDTO>();
        List<Id> agencyIds = new List<Id>();
        Boolean sysAdminMode = isSystemAdmin(userId);

        if (sysAdminMode) {
            agencyIds = getAllAgencyIds();
        } else {
            agencyIds = getManagerAgencyIds(userId);
            if (agencyIds.isEmpty()) {
                agencyIds = getUserAgencyIds(userId);
            }
        }

        if (agencyIds.isEmpty()) {
            return members;
        }

        List<Agency_Member__c> queryResults = [
            SELECT Id, User__c, User__r.Name, Agency_Member_Role__c
            FROM Agency_Member__c
            WHERE Agency__c IN :agencyIds
                AND User__c != NULL
            ORDER BY User__r.Name ASC
        ];

        // Determine which users to exclude
        Set<Id> excludeUserIds = new Set<Id>();
        if (sysAdminMode) {
            excludeUserIds.add(userId);
        } else {
            Set<Id> allUserIds = new Set<Id>();
            for (Agency_Member__c am : queryResults) {
                allUserIds.add(am.User__c);
            }
            excludeUserIds = getSystemAdminUserIds(allUserIds);
        }

        Set<Id> seenUserIds = new Set<Id>();
        for (Agency_Member__c am : queryResults) {
            if (excludeUserIds.contains(am.User__c)) {
                continue;
            }
            if (!sysAdminMode && seenUserIds.contains(am.User__c)) {
                continue;
            }
            seenUserIds.add(am.User__c);
            RI_GoalSettingDTO.AgencyMemberDTO dto = new RI_GoalSettingDTO.AgencyMemberDTO();
            dto.id = am.Id;
            dto.userId = am.User__c;
            dto.name = am.User__r.Name;
            dto.role = am.Agency_Member_Role__c;
            members.add(dto);
        }

        return members;
    }

    /**
     * @description Upserts Goal__c records for the given month. Deserializes the JSON array of
     *              GoalInputDTO, looks up any existing Goal__c for each producer in the same
     *              calendar month, and either updates the existing record or inserts a new one.
     *              Stamps Target_Bound_Premium__c, Target_Close_Rate__c, and
     *              Target_Renewal_Rate__c from the payload — the renewal rate is set once by
     *              the Agency Manager in the UI and passed through the payload so that all
     *              producer records for the month share the same agency-wide renewal target
     *              without requiring a separate saveRenewalGoal call.
     *              Throws AuraHandledException for missing required fields or DML failures.
     * @param       goalsJson  JSON-serialised List<RI_GoalSettingDTO.GoalInputDTO> from the LWC.
     *                         Each entry must include agencyMemberId, goalDate, targetBoundPremium,
     *                         targetCloseRate, and targetRenewalRate.
     */
    @AuraEnabled
    public static void saveGoals(String goalsJson) {
        try {
            List<RI_GoalSettingDTO.GoalInputDTO> goals = (List<RI_GoalSettingDTO.GoalInputDTO>) JSON.deserialize(
                goalsJson,
                List<RI_GoalSettingDTO.GoalInputDTO>.class
            );

            Set<Id> memberIds = new Set<Id>();
            Date sharedGoalDate;

            for (RI_GoalSettingDTO.GoalInputDTO g : goals) {
                if (String.isBlank(g.agencyMemberId) || String.isBlank(g.goalDate)) {
                    throw new AuraHandledException('Invalid data: agency member or goal date is missing.');
                }
                memberIds.add((Id) g.agencyMemberId);
                if (sharedGoalDate == null) {
                    sharedGoalDate = Date.valueOf(g.goalDate);
                }
            }

            Map<Id, Goal__c> existingByMemberId = new Map<Id, Goal__c>();
            for (Goal__c existing : [
                SELECT Id, Agency_Member__c
                FROM Goal__c
                WHERE Agency_Member__c IN :memberIds
                    AND CALENDAR_YEAR(Goal_Date__c) = :sharedGoalDate.year()
                    AND CALENDAR_MONTH(Goal_Date__c) = :sharedGoalDate.month()
            ]) {
                existingByMemberId.put(existing.Agency_Member__c, existing);
            }

            List<Goal__c> recordsToInsert = new List<Goal__c>();
            List<Goal__c> recordsToUpdate = new List<Goal__c>();

            for (RI_GoalSettingDTO.GoalInputDTO g : goals) {
                Id memberId = (Id) g.agencyMemberId;
                Goal__c record;

                if (existingByMemberId.containsKey(memberId)) {
                    record = existingByMemberId.get(memberId);
                    recordsToUpdate.add(record);
                } else {
                    record = new Goal__c(
                        Agency_Member__c = memberId,
                        Goal_Date__c = Date.valueOf(g.goalDate)
                    );
                    recordsToInsert.add(record);
                }

                record.Target_Bound_Premium__c = g.targetBoundPremium;
                record.Target_Close_Rate__c = g.targetCloseRate;
                record.Target_Renewal_Rate__c = g.targetRenewalRate;
            }

            if (!recordsToInsert.isEmpty()) {
                insert recordsToInsert;
            }
            if (!recordsToUpdate.isEmpty()) {
                update recordsToUpdate;
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Saves an agency-wide Target Renewal Rate for the given month. Resolves all
     *              active members in the user's managed agencies and upserts Goal__c records
     *              with the specified renewal rate. Existing Goal__c records are updated
     *              (Target_Renewal_Rate__c only); new records are created with only the
     *              renewal rate set.
     *
     *              Note: as of the current UI flow the renewal rate is stored in JS and stamped
     *              onto producer Goal__c records via saveGoals when production goals are saved.
     *              This method remains available for direct server-side use or future flows that
     *              need to persist the renewal rate independently of production goals.
     * @param       userId              The Salesforce User Id of the Agency Manager.
     * @param       year                The 4-digit calendar year.
     * @param       month               The calendar month (1-12).
     * @param       targetRenewalRate   The target renewal rate percentage (0-100).
     */
    @AuraEnabled
    public static void saveRenewalGoal(Id userId, Integer year, Integer month, Decimal targetRenewalRate) {
        try {
            if (targetRenewalRate == null || targetRenewalRate < 0 || targetRenewalRate > 100) {
                throw new AuraHandledException('Target Renewal Rate must be between 0 and 100.');
            }

            List<Id> agencyIds = getManagerAgencyIds(userId);
            if (agencyIds.isEmpty() && isSystemAdmin(userId)) {
                agencyIds = getAllAgencyIds();
            }
            if (agencyIds.isEmpty()) {
                throw new AuraHandledException('No managed agencies found for this user.');
            }

            // Get all active producer members in those agencies
            List<Agency_Member__c> allMembers = [
                SELECT Id, User__c
                FROM Agency_Member__c
                WHERE Agency__c IN :agencyIds
                    AND User__c != NULL
            ];

            // Exclude system admin users
            Set<Id> allUserIds = new Set<Id>();
            for (Agency_Member__c am : allMembers) {
                allUserIds.add(am.User__c);
            }
            Set<Id> excludeIds = getSystemAdminUserIds(allUserIds);

            Set<Id> memberIds = new Set<Id>();
            for (Agency_Member__c am : allMembers) {
                if (!excludeIds.contains(am.User__c)) {
                    memberIds.add(am.Id);
                }
            }

            if (memberIds.isEmpty()) {
                throw new AuraHandledException('No agency members found.');
            }

            Date goalDate = Date.newInstance(year, month, 1);

            // Find existing Goal__c records for this month
            Map<Id, Goal__c> existingByMemberId = new Map<Id, Goal__c>();
            for (Goal__c existing : [
                SELECT Id, Agency_Member__c
                FROM Goal__c
                WHERE Agency_Member__c IN :memberIds
                    AND CALENDAR_YEAR(Goal_Date__c) = :year
                    AND CALENDAR_MONTH(Goal_Date__c) = :month
            ]) {
                existingByMemberId.put(existing.Agency_Member__c, existing);
            }

            List<Goal__c> recordsToInsert = new List<Goal__c>();
            List<Goal__c> recordsToUpdate = new List<Goal__c>();

            for (Id memberId : memberIds) {
                if (existingByMemberId.containsKey(memberId)) {
                    Goal__c record = existingByMemberId.get(memberId);
                    record.Target_Renewal_Rate__c = targetRenewalRate;
                    recordsToUpdate.add(record);
                } else {
                    Goal__c record = new Goal__c(
                        Agency_Member__c = memberId,
                        Goal_Date__c = goalDate,
                        Target_Renewal_Rate__c = targetRenewalRate
                    );
                    recordsToInsert.add(record);
                }
            }

            if (!recordsToInsert.isEmpty()) {
                insert recordsToInsert;
            }
            if (!recordsToUpdate.isEmpty()) {
                update recordsToUpdate;
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Builds the full dashboard payload for the given user and month. Aggregates
     *              Goal__c actuals and targets across all active producers in the user's agency
     *              (or the user's own agency if they are a producer). Computes per-producer
     *              on_track / behind / not_set status and rolls up summary totals.
     * @param       userId  The Salesforce User Id (Agency Manager or Producer).
     * @param       year    The 4-digit calendar year to report on.
     * @param       month   The calendar month (1–12) to report on.
     * @return      RI_GoalSettingDTO.DashboardDTO containing producer rows and summary totals.
     */
    @AuraEnabled
    public static RI_GoalSettingDTO.DashboardDTO getDashboardData(Id userId, Integer year, Integer month) {
        RI_GoalSettingDTO.DashboardDTO dash = new RI_GoalSettingDTO.DashboardDTO();
        dash.rows = new List<RI_GoalSettingDTO.ProducerRowDTO>();
        dash.totalBoundPremium = 0;
        dash.totalTargetBoundPremium = 0;
        dash.overallRenewalRate = 0;
        dash.overallTargetRenewalRate = 0;
        dash.overallCloseRate = 0;
        dash.overallTargetCloseRate = 0;
        dash.producersOnTrack = 0;
        dash.producersBehind = 0;

        // ── Calendar helpers ──────────────────────────────────────────────────
        Date today = Date.today();
        Integer daysInMonth = RI_GoalSettingDTO.getDaysInMonth(year, month);
        dash.daysInMonth = daysInMonth;
        dash.currentDayOfMonth = (today.year() == year && today.month() == month) ? today.day() : daysInMonth;

        // ── Gather agency IDs ─────────────────────────────────────────────────
        List<Id> agencyIds = new List<Id>();
        Boolean sysAdminMode = isSystemAdmin(userId);

        if (sysAdminMode) {
            agencyIds = getAllAgencyIds();
        } else {
            agencyIds = getManagerAgencyIds(userId);
            if (agencyIds.isEmpty()) {
                // Standard user: find agencies via User__c or Employee_Record_Account__c
                agencyIds = getUserAgencyIds(userId);
            }
        }

        if (agencyIds.isEmpty()) {
            return dash;
        }

        // ── Gather all members in those agencies ──────────────────────────────
        List<Agency_Member__c> queryResults = [
            SELECT Id, User__c, User__r.Name
            FROM Agency_Member__c
            WHERE Agency__c IN :agencyIds
                AND User__c != NULL
            ORDER BY User__r.Name ASC
        ];

        // Determine which users to exclude
        Set<Id> excludeUserIds = new Set<Id>();
        if (sysAdminMode) {
            // System Admin: exclude only their own record
            excludeUserIds.add(userId);
        } else {
            // Agency Manager / Standard User: exclude any System Admin users
            Set<Id> allUserIds = new Set<Id>();
            for (Agency_Member__c am : queryResults) {
                allUserIds.add(am.User__c);
            }
            excludeUserIds = getSystemAdminUserIds(allUserIds);
        }

        List<Agency_Member__c> allMembers = new List<Agency_Member__c>();
        Set<Id> seenUserIds = new Set<Id>();
        for (Agency_Member__c am : queryResults) {
            if (excludeUserIds.contains(am.User__c)) {
                continue;
            }
            // Dedup by user only for non-sysAdmin (standard users already scoped to one agency)
            if (!sysAdminMode && seenUserIds.contains(am.User__c)) {
                continue;
            }
            seenUserIds.add(am.User__c);
            allMembers.add(am);
        }

        if (allMembers.isEmpty()) {
            return dash;
        }

        // ── Build member ID set ───────────────────────────────────────────────
        Set<Id> memberIds = new Set<Id>();
        for (Agency_Member__c am : allMembers) {
            memberIds.add(am.Id);
        }

        // ── Query Goals for this month ────────────────────────────────────────
        Map<Id, Goal__c> goalByMemberId = new Map<Id, Goal__c>();
        for (Goal__c g : [
            SELECT Id, Agency_Member__c, Target_Bound_Premium__c, Target_Renewal_Rate__c, Target_Close_Rate__c,
                   Actual_Bound_Premium__c, Actual_Renewal_Rate__c, Actual_Close_Rate__c
            FROM Goal__c
            WHERE Agency_Member__c IN :memberIds
                AND CALENDAR_YEAR(Goal_Date__c) = :year
                AND CALENDAR_MONTH(Goal_Date__c) = :month
        ]) {
            goalByMemberId.put(g.Agency_Member__c, g);
        }

        // ── Build per-row data and roll-up totals ─────────────────────────────
        Decimal totalActualPremium = 0;
        Decimal totalTargetPremium = 0;
        Decimal sumActualCloseRate = 0;
        Decimal sumTargetCloseRate = 0;
        Integer countWithGoal = 0;
        Integer countWithCloseGoal = 0;
        Integer onTrack = 0;
        Integer behind = 0;
        Decimal agencyTargetRenewalRate = 0;

        for (Agency_Member__c am : allMembers) {
            RI_GoalSettingDTO.ProducerRowDTO row = new RI_GoalSettingDTO.ProducerRowDTO();
            row.memberId = am.Id;
            row.memberName = am.User__r.Name;

            Goal__c goal = goalByMemberId.get(am.Id);

            if (goal != null) {
                row.targetBoundPremium = goal.Target_Bound_Premium__c != null ? goal.Target_Bound_Premium__c : 0;
                row.targetRenewalRate  = goal.Target_Renewal_Rate__c  != null ? goal.Target_Renewal_Rate__c  : 0;
                row.targetCloseRate    = goal.Target_Close_Rate__c    != null ? goal.Target_Close_Rate__c    : 0;
                row.actualBoundPremium = goal.Actual_Bound_Premium__c != null ? goal.Actual_Bound_Premium__c : 0;
                row.actualRenewalRate  = goal.Actual_Renewal_Rate__c  != null ? goal.Actual_Renewal_Rate__c  : 0;
                row.actualCloseRate    = goal.Actual_Close_Rate__c    != null ? goal.Actual_Close_Rate__c    : 0;

                totalActualPremium += row.actualBoundPremium;
                totalTargetPremium += row.targetBoundPremium;

                // Only average close rate for producers who have a close rate goal set
                if (row.targetCloseRate > 0) {
                    sumActualCloseRate += row.actualCloseRate;
                    sumTargetCloseRate += row.targetCloseRate;
                    countWithCloseGoal++;
                }

                // Pick up the agency-wide renewal target (same on all Goal__c records)
                if (agencyTargetRenewalRate == 0 && row.targetRenewalRate > 0) {
                    agencyTargetRenewalRate = row.targetRenewalRate;
                }

                // Status based on NB Bound Premium only; treat missing premium target as not_set
                if (row.targetBoundPremium > 0) {
                    row.status = (row.actualBoundPremium >= row.targetBoundPremium) ? 'on_track' : 'behind';
                    if (row.status == 'on_track') { onTrack++; } else { behind++; }
                    countWithGoal++;
                } else {
                    row.status = 'not_set';
                }
            } else {
                row.targetBoundPremium = 0;
                row.targetRenewalRate  = 0;
                row.targetCloseRate    = 0;
                row.actualBoundPremium = 0;
                row.actualRenewalRate  = 0;
                row.actualCloseRate    = 0;
                row.status = 'not_set';
            }

            dash.rows.add(row);
        }

        dash.totalBoundPremium       = totalActualPremium;
        dash.totalTargetBoundPremium = totalTargetPremium;
        dash.producersOnTrack        = onTrack;
        dash.producersBehind         = behind;
        dash.overallTargetRenewalRate = agencyTargetRenewalRate;

        if (countWithCloseGoal > 0) {
            dash.overallCloseRate       = (sumActualCloseRate / countWithCloseGoal).setScale(0, RoundingMode.FLOOR);
            dash.overallTargetCloseRate = (sumTargetCloseRate / countWithCloseGoal).setScale(0, RoundingMode.FLOOR);
        }

        // ── Agency-wide renewal rate: renewed / expiring policies ────────────
        Set<Id> agencyUserIds = new Set<Id>(seenUserIds);
        Map<Id, String> agencyNameMap = new Map<Id, String>();
        for (Agency__c ag : [SELECT Id, Name FROM Agency__c WHERE Id IN :agencyIds]) {
            agencyNameMap.put(ag.Id, ag.Name);
        }

        Integer totalExpiring = 0;
        Integer totalRenewed = 0;
        for (Id agId : agencyIds) {
            String agencyName = agencyNameMap.get(agId);
            if (agencyName == null) {
                continue;
            }

            AggregateResult[] expResults = [
                SELECT COUNT(Id) cnt
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :agencyUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.Name IN :RI_GoalSettingDTO.RENEWAL_RECORD_TYPE_NAMES
                  AND VRNA__Status__c IN :RI_GoalSettingDTO.RENEWAL_BASE_STATUSES
                  AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                  AND CCV_Policy__c = false
                  AND CALENDAR_YEAR(VRNA__Expiration_Date__c) = :year
                  AND CALENDAR_MONTH(VRNA__Expiration_Date__c) = :month
            ];
            if (!expResults.isEmpty() && expResults[0].get('cnt') != null) {
                totalExpiring += (Integer) expResults[0].get('cnt');
            }

            AggregateResult[] renResults = [
                SELECT COUNT(Id) cnt
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :agencyUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.Name IN :RI_GoalSettingDTO.RENEWAL_RECORD_TYPE_NAMES
                  AND VRNA__Status__c IN :RI_GoalSettingDTO.RENEWAL_BASE_STATUSES
                  AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                  AND CCV_Policy__c = false
                  AND CALENDAR_YEAR(VRNA__Expiration_Date__c) = :year
                  AND CALENDAR_MONTH(VRNA__Expiration_Date__c) = :month
                  AND VRNA__Superseded_By__c != null
                  AND VRNA__Superseded_By__r.VRNA__Status__c IN :RI_GoalSettingDTO.RENEWED_SUPERSEDING_STATUSES
            ];
            if (!renResults.isEmpty() && renResults[0].get('cnt') != null) {
                totalRenewed += (Integer) renResults[0].get('cnt');
            }
        }

        if (totalExpiring > 0) {
            dash.overallRenewalRate = (Decimal.valueOf(totalRenewed) / Decimal.valueOf(totalExpiring) * 100).setScale(1, RoundingMode.HALF_UP);
        }

        return dash;
    }
}