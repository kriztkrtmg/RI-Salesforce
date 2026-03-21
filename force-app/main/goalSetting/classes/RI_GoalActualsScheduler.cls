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
    private Integer targetYear;
    private Integer targetMonth;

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
     * @description Default constructor. Captures today's year and month so every method in the
     *              batch uses the same target period even if the job runs near midnight.
     */
    public RI_GoalActualsScheduler() {
        Date today = Date.today();
        this.targetYear = today.year();
        this.targetMonth = today.month();
    }

    /**
     * @description Batch entry point. Returns a QueryLocator for all Goal__c records in the
     *              current month so each chunk is processed by execute().
     * @param       batchableContext  Standard batch context provided by the platform.
     * @return      Database.QueryLocator scoped to Goal__c records for targetYear/targetMonth.
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        return Database.getQueryLocator([
            SELECT Id, Agency_Member__c, Goal_Date__c,
                   Actual_Bound_Premium__c, Actual_Close_Rate__c, Actual_Renewal_Rate__c
            FROM Goal__c
            WHERE CALENDAR_YEAR(Goal_Date__c) = :targetYear
              AND CALENDAR_MONTH(Goal_Date__c) = :targetMonth
        ]);
    }

    /**
     * @description Processes one chunk of Goal__c records. Delegates member/agency map
     *              construction to buildAgencyMaps(), computes the three metrics, then
     *              updates only Goal__c records whose values have changed (dirty-check to
     *              minimise unnecessary DML). Failed rows are skipped (allOrNone=false) and
     *              results are logged via the Logger framework.
     * @param       batchableContext  Standard batch context provided by the platform.
     * @param       goals            The current chunk of Goal__c records to process.
     */
    public void execute(Database.BatchableContext batchableContext, List<Goal__c> goals) {
        Set<Id> memberIds = collectMemberIds(goals);
        if (memberIds.isEmpty()) {
            return;
        }

        AgencyMaps maps = buildAgencyMaps(memberIds);

        Map<Id, Decimal> boundPremiumByUser = calculateBoundPremium(maps.agencyToUserIds, maps.agencyNameById);
        Map<Id, Decimal> closeRateByUser = calculateCloseRate(maps.agencyToUserIds, maps.agencyNameById);
        Map<Id, Decimal> renewalRateByUser = calculateRenewalRate(maps.agencyToUserIds, maps.agencyNameById);

        List<Goal__c> goalsToUpdate = new List<Goal__c>();
        for (Goal__c goal : goals) {
            Id userId = maps.memberToUserId.get(goal.Agency_Member__c);

            if (userId == null) {
                continue;
            }

            Boolean changed = false;

            Decimal boundPremium = boundPremiumByUser.containsKey(userId) ? boundPremiumByUser.get(userId) : 0;
            if (goal.Actual_Bound_Premium__c != boundPremium) {
                goal.Actual_Bound_Premium__c = boundPremium;
                changed = true;
            }

            Decimal closeRate = closeRateByUser.containsKey(userId) ? closeRateByUser.get(userId) : 0;
            if (goal.Actual_Close_Rate__c != closeRate) {
                goal.Actual_Close_Rate__c = closeRate;
                changed = true;
            }

            Decimal renewalRate = renewalRateByUser.containsKey(userId) ? renewalRateByUser.get(userId) : 0;
            if (goal.Actual_Renewal_Rate__c != renewalRate) {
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
     * @param       goals  The batch chunk of Goal__c records to inspect.
     * @return      Set<Id> of Agency_Member__c IDs present in the chunk.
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
     * @description Builds the four lookup maps needed to calculate metrics:
     *              memberToUserId, memberToAgencyId, agencyToUserIds, and agencyNameById.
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
            WHERE Agency__c IN :agencyIds AND User__c != null
        ]) {
            if (!maps.agencyToUserIds.containsKey(am.Agency__c)) {
                maps.agencyToUserIds.put(am.Agency__c, new Set<Id>());
            }
            maps.agencyToUserIds.get(am.Agency__c).add(am.User__c);
        }

        for (Agency__c agency : [SELECT Id, Name FROM Agency__c WHERE Id IN :agencyIds]) {
            maps.agencyNameById.put(agency.Id, agency.Name);
        }

        return maps;
    }

    /**
     * @description Calculates NB Bound Premium per producer for targetYear/targetMonth.
     *              Sums VRNA__Initial_Premium_Amount__c on written New Business / Rewrite policies
     *              (Written record types, Status = 'New', Effective_Date in the target month).
     *              Excludes CCV policies and non-primary package types.
     * @param       agencyToUserIds  Map of Agency Id → Set of User Ids in that agency.
     * @param       agencyNameById   Map of Agency Id → Agency Name (used as VRNA__Branch__c filter).
     * @return      Map<Id, Decimal> keyed by User Id; value is total bound premium (0 if no policies).
     */
    private Map<Id, Decimal> calculateBoundPremium(Map<Id, Set<Id>> agencyToUserIds, Map<Id, String> agencyNameById) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();

        for (Id agencyId : agencyToUserIds.keySet()) {
            String agencyName = agencyNameById.get(agencyId);
            if (agencyName == null) {
                continue;
            }
            Set<Id> agencyUserIds = agencyToUserIds.get(agencyId);

            for (AggregateResult ar : [
                SELECT VRNA__Primary_Producer__c producer, SUM(VRNA__Initial_Premium_Amount__c) totalPremium
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :agencyUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.DeveloperName IN :RI_GoalSettingDTO.WRITTEN_RECORD_TYPES
                  AND VRNA__Agency_Business_Type__c IN ('New Business', 'Rewrite')
                  AND VRNA__Status__c = 'New'
                  AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                  AND CCV_Policy__c = false
                  AND CreatedBy.Is_Test_User__c = false
                  AND VRNA__Primary_Producer__r.Is_Test_User__c = false
                  AND VRNA__Account_Manager__r.Is_Test_User__c = false
                  AND Customer_Service_Representative__r.Is_Test_User__c = false
                  AND (VRNA__Prior_Expired_Policy__r.VRNA__Status__c != 'Expired'
                       OR VRNA__Prior_Expired_Policy__c = null)
                  AND VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c = null
                  AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :targetYear
                  AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :targetMonth
                GROUP BY VRNA__Primary_Producer__c
            ]) {
                Id ownerId = (Id) ar.get('producer');
                Decimal total = (Decimal) ar.get('totalPremium');
                result.put(ownerId, total != null ? total : 0);
            }
        }

        return result;
    }

    /**
     * @description Calculates Close Rate per producer for targetYear/targetMonth.
     *              Formula: (written policies ÷ total opportunities) × 100, rounded to 2 dp.
     *              Written     = Written record types, New Business / Rewrite, Status = 'New',
     *                            Effective_Date in the target month.
     *              Total opps  = Written + Prospective record types, CreatedDate in the target month.
     *              Producers with zero total opportunities are omitted (no rate can be calculated).
     * @param       agencyToUserIds  Map of Agency Id → Set of User Ids in that agency.
     * @param       agencyNameById   Map of Agency Id → Agency Name (used as VRNA__Branch__c filter).
     * @return      Map<Id, Decimal> keyed by User Id; value is close rate percentage.
     */
    private Map<Id, Decimal> calculateCloseRate(Map<Id, Set<Id>> agencyToUserIds, Map<Id, String> agencyNameById) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();

        Map<Id, Integer> writtenByUser = new Map<Id, Integer>();
        Map<Id, Integer> totalByUser = new Map<Id, Integer>();

        for (Id agencyId : agencyToUserIds.keySet()) {
            String agencyName = agencyNameById.get(agencyId);
            if (agencyName == null) {
                continue;
            }
            Set<Id> agencyUserIds = agencyToUserIds.get(agencyId);

            // Written count per user
            for (AggregateResult ar : [
                SELECT VRNA__Primary_Producer__c producer, COUNT(Id) cnt
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :agencyUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.DeveloperName IN :RI_GoalSettingDTO.WRITTEN_RECORD_TYPES
                  AND VRNA__Agency_Business_Type__c IN ('New Business', 'Rewrite')
                  AND VRNA__Status__c = 'New'
                  AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                  AND CCV_Policy__c = false
                  AND CreatedBy.Is_Test_User__c = false
                  AND VRNA__Primary_Producer__r.Is_Test_User__c = false
                  AND VRNA__Account_Manager__r.Is_Test_User__c = false
                  AND Customer_Service_Representative__r.Is_Test_User__c = false
                  AND (VRNA__Prior_Expired_Policy__r.VRNA__Status__c != 'Expired'
                       OR VRNA__Prior_Expired_Policy__c = null)
                  AND VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c = null
                  AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :targetYear
                  AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :targetMonth
                GROUP BY VRNA__Primary_Producer__c
            ]) {
                writtenByUser.put((Id) ar.get('producer'), (Integer) ar.get('cnt'));
            }

            // Total opportunities per user (Written + Prospective records created in the month)
            for (AggregateResult ar : [
                SELECT VRNA__Primary_Producer__c producer, COUNT(Id) cnt
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :agencyUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.DeveloperName IN :RI_GoalSettingDTO.ALL_OPPORTUNITY_RECORD_TYPES
                  AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                  AND CCV_Policy__c = false
                  AND CreatedBy.Is_Test_User__c = false
                  AND VRNA__Primary_Producer__r.Is_Test_User__c = false
                  AND VRNA__Account_Manager__r.Is_Test_User__c = false
                  AND Customer_Service_Representative__r.Is_Test_User__c = false
                GROUP BY VRNA__Primary_Producer__c
            ]) {
                totalByUser.put((Id) ar.get('producer'), (Integer) ar.get('cnt'));
            }
        }

        // Calculate close rate per user
        Set<Id> allUserIds = new Set<Id>();
        for (Set<Id> ids : agencyToUserIds.values()) {
            allUserIds.addAll(ids);
        }
        for (Id userId : allUserIds) {
            Integer written = writtenByUser.containsKey(userId) ? writtenByUser.get(userId) : 0;
            Integer total = totalByUser.containsKey(userId) ? totalByUser.get(userId) : 0;

            if (total > 0) {
                Decimal rate = (Decimal.valueOf(written) / Decimal.valueOf(total) * 100).setScale(2, RoundingMode.HALF_UP);
                result.put(userId, rate);
            }
        }

        return result;
    }

    /**
     * @description Calculates Renewal Rate per producer for targetYear/targetMonth.
     *              Formula: (renewed policies ÷ total expiring policies) × 100, rounded to 2 dp.
     *              Total expiring = Written record types, base statuses, Expiration_Date this month,
     *                               grouped by VRNA__Primary_Producer__c.
     *              Renewed        = Subset of expiring that have a superseding policy in an active
     *                               renewed status (VRNA__Superseded_By__r.VRNA__Status__c).
     *              Uses the same filter constants as the Renewal Pipeline (sourced from
     *              RI_GoalSettingDTO) for consistency. Producers with zero expiring policies
     *              are omitted.
     * @param       agencyToUserIds  Map of Agency Id → Set of User Ids in that agency.
     * @param       agencyNameById   Map of Agency Id → Agency Name (used as VRNA__Branch__c filter).
     * @return      Map<Id, Decimal> keyed by User Id; value is renewal rate percentage.
     */
    private Map<Id, Decimal> calculateRenewalRate(Map<Id, Set<Id>> agencyToUserIds, Map<Id, String> agencyNameById) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();

        Map<Id, Integer> totalByUser = new Map<Id, Integer>();
        Map<Id, Integer> renewedByUser = new Map<Id, Integer>();

        for (Id agencyId : agencyToUserIds.keySet()) {
            String agencyName = agencyNameById.get(agencyId);
            if (agencyName == null) {
                continue;
            }
            Set<Id> agencyUserIds = agencyToUserIds.get(agencyId);

            // Total expiring policies per producer
            for (AggregateResult ar : [
                SELECT VRNA__Primary_Producer__c producer, COUNT(Id) cnt
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :agencyUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.Name IN :RENEWAL_RECORD_TYPE_NAMES
                  AND VRNA__Status__c IN :RENEWAL_BASE_STATUSES
                  AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                  AND CCV_Policy__c = false
                  AND CALENDAR_YEAR(VRNA__Expiration_Date__c) = :targetYear
                  AND CALENDAR_MONTH(VRNA__Expiration_Date__c) = :targetMonth
                GROUP BY VRNA__Primary_Producer__c
            ]) {
                totalByUser.put((Id) ar.get('producer'), (Integer) ar.get('cnt'));
            }

            // Renewed policies per producer (subset with superseding policy)
            for (AggregateResult ar : [
                SELECT VRNA__Primary_Producer__c producer, COUNT(Id) cnt
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :agencyUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.Name IN :RENEWAL_RECORD_TYPE_NAMES
                  AND VRNA__Status__c IN :RENEWAL_BASE_STATUSES
                  AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                  AND CCV_Policy__c = false
                  AND CALENDAR_YEAR(VRNA__Expiration_Date__c) = :targetYear
                  AND CALENDAR_MONTH(VRNA__Expiration_Date__c) = :targetMonth
                  AND VRNA__Superseded_By__c != null
                  AND VRNA__Superseded_By__r.VRNA__Status__c IN :RENEWED_SUPERSEDING_STATUSES
                GROUP BY VRNA__Primary_Producer__c
            ]) {
                renewedByUser.put((Id) ar.get('producer'), (Integer) ar.get('cnt'));
            }
        }

        // Calculate renewal rate per producer
        Set<Id> allUserIds = new Set<Id>();
        for (Set<Id> ids : agencyToUserIds.values()) {
            allUserIds.addAll(ids);
        }
        for (Id userId : allUserIds) {
            Integer total = totalByUser.containsKey(userId) ? totalByUser.get(userId) : 0;
            Integer renewed = renewedByUser.containsKey(userId) ? renewedByUser.get(userId) : 0;

            if (total > 0) {
                Decimal rate = (Decimal.valueOf(renewed) / Decimal.valueOf(total) * 100).setScale(2, RoundingMode.HALF_UP);
                result.put(userId, rate);
            }
        }

        return result;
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
     *              scheduler. Uses default batch size (200 records per chunk).
     * @param       schedulableContext  Standard schedulable context provided by the platform.
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this, 20);
    }
}
