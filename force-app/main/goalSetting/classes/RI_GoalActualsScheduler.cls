/**
 * @description Daily batch job that recalculates and stores three actual metrics on Goal__c
 *              for the current calendar month:
 *
 *              - Actual_Bound_Premium__c  (per producer) — sum of VRNA__Initial_Premium_Amount__c
 *                on written New Business / Rewrite policies effective this month.
 *              - Actual_Close_Rate__c     (per producer) — written policies ÷ total opportunities
 *                (written + prospective) created this month, expressed as a percentage.
 *              - Actual_Renewal_Rate__c   (per producer)  — renewed policies ÷ total expiring
 *                policies this month, expressed as a percentage.
 *
 *              All shared constants (record type names, statuses) are sourced from
 *              RI_GoalSettingDTO to keep them in one place.
 *
 *              Schedule via: System.schedule('Goal Actuals Daily', '0 0 2 * * ?', new RI_GoalActualsScheduler());
 *
 * @author      Renegade Insurance
 * @group       Goal Setting
 * @last modified on  : 03-18-2026
 */
public class RI_GoalActualsScheduler implements Database.Batchable<sObject>, Schedulable {
    private static final List<String> RENEWAL_RECORD_TYPE_NAMES = RI_GoalSettingDTO.RENEWAL_RECORD_TYPE_NAMES;
    private static final List<String> RENEWAL_BASE_STATUSES = RI_GoalSettingDTO.RENEWAL_BASE_STATUSES;
    private static final List<String> RENEWED_SUPERSEDING_STATUSES = RI_GoalSettingDTO.RENEWED_SUPERSEDING_STATUSES;

    // ── Inner class for agency/member map bundle ──────────────────────────────
    private class AgencyMaps {
        Map<Id, Id> memberToUserId = new Map<Id, Id>();
        Map<Id, Id> memberToAgencyId = new Map<Id, Id>();
        Map<Id, Set<Id>> agencyToUserIds = new Map<Id, Set<Id>>();
        Map<Id, String> agencyNameById = new Map<Id, String>();
    }

