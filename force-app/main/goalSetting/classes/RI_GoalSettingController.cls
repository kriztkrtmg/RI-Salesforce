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
    // ── Private helpers ───────────────────────────────────────────────────────

    /**
     * @description Returns Agency__c IDs where the user holds an active Agency Manager membership.
     *              Falls back to role-only check if the linked employee record is missing/inactive.
     */
    private static List<Id> getManagerAgencyIds(Id userId) {
        // Use the employee account Branch to pick the primary agency.
        // The employee account Branch__c value matches the Agency__c record Name,
        // so we filter down to the single agency that corresponds to the user's branch.
        List<Agency_Member__c> activeMembers = [
            SELECT Agency__c, Employee_Record_Account__r.Branch__c
            FROM Agency_Member__c
            WHERE
                User__c = :userId
                AND Agency_Member_Role__c = :RI_GoalSettingDTO.AGENCY_MANAGER
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
        ];
        if (!activeMembers.isEmpty()) {
            String userBranch = activeMembers[0].Employee_Record_Account__r.Branch__c;
            if (String.isNotBlank(userBranch)) {
                // Collect all agency IDs from the manager's memberships
                Set<Id> candidateAgencyIds = new Set<Id>();
                for (Agency_Member__c am : activeMembers) {
                    candidateAgencyIds.add(am.Agency__c);
                }
                // Find the agency whose Name matches the employee account branch
                for (Agency__c agency : [SELECT Id, Name FROM Agency__c WHERE Id IN :candidateAgencyIds]) {
                    if (agency.Name == userBranch) {
                        return new List<Id>{ agency.Id };
                    }
                }
            }
            // If no branch match found, fall back to first active agency
            return new List<Id>{ activeMembers[0].Agency__c };
        }
        // No active membership found — return empty
        return new List<Id>();
    }

    private static Boolean isSystemAdmin(Id userId) {
        return [
            SELECT Profile.PermissionsModifyAllData
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ]
        .Profile.PermissionsModifyAllData;
    }

    private static List<Id> getAllAgencyIds() {
        Set<Id> ids = new Set<Id>();
        for (Agency_Member__c am : [
            SELECT Agency__c
            FROM Agency_Member__c
            WHERE
                Agency__c != NULL
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
        ]) {
            ids.add(am.Agency__c);
        }
        return new List<Id>(ids);
    }

    private static Set<Id> getSystemAdminUserIds(Set<Id> userIds) {
        Set<Id> adminIds = new Set<Id>();
        if (userIds == null || userIds.isEmpty()) {
            return adminIds;
        }
        for (User u : [
            SELECT Id
            FROM User
            WHERE Id IN :userIds AND Profile.PermissionsModifyAllData = TRUE
        ]) {
            adminIds.add(u.Id);
        }
        return adminIds;
    }

    private static Id getEmployeeAccountId(Id userId) {
        for (Agency_Member__c am : [
            SELECT Employee_Record_Account__c
            FROM Agency_Member__c
            WHERE
                User__c = :userId
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
            LIMIT 1
        ]) {
            return am.Employee_Record_Account__c;
        }
        return null;
    }

    private static List<Id> getUserAgencyIds(Id userId) {
        Set<Id> ids = new Set<Id>();
        Id empAccountId = getEmployeeAccountId(userId);
        if (empAccountId == null) {
            return new List<Id>(ids);
        }
        for (Agency_Member__c am : [
            SELECT Agency__c
            FROM Agency_Member__c
            WHERE
                Agency__c != NULL
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
                AND (User__c = :userId
                OR Employee_Record_Account__c = :empAccountId)
        ]) {
            ids.add(am.Agency__c);
        }
        return new List<Id>(ids);
    }

    /**
     * @description Resolves agency IDs for a user using 3-tier priority:
     *              sysAdmin → all agencies; manager → managed agencies; producer → own agencies.
     *              Call isSystemAdmin() before this and pass the result to avoid a duplicate query.
     */
    private static List<Id> resolveAgencyIds(Id userId, Boolean sysAdminMode) {
        if (sysAdminMode) {
            return getAllAgencyIds();
        }
        List<Id> agencyIds = getManagerAgencyIds(userId);
        return agencyIds.isEmpty() ? getUserAgencyIds(userId) : agencyIds;
    }

    /**
     * @description Queries all Agency_Member__c records for the given agencies, excludes system
     *              admins (or the current user in sysAdmin mode), deduplicates by User__c for
     *              non-sysAdmin users, and returns the filtered list sorted by User__r.Name ASC.
     *              Fields selected: Id, User__c, User__r.Name, Agency_Member_Role__c.
     */
    private static List<Agency_Member__c> buildFilteredMembers(List<Id> agencyIds, Boolean sysAdminMode, Id userId) {
        List<Agency_Member__c> queryResults = [
            SELECT Id, User__c, User__r.Name, Agency_Member_Role__c
            FROM Agency_Member__c
            WHERE
                Agency__c IN :agencyIds
                AND User__c != NULL
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
            ORDER BY User__r.Name ASC
        ];

        Set<Id> allUserIds = new Set<Id>();
        for (Agency_Member__c am : queryResults) {
            allUserIds.add(am.User__c);
        }

        Set<Id> excludeUserIds = sysAdminMode ? new Set<Id>{ userId } : getSystemAdminUserIds(allUserIds);

        List<Agency_Member__c> filtered = new List<Agency_Member__c>();
        Set<Id> seenUserIds = new Set<Id>();
        for (Agency_Member__c am : queryResults) {
            if (excludeUserIds.contains(am.User__c)) {
                continue;
            }
            if (!sysAdminMode && seenUserIds.contains(am.User__c)) {
                continue;
            }
            seenUserIds.add(am.User__c);
            filtered.add(am);
        }
        return filtered;
    }

    private static Set<Id> collectUserIds(List<Agency_Member__c> members) {
        Set<Id> ids = new Set<Id>();
        for (Agency_Member__c am : members) {
            ids.add(am.User__c);
        }
        return ids;
    }

    // ── Public utility methods (consumed by service classes) ──────────────────

    /**
     * @description Resolves all Agency_Member__c IDs for the user's agencies using the same
     *              membership logic as getDashboardData: all non-sys-admin members, deduped by user.
     *              Used by RI_NbPremiumGoalService to ensure the pipeline indicator matches the
     *              Goal Settings dashboard totals exactly.
     * @param       userId  The Salesforce User Id to resolve members for.
     * @return      Set<Id> — Agency_Member__c record IDs; empty if no agencies found.
     */
    public static Set<Id> resolveAllMemberIds(Id userId) {
        Boolean sysAdminMode = isSystemAdmin(userId);
        List<Id> agencyIds = resolveAgencyIds(userId, sysAdminMode);
        if (agencyIds.isEmpty()) {
            return new Set<Id>();
        }
        Set<Id> memberIds = new Set<Id>();
        for (Agency_Member__c am : buildFilteredMembers(agencyIds, sysAdminMode, userId)) {
            memberIds.add(am.Id);
        }
        return memberIds;
    }

    /**
     * @description Resolves the set of Agency_Member__c IDs relevant to the given user:
     *              - Agency Manager → all active memberships across managed agencies (including
     *                the manager's own membership so their goal is included in totals).
     *              - Producer → the user's own Agency_Member__c IDs (any non-manager role).
     *              Called by RI_NbPremiumGoalService and RI_RenewalRateGoalService.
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
                WHERE
                    Agency__c IN :agencyIds
                    AND User__c != NULL
                    AND Employee_Record_Account__c != NULL
                    AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
            ]) {
                memberIds.add(am.Id);
            }
        } else {
            for (Agency_Member__c am : [
                SELECT Id
                FROM Agency_Member__c
                WHERE
                    User__c = :userId
                    AND Agency_Member_Role__c != :RI_GoalSettingDTO.AGENCY_MANAGER
                    AND Employee_Record_Account__c != NULL
                    AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
            ]) {
                memberIds.add(am.Id);
            }
        }
        return memberIds;
    }

    // ── @AuraEnabled methods ──────────────────────────────────────────────────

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
        List<Id> agencyIds = getManagerAgencyIds(userId);

        if (!agencyIds.isEmpty()) {
            result.isAdmin = true;
            result.agencyId = agencyIds[0];
            Agency__c ag = [SELECT Name FROM Agency__c WHERE Id = :agencyIds[0] LIMIT 1];
            result.agencyName = ag.Name;
        } else {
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
        Boolean sysAdminMode = isSystemAdmin(userId);
        List<Id> agencyIds = resolveAgencyIds(userId, sysAdminMode);
        List<RI_GoalSettingDTO.AgencyMemberDTO> members = new List<RI_GoalSettingDTO.AgencyMemberDTO>();
        if (agencyIds.isEmpty()) {
            return members;
        }
        for (Agency_Member__c am : buildFilteredMembers(agencyIds, sysAdminMode, userId)) {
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
     *              Stamps Target_Bound_Premium__c and Target_Close_Rate__c from the payload.
     *              Renewal rate is saved independently via saveRenewalGoal.
     *              Throws AuraHandledException for missing required fields or DML failures.
     * @param       goalsJson  JSON-serialised List<RI_GoalSettingDTO.GoalInputDTO> from the LWC.
     *                         Each entry must include agencyMemberId, goalDate, targetBoundPremium,
     *                         and targetCloseRate.
     */
    @AuraEnabled
    public static void saveGoals(String goalsJson, Boolean spreadToYear) {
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

            Integer startMonth = sharedGoalDate.month();
            Integer goalYear = sharedGoalDate.year();
            Integer endMonth = (spreadToYear == true) ? 12 : startMonth;

            // Query all existing goals from startMonth through endMonth for the year
            Date rangeStart = Date.newInstance(goalYear, startMonth, 1);
            Date rangeEnd = Date.newInstance(goalYear, endMonth, 1).addMonths(1).addDays(-1);
            Map<String, Goal__c> existingByKey = new Map<String, Goal__c>();
            for (Goal__c existing : [
                SELECT Id, Agency_Member__c, Goal_Date__c
                FROM Goal__c
                WHERE Agency_Member__c IN :memberIds AND Goal_Date__c >= :rangeStart AND Goal_Date__c <= :rangeEnd
            ]) {
                String key =
                    String.valueOf(existing.Agency_Member__c) +
                    '-' +
                    String.valueOf(existing.Goal_Date__c.month());
                existingByKey.put(key, existing);
            }

            List<Goal__c> recordsToInsert = new List<Goal__c>();
            List<Goal__c> recordsToUpdate = new List<Goal__c>();

            for (RI_GoalSettingDTO.GoalInputDTO g : goals) {
                Id memberId = (Id) g.agencyMemberId;

                for (Integer m = startMonth; m <= endMonth; m++) {
                    String key = String.valueOf(memberId) + '-' + String.valueOf(m);
                    Goal__c record;

                    if (existingByKey.containsKey(key)) {
                        record = existingByKey.get(key);
                        recordsToUpdate.add(record);
                    } else {
                        record = new Goal__c(
                            Agency_Member__c = memberId,
                            Goal_Date__c = Date.newInstance(goalYear, m, 1)
                        );
                        recordsToInsert.add(record);
                    }

                    record.Target_Bound_Premium__c = g.targetBoundPremium;
                    record.Target_Close_Rate__c = g.targetCloseRate;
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

            List<Agency_Member__c> allMembers = [
                SELECT Id, User__c
                FROM Agency_Member__c
                WHERE
                    Agency__c IN :agencyIds
                    AND User__c != NULL
                    AND Employee_Record_Account__c != NULL
                    AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
            ];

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

            // Spread renewal goal from selected month through December
            Date rangeStart = Date.newInstance(year, month, 1);
            Date rangeEnd = Date.newInstance(year, 12, 31);

            Map<String, Goal__c> existingByKey = new Map<String, Goal__c>();
            for (Goal__c existing : [
                SELECT Id, Agency_Member__c, Goal_Date__c
                FROM Goal__c
                WHERE Agency_Member__c IN :memberIds AND Goal_Date__c >= :rangeStart AND Goal_Date__c <= :rangeEnd
            ]) {
                String key =
                    String.valueOf(existing.Agency_Member__c) +
                    '-' +
                    String.valueOf(existing.Goal_Date__c.month());
                existingByKey.put(key, existing);
            }

            List<Goal__c> recordsToInsert = new List<Goal__c>();
            List<Goal__c> recordsToUpdate = new List<Goal__c>();

            for (Id memberId : memberIds) {
                for (Integer m = month; m <= 12; m++) {
                    String key = String.valueOf(memberId) + '-' + String.valueOf(m);

                    if (existingByKey.containsKey(key)) {
                        Goal__c record = existingByKey.get(key);
                        record.Target_Renewal_Rate__c = targetRenewalRate;
                        recordsToUpdate.add(record);
                    } else {
                        Goal__c record = new Goal__c(
                            Agency_Member__c = memberId,
                            Goal_Date__c = Date.newInstance(year, m, 1),
                            Target_Renewal_Rate__c = targetRenewalRate
                        );
                        recordsToInsert.add(record);
                    }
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

        // ── Resolve agencies and members ──────────────────────────────────────
        Boolean sysAdminMode = isSystemAdmin(userId);
        List<Id> agencyIds = resolveAgencyIds(userId, sysAdminMode);
        if (agencyIds.isEmpty()) {
            return dash;
        }

        List<Agency_Member__c> allMembers = buildFilteredMembers(agencyIds, sysAdminMode, userId);
        if (allMembers.isEmpty()) {
            return dash;
        }

        // ── Query Goals for this month ────────────────────────────────────────
        Set<Id> memberIds = new Set<Id>();
        for (Agency_Member__c am : allMembers) {
            memberIds.add(am.Id);
        }

        Map<Id, Goal__c> goalByMemberId = new Map<Id, Goal__c>();
        for (Goal__c g : [
            SELECT
                Id,
                Agency_Member__c,
                Target_Bound_Premium__c,
                Target_Renewal_Rate__c,
                Target_Close_Rate__c,
                Actual_Bound_Premium__c,
                Actual_Renewal_Rate__c,
                Actual_Close_Rate__c
            FROM Goal__c
            WHERE
                Agency_Member__c IN :memberIds
                AND CALENDAR_YEAR(Goal_Date__c) = :year
                AND CALENDAR_MONTH(Goal_Date__c) = :month
        ]) {
            goalByMemberId.put(g.Agency_Member__c, g);
        }

        // ── Build per-row data and roll-up totals ─────────────────────────────
        Decimal totalActualPremium = 0;
        Decimal totalTargetPremium = 0;
        Decimal sumTargetCloseRate = 0;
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
                row.targetRenewalRate = goal.Target_Renewal_Rate__c != null ? goal.Target_Renewal_Rate__c : 0;
                row.targetCloseRate = goal.Target_Close_Rate__c != null ? goal.Target_Close_Rate__c : 0;
                row.actualBoundPremium = goal.Actual_Bound_Premium__c != null ? goal.Actual_Bound_Premium__c : 0;
                row.actualRenewalRate = goal.Actual_Renewal_Rate__c != null ? goal.Actual_Renewal_Rate__c : 0;
                row.actualCloseRate = goal.Actual_Close_Rate__c != null ? goal.Actual_Close_Rate__c : 0;

                totalActualPremium += row.actualBoundPremium;
                totalTargetPremium += row.targetBoundPremium;

                if (row.targetCloseRate > 0) {
                    sumTargetCloseRate += row.targetCloseRate;
                    countWithCloseGoal++;
                }
                if (agencyTargetRenewalRate == 0 && row.targetRenewalRate > 0) {
                    agencyTargetRenewalRate = row.targetRenewalRate;
                }
                if (row.targetBoundPremium > 0) {
                    row.status = (row.actualBoundPremium >= row.targetBoundPremium) ? 'on_track' : 'behind';
                    if (row.status == 'on_track') {
                        onTrack++;
                    } else {
                        behind++;
                    }
                } else {
                    row.status = 'not_set';
                }
            } else {
                row.targetBoundPremium = 0;
                row.targetRenewalRate = 0;
                row.targetCloseRate = 0;
                row.actualBoundPremium = 0;
                row.actualRenewalRate = 0;
                row.actualCloseRate = 0;
                row.status = 'not_set';
            }

            dash.rows.add(row);
        }

        dash.totalBoundPremium = totalActualPremium;
        dash.totalTargetBoundPremium = totalTargetPremium;
        dash.producersOnTrack = onTrack;
        dash.producersBehind = behind;
        dash.overallTargetRenewalRate = agencyTargetRenewalRate;

        if (countWithCloseGoal > 0) {
            dash.overallTargetCloseRate = (sumTargetCloseRate / countWithCloseGoal).setScale(0, RoundingMode.FLOOR);
        }

        // ── Agency-wide renewal rate: 2 bulk queries instead of N×2 loop ─────
        // agencyUserIds mirrors the original seenUserIds (all de-duped producers)
        Set<Id> agencyUserIds = collectUserIds(allMembers);

        // Resolve branch name using same logic as RI_Policy_AMSharing:
        // Retail/Franchise → Agency Name; Platform/Hive → "Platform"
        Map<Id, String> agencyNameMap = new Map<Id, String>();
        for (Agency__c ag : [SELECT Id, Name, Agency_Type__c FROM Agency__c WHERE Id IN :agencyIds]) {
            if (
                ag.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                ag.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
            ) {
                agencyNameMap.put(ag.Id, ag.Name);
            } else {
                agencyNameMap.put(ag.Id, 'Platform');
            }
        }
        Set<String> agencyNames = new Set<String>();
        for (String name : agencyNameMap.values()) {
            if (name != null) {
                agencyNames.add(name);
            }
        }

        if (agencyNames.isEmpty()) {
            return dash;
        }

        Map<String, Integer> expiringByBranch = new Map<String, Integer>();
        for (AggregateResult ar : [
            SELECT COUNT(Id) cnt, VRNA__Branch__c branch
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :agencyUserIds
                AND VRNA__Branch__c IN :agencyNames
                AND VRNA__Expiration_Date__c >= LAST_N_DAYS:60
                AND VRNA__Expiration_Date__c <= NEXT_N_DAYS:90
                AND RecordType.Name IN :RI_GoalSettingDTO.RENEWAL_RECORD_TYPE_NAMES
                AND VRNA__Status__c IN :RI_GoalSettingDTO.RENEWAL_BASE_STATUSES
                AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                AND CCV_Policy__c = FALSE
                AND CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
            GROUP BY VRNA__Branch__c
        ]) {
            expiringByBranch.put((String) ar.get('branch'), (Integer) ar.get('cnt'));
        }

        Map<String, Integer> renewedByBranch = new Map<String, Integer>();
        for (AggregateResult ar : [
            SELECT COUNT(Id) cnt, VRNA__Branch__c branch
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :agencyUserIds
                AND VRNA__Branch__c IN :agencyNames
                AND VRNA__Expiration_Date__c >= LAST_N_DAYS:60
                AND VRNA__Expiration_Date__c <= NEXT_N_DAYS:90
                AND RecordType.Name IN :RI_GoalSettingDTO.RENEWAL_RECORD_TYPE_NAMES
                AND VRNA__Status__c IN :RI_GoalSettingDTO.RENEWAL_BASE_STATUSES
                AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                AND CCV_Policy__c = FALSE
                AND CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.VRNA__Status__c IN :RI_GoalSettingDTO.RENEWED_SUPERSEDING_STATUSES
                AND VRNA__Superseded_By__r.CCV_Policy__c = FALSE
                AND VRNA__Superseded_By__r.CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.Customer_Service_Representative__r.Is_Test_User__c = FALSE
            GROUP BY VRNA__Branch__c
        ]) {
            renewedByBranch.put((String) ar.get('branch'), (Integer) ar.get('cnt'));
        }

        Integer totalExpiring = 0;
        Integer totalRenewed = 0;
        for (String agName : agencyNames) {
            if (expiringByBranch.containsKey(agName)) {
                totalExpiring += expiringByBranch.get(agName);
            }
            if (renewedByBranch.containsKey(agName)) {
                totalRenewed += renewedByBranch.get(agName);
            }
        }

        if (totalExpiring > 0) {
            dash.overallRenewalRate = (Decimal.valueOf(totalRenewed) /
                Decimal.valueOf(totalExpiring) *
                100)
                .setScale(1, RoundingMode.HALF_UP);
        }

        // ── Agency-wide close rate: totalWritten / totalOpportunities × 100 ───
        Map<String, Integer> writtenByBranch = new Map<String, Integer>();
        for (AggregateResult ar : [
            SELECT COUNT(Id) cnt, VRNA__Branch__c branch
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :agencyUserIds
                AND VRNA__Branch__c IN :agencyNames
                AND RecordType.DeveloperName IN :RI_GoalSettingDTO.WRITTEN_RECORD_TYPES
                AND VRNA__Agency_Business_Type__c IN ('New Business', 'Rewrite')
                AND VRNA__Status__c = 'New'
                AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                AND CCV_Policy__c = FALSE
                AND VRNA__House__c = FALSE
                AND CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
                AND (VRNA__Prior_Expired_Policy__r.VRNA__Status__c != 'Expired'
                OR VRNA__Prior_Expired_Policy__c = NULL)
                AND VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c = NULL
                AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :year
                AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :month
            GROUP BY VRNA__Branch__c
        ]) {
            writtenByBranch.put((String) ar.get('branch'), (Integer) ar.get('cnt'));
        }

        Map<String, Integer> totalOppsByBranch = new Map<String, Integer>();
        for (AggregateResult ar : [
            SELECT COUNT(Id) cnt, VRNA__Branch__c branch
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :agencyUserIds
                AND VRNA__Branch__c IN :agencyNames
                AND RecordType.DeveloperName IN :RI_GoalSettingDTO.PROSPECTIVE_RECORD_TYPES
                AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                AND CCV_Policy__c = FALSE
                AND VRNA__House__c = FALSE
                AND CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
            GROUP BY VRNA__Branch__c
        ]) {
            totalOppsByBranch.put((String) ar.get('branch'), (Integer) ar.get('cnt'));
        }

        Integer totalWritten = 0;
        Integer totalProspective = 0;
        for (String agName : agencyNames) {
            if (writtenByBranch.containsKey(agName)) {
                totalWritten += writtenByBranch.get(agName);
            }
            if (totalOppsByBranch.containsKey(agName)) {
                totalProspective += totalOppsByBranch.get(agName);
            }
        }

        // Denominator = written this month + prospective all time
        Integer totalDenominator = totalWritten + totalProspective;
        if (totalDenominator > 0) {
            dash.overallCloseRate = (Decimal.valueOf(totalWritten) /
                Decimal.valueOf(totalDenominator) *
                100)
                .setScale(0, RoundingMode.FLOOR);
        }

        return dash;
    }
}