    /**
     * @description Batch entry point. Uses today's year/month as local variables so the
     *              batch always processes the current calendar month — no instance state,
     *              no frozen values from scheduling time.
     * @param       batchableContext  Standard batch context provided by the platform.
     * @return      Database.QueryLocator scoped to Goal__c records for the current month.
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Date today = Date.today();
        Integer targetYear = today.year();
        Integer targetMonth = today.month();
        return Database.getQueryLocator(
            [
                SELECT
                    Id,
                    Agency_Member__c,
                    Goal_Date__c,
                    Actual_Bound_Premium__c,
                    Actual_Close_Rate__c,
                    Actual_Renewal_Rate__c
                FROM Goal__c
                WHERE CALENDAR_YEAR(Goal_Date__c) = :targetYear AND CALENDAR_MONTH(Goal_Date__c) = :targetMonth
            ]
        );
    }

    /**
     * @description Processes one chunk of Goal__c records. Builds agency/user maps once,
     *              computes the three metrics with bulk queries (no SOQL inside loops), then
     *              updates only Goal__c records whose values have changed. Failed rows are
     *              skipped (allOrNone=false) and results are logged via the Logger framework.
     * @param       batchableContext  Standard batch context provided by the platform.
     * @param       goals            The current chunk of Goal__c records to process.
     */
    public void execute(Database.BatchableContext batchableContext, List<Goal__c> goals) {
        Set<Id> memberIds = collectMemberIds(goals);
        if (memberIds.isEmpty()) {
            return;
        }

        Date today = Date.today();
        Integer targetYear = today.year();
        Integer targetMonth = today.month();

        AgencyMaps maps = buildAgencyMaps(memberIds);
        Logger.info(
            'RI_GoalActualsScheduler.execute() - Agency maps built.' +
                ' memberToUserId size: ' +
                maps.memberToUserId.size() +
                ', agencyToUserIds size: ' +
                maps.agencyToUserIds.size() +
                ', agencyNameById: ' +
                JSON.serialize(maps.agencyNameById)
        );

        Map<Id, Decimal> boundPremiumByUser = calculateBoundPremium(maps, targetYear, targetMonth);
        Logger.info(
            'RI_GoalActualsScheduler.execute() - Bound premium calculated.' +
                ' Result: ' +
                JSON.serialize(boundPremiumByUser)
        );

        Map<Id, Decimal> closeRateByUser = calculateCloseRate(maps, targetYear, targetMonth);
        Logger.info(
            'RI_GoalActualsScheduler.execute() - Close rate calculated.' + ' Result: ' + JSON.serialize(closeRateByUser)
        );

        Map<Id, Decimal> renewalRateByUser = calculateRenewalRate(maps);
        Logger.info(
            'RI_GoalActualsScheduler.execute() - Renewal rate calculated.' +
                ' Result: ' +
                JSON.serialize(renewalRateByUser)
        );

        List<Goal__c> goalsToUpdate = new List<Goal__c>();
        for (Goal__c goal : goals) {
            Id userId = maps.memberToUserId.get(goal.Agency_Member__c);
            if (userId == null) {
                Logger.info(
                    'RI_GoalActualsScheduler.execute() - Skipping Goal Id: ' +
                        goal.Id +
                        ' — no userId found for Agency_Member__c: ' +
                        goal.Agency_Member__c
                );
                continue;
            }

            Boolean changed = false;

            Decimal boundPremium = boundPremiumByUser.containsKey(userId) ? boundPremiumByUser.get(userId) : 0;
            if (goal.Actual_Bound_Premium__c != boundPremium) {
                Logger.info(
                    'RI_GoalActualsScheduler.execute() - Updating Actual_Bound_Premium__c.' +
                        ' Goal Id: ' +
                        goal.Id +
                        ', User Id: ' +
                        userId +
                        ', Old: ' +
                        goal.Actual_Bound_Premium__c +
                        ', New: ' +
                        boundPremium
                );
                goal.Actual_Bound_Premium__c = boundPremium;
                changed = true;
            }

            Decimal closeRate = closeRateByUser.containsKey(userId) ? closeRateByUser.get(userId) : 0;
            if (goal.Actual_Close_Rate__c != closeRate) {
                Logger.info(
                    'RI_GoalActualsScheduler.execute() - Updating Actual_Close_Rate__c.' +
                        ' Goal Id: ' +
                        goal.Id +
                        ', User Id: ' +
                        userId +
                        ', Old: ' +
                        goal.Actual_Close_Rate__c +
                        ', New: ' +
                        closeRate
                );
                goal.Actual_Close_Rate__c = closeRate;
                changed = true;
            }

            Decimal renewalRate = renewalRateByUser.containsKey(userId) ? renewalRateByUser.get(userId) : 0;
            if (goal.Actual_Renewal_Rate__c != renewalRate) {
                Logger.info(
                    'RI_GoalActualsScheduler.execute() - Updating Actual_Renewal_Rate__c.' +
                        ' Goal Id: ' +
                        goal.Id +
                        ', User Id: ' +
                        userId +
                        ', Old: ' +
                        goal.Actual_Renewal_Rate__c +
                        ', New: ' +
                        renewalRate
                );
                goal.Actual_Renewal_Rate__c = renewalRate;
                changed = true;
            }

            if (changed) {
                goalsToUpdate.add(goal);
            }
        }

        if (!goalsToUpdate.isEmpty()) {
            List<Database.SaveResult> updateResults = Database.update(goalsToUpdate, false);
            Logger.info('RI_GoalActualsScheduler Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    /**
     * @description Collects non-null Agency_Member__c IDs from a list of Goal__c records.
     */
    private static Set<Id> collectMemberIds(List<Goal__c> goals) {
        Set<Id> memberIds = new Set<Id>();
        for (Goal__c g : goals) {
            if (g.Agency_Member__c != null) {
                memberIds.add(g.Agency_Member__c);
            }
        }
        return memberIds;
    }

    /**
     * @description Builds the four lookup maps needed to calculate metrics.
     *              Executes three flat queries — no nested loops.
     * @param       memberIds  Agency_Member__c IDs from the current batch chunk.
     * @return      AgencyMaps containing all four maps populated from the database.
     */
    private static AgencyMaps buildAgencyMaps(Set<Id> memberIds) {
        AgencyMaps maps = new AgencyMaps();
        Set<Id> agencyIds = new Set<Id>();

        for (Agency_Member__c am : [
            SELECT Id, User__c, Agency__c
            FROM Agency_Member__c
            WHERE Id IN :memberIds
        ]) {
            if (am.User__c != null) {
                maps.memberToUserId.put(am.Id, am.User__c);
            }
            if (am.Agency__c != null) {
                agencyIds.add(am.Agency__c);
                maps.memberToAgencyId.put(am.Id, am.Agency__c);
            }
        }

        for (Agency_Member__c am : [
            SELECT Id, User__c, Agency__c
            FROM Agency_Member__c
            WHERE
                Agency__c IN :agencyIds
                AND User__c != NULL
                AND Employee_Record_Account__c != NULL
                AND Employee_Record_Account__r.VRNA__Active_Employee__c = TRUE
        ]) {
            if (!maps.agencyToUserIds.containsKey(am.Agency__c)) {
                maps.agencyToUserIds.put(am.Agency__c, new Set<Id>());
            }
            maps.agencyToUserIds.get(am.Agency__c).add(am.User__c);
        }

        // Resolve branch name using same logic as RI_Policy_AMSharing:
        // Retail/Franchise → Agency Name; Platform/Hive → "Platform"
        for (Agency__c agency : [SELECT Id, Name, Agency_Type__c FROM Agency__c WHERE Id IN :agencyIds]) {
            if (
                agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
                agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
            ) {
                maps.agencyNameById.put(agency.Id, agency.Name);
            } else {
                maps.agencyNameById.put(agency.Id, 'Platform');
            }
        }

        return maps;
    }

    // ── Static helpers shared by all three calculate methods ──────────────────

    /** Flattens all user IDs across all agencies into one set. */
    private static Set<Id> getAllUserIds(Map<Id, Set<Id>> agencyToUserIds) {
        Set<Id> all = new Set<Id>();
        for (Set<Id> ids : agencyToUserIds.values()) {
            all.addAll(ids);
        }
        return all;
    }

    /** Returns the set of non-null agency names from the maps bundle. */
    private static Set<String> getAgencyNames(AgencyMaps maps) {
        Set<String> names = new Set<String>();
        for (String name : maps.agencyNameById.values()) {
            if (name != null) {
                names.add(name);
            }
        }
        return names;
    }

    /**
     * @description Builds a reverse map from agency branch name → the set of user IDs that
     *              belong to that agency. Used to post-filter aggregate query results so that
     *              a producer's policies are only attributed to their own agency's branch.
     */
    private static Map<String, Set<Id>> buildNameToUserIds(AgencyMaps maps) {
        Map<String, Set<Id>> nameToUserIds = new Map<String, Set<Id>>();
        for (Id agId : maps.agencyToUserIds.keySet()) {
            String name = maps.agencyNameById.get(agId);
            if (name == null) {
                continue;
            }
            if (!nameToUserIds.containsKey(name)) {
                nameToUserIds.put(name, new Set<Id>());
            }
            nameToUserIds.get(name).addAll(maps.agencyToUserIds.get(agId));
        }
        return nameToUserIds;
    }

    /**
     * @description Computes a per-user rate: (numerator / denominator) × 100, rounded to
     *              the given decimal scale. Users with a zero or missing denominator are omitted.
     */
    private static Map<Id, Decimal> computeRatePerUser(
        Map<Id, Integer> numerator,
        Map<Id, Integer> denominator,
        Set<Id> allUserIds,
        Integer scale
    ) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();
        for (Id userId : allUserIds) {
            Integer denom = denominator.containsKey(userId) ? denominator.get(userId) : 0;
            if (denom > 0) {
                Integer num = numerator.containsKey(userId) ? numerator.get(userId) : 0;
                result.put(
                    userId,
                    (Decimal.valueOf(num) / Decimal.valueOf(denom) * 100).setScale(scale, RoundingMode.HALF_UP)
                );
            }
        }
        return result;
    }

    // ── Metric calculators (one bulk query each, no SOQL in loops) ────────────

    /**
     * @description Calculates NB Bound Premium per producer for targetYear/targetMonth.
     *              Runs a single aggregate query grouped by producer + branch and post-filters
     *              results to ensure each producer's premium is attributed to their own agency.
     * @param       maps  The agency/member map bundle for the current batch chunk.
     * @return      Map<Id, Decimal> keyed by User Id; value is total bound premium.
     */
    private Map<Id, Decimal> calculateBoundPremium(AgencyMaps maps, Integer targetYear, Integer targetMonth) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();
        Set<Id> allUserIds = getAllUserIds(maps.agencyToUserIds);
        Set<String> allAgencyNames = getAgencyNames(maps);
        Map<String, Set<Id>> nameToUserIds = buildNameToUserIds(maps);

        if (allUserIds.isEmpty() || allAgencyNames.isEmpty()) {
            return result;
        }

        for (AggregateResult ar : [
            SELECT
                VRNA__Primary_Producer__c producer,
                VRNA__Branch__c branch,
                SUM(VRNA__Initial_Premium_Amount__c) totalPremium
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :allUserIds
                AND VRNA__Branch__c IN :allAgencyNames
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
                AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :targetYear
                AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :targetMonth
            GROUP BY VRNA__Primary_Producer__c, VRNA__Branch__c
        ]) {
            Id producer = (Id) ar.get('producer');
            String branch = (String) ar.get('branch');
            Set<Id> validUsers = nameToUserIds.get(branch);
            if (validUsers == null || !validUsers.contains(producer)) {
                continue;
            }
            Decimal total = (Decimal) ar.get('totalPremium');
            Decimal existing = result.containsKey(producer) ? result.get(producer) : 0;
            result.put(producer, existing + (total != null ? total : 0));
        }

        return result;
    }

    /**
     * @description Calculates Close Rate per producer for targetYear/targetMonth.
     *              Runs two bulk aggregate queries (written count + total opportunities),
     *              post-filters by agency membership, then delegates rate computation.
     *              Formula: (written ÷ total opportunities) × 100, rounded to 2 dp.
     * @param       maps  The agency/member map bundle for the current batch chunk.
     * @return      Map<Id, Decimal> keyed by User Id; value is close rate percentage.
     */
    private Map<Id, Decimal> calculateCloseRate(AgencyMaps maps, Integer targetYear, Integer targetMonth) {
        Set<Id> allUserIds = getAllUserIds(maps.agencyToUserIds);
        Set<String> allAgencyNames = getAgencyNames(maps);
        Map<String, Set<Id>> nameToUserIds = buildNameToUserIds(maps);

        if (allUserIds.isEmpty() || allAgencyNames.isEmpty()) {
            return new Map<Id, Decimal>();
        }

        Map<Id, Integer> writtenByUser = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT VRNA__Primary_Producer__c producer, VRNA__Branch__c branch, COUNT(Id) cnt
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :allUserIds
                AND VRNA__Branch__c IN :allAgencyNames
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
                AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :targetYear
                AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :targetMonth
            GROUP BY VRNA__Primary_Producer__c, VRNA__Branch__c
        ]) {
            Id producer = (Id) ar.get('producer');
            String branch = (String) ar.get('branch');
            Set<Id> validUsers = nameToUserIds.get(branch);
            if (validUsers == null || !validUsers.contains(producer)) {
                continue;
            }
            Integer existing = writtenByUser.containsKey(producer) ? writtenByUser.get(producer) : 0;
            writtenByUser.put(producer, existing + (Integer) ar.get('cnt'));
        }

        Map<Id, Integer> totalByUser = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT VRNA__Primary_Producer__c producer, VRNA__Branch__c branch, COUNT(Id) cnt
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :allUserIds
                AND VRNA__Branch__c IN :allAgencyNames
                AND RecordType.DeveloperName IN :RI_GoalSettingDTO.PROSPECTIVE_RECORD_TYPES
                AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                AND CCV_Policy__c = FALSE
                AND VRNA__House__c = FALSE
                AND CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
            GROUP BY VRNA__Primary_Producer__c, VRNA__Branch__c
        ]) {
            Id producer = (Id) ar.get('producer');
            String branch = (String) ar.get('branch');
            Set<Id> validUsers = nameToUserIds.get(branch);
            if (validUsers == null || !validUsers.contains(producer)) {
                continue;
            }
            Integer existing = totalByUser.containsKey(producer) ? totalByUser.get(producer) : 0;
            totalByUser.put(producer, existing + (Integer) ar.get('cnt'));
        }

        // Denominator = written this month + prospective all time
        Map<Id, Integer> denominatorByUser = new Map<Id, Integer>();
        for (Id userId : allUserIds) {
            Integer written = writtenByUser.containsKey(userId) ? writtenByUser.get(userId) : 0;
            Integer prospective = totalByUser.containsKey(userId) ? totalByUser.get(userId) : 0;
            if (written + prospective > 0) {
                denominatorByUser.put(userId, written + prospective);
            }
        }

        return computeRatePerUser(writtenByUser, denominatorByUser, allUserIds, 2);
    }

    /**
     * @description Calculates Renewal Rate per producer for targetYear/targetMonth.
     *              Runs two bulk aggregate queries (total expiring + renewed), post-filters
     *              by agency membership, then delegates rate computation.
     *              Formula: (renewed ÷ total expiring) × 100, rounded to 2 dp.
     * @param       maps  The agency/member map bundle for the current batch chunk.
     * @return      Map<Id, Decimal> keyed by User Id; value is renewal rate percentage.
     */
    private Map<Id, Decimal> calculateRenewalRate(AgencyMaps maps) {
        Set<Id> allUserIds = getAllUserIds(maps.agencyToUserIds);
        Set<String> allAgencyNames = getAgencyNames(maps);
        Map<String, Set<Id>> nameToUserIds = buildNameToUserIds(maps);

        if (allUserIds.isEmpty() || allAgencyNames.isEmpty()) {
            return new Map<Id, Decimal>();
        }

        Map<Id, Integer> totalByUser = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT VRNA__Primary_Producer__c producer, VRNA__Branch__c branch, COUNT(Id) cnt
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :allUserIds
                AND VRNA__Branch__c IN :allAgencyNames
                AND VRNA__Expiration_Date__c >= LAST_N_DAYS:60
                AND VRNA__Expiration_Date__c <= NEXT_N_DAYS:90
                AND RecordType.Name IN :RENEWAL_RECORD_TYPE_NAMES
                AND VRNA__Status__c IN :RENEWAL_BASE_STATUSES
                AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                AND CCV_Policy__c = FALSE
                AND CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
            GROUP BY VRNA__Primary_Producer__c, VRNA__Branch__c
        ]) {
            Id producer = (Id) ar.get('producer');
            String branch = (String) ar.get('branch');
            Set<Id> validUsers = nameToUserIds.get(branch);
            if (validUsers == null || !validUsers.contains(producer)) {
                continue;
            }
            Integer existing = totalByUser.containsKey(producer) ? totalByUser.get(producer) : 0;
            totalByUser.put(producer, existing + (Integer) ar.get('cnt'));
        }

        Map<Id, Integer> renewedByUser = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT VRNA__Primary_Producer__c producer, VRNA__Branch__c branch, COUNT(Id) cnt
            FROM VRNA__Policy__c
            WHERE
                VRNA__Primary_Producer__c IN :allUserIds
                AND VRNA__Branch__c IN :allAgencyNames
                AND VRNA__Expiration_Date__c >= LAST_N_DAYS:60
                AND VRNA__Expiration_Date__c <= NEXT_N_DAYS:90
                AND RecordType.Name IN :RENEWAL_RECORD_TYPE_NAMES
                AND VRNA__Status__c IN :RENEWAL_BASE_STATUSES
                AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                AND CCV_Policy__c = FALSE
                AND CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.VRNA__Status__c IN :RENEWED_SUPERSEDING_STATUSES
                AND VRNA__Superseded_By__r.CCV_Policy__c = FALSE
                AND VRNA__Superseded_By__r.CreatedBy.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                AND VRNA__Superseded_By__r.Customer_Service_Representative__r.Is_Test_User__c = FALSE
            GROUP BY VRNA__Primary_Producer__c, VRNA__Branch__c
        ]) {
            Id producer = (Id) ar.get('producer');
            String branch = (String) ar.get('branch');
            Set<Id> validUsers = nameToUserIds.get(branch);
            if (validUsers == null || !validUsers.contains(producer)) {
                continue;
            }
            Integer existing = renewedByUser.containsKey(producer) ? renewedByUser.get(producer) : 0;
            renewedByUser.put(producer, existing + (Integer) ar.get('cnt'));
        }

        return computeRatePerUser(renewedByUser, totalByUser, allUserIds, 2);
    }

    /**
     * @description Batch completion callback. Logs a completion message via the Logger framework.
     * @param       batchableContext  Standard batch context provided by the platform.
     */
    public void finish(Database.BatchableContext batchableContext) {
        System.debug('Batch run Successfully');
        Logger.info('RI_GoalActualsScheduler Batch completed');
        Logger.saveLog();
    }

    /**
     * @description Schedulable entry point. Fires the batch job when invoked by the Salesforce
     *              scheduler. The target month is re-captured inside start() on every fire, so
     *              month rollovers are handled automatically without a manual re-schedule.
     * @param       schedulableContext  Standard schedulable context provided by the platform.
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this, 20);
    }
}
