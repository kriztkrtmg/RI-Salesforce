/**
 * @description Service class for the ri_RenewalRateGoalIndicator LWC. Returns the current
 *              user's Renewal Rate goal indicator data for the current month.
 *
 *              Primary data source: Actual_Renewal_Rate__c pre-calculated by
 *              RI_GoalActualsScheduler and stored on Goal__c.
 *              Fallback: If the scheduler has not yet run for the month (actualRenewalRate = 0),
 *              calculates the renewal rate live from VRNA__Policy__c expiration and superseding
 *              policy data — using the same filter constants as the scheduler and Renewal Pipeline.
 *
 *              Works for both Agency Managers and Producers via
 *              RI_GoalSettingController.resolveProducerMemberIds().
 *
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
public without sharing class RI_RenewalRateGoalService {
    private static final List<String> RENEWAL_RECORD_TYPE_NAMES = RI_GoalSettingDTO.RENEWAL_RECORD_TYPE_NAMES;
    private static final List<String> RENEWAL_BASE_STATUSES = RI_GoalSettingDTO.RENEWAL_BASE_STATUSES;
    private static final List<String> RENEWED_SUPERSEDING_STATUSES = RI_GoalSettingDTO.RENEWED_SUPERSEDING_STATUSES;

    /**
     * @description DTO returned by getRenewalRateIndicator containing target and actual renewal rate.
     */
    public class GoalIndicatorDTO {
        @AuraEnabled
        public Boolean hasGoal;
        @AuraEnabled
        public Decimal targetRenewalRate;
        @AuraEnabled
        public Decimal actualRenewalRate;
    }

    /**
     * @description Returns the Renewal Rate goal indicator for the given user in the current
     *              calendar month. Reads Target_Renewal_Rate__c and Actual_Renewal_Rate__c from
     *              the first matching Goal__c record. If Actual_Renewal_Rate__c is 0 (scheduler
     *              hasn't run yet), falls back to a live calculation against VRNA__Policy__c using
     *              expiration-date and superseding-policy filters. hasGoal is false when no Goal__c
     *              record exists for the month.
     * @param       userId  The Salesforce User Id of the logged-in user.
     * @return      GoalIndicatorDTO with hasGoal, targetRenewalRate, and actualRenewalRate.
     */
    @AuraEnabled(cacheable=true)
    public static GoalIndicatorDTO getRenewalRateIndicator(Id userId) {
        GoalIndicatorDTO result = new GoalIndicatorDTO();
        result.hasGoal = false;
        result.targetRenewalRate = 0;
        result.actualRenewalRate = 0;

        Date today = Date.today();
        Integer year = today.year();
        Integer month = today.month();

        Set<Id> memberIds = RI_GoalSettingController.resolveProducerMemberIds(userId);
        if (memberIds.isEmpty()) {
            return result;
        }

        // Get target renewal rate and agency name from Goal__c
        List<Goal__c> goals = [
            SELECT Target_Renewal_Rate__c, Actual_Renewal_Rate__c, Agency_Member__r.Agency__r.Name, Agency_Member__r.User__c
            FROM Goal__c
            WHERE Agency_Member__c IN :memberIds
              AND CALENDAR_YEAR(Goal_Date__c) = :year
              AND CALENDAR_MONTH(Goal_Date__c) = :month
            LIMIT 1
        ];
        if (goals.isEmpty()) {
            return result;
        }

        result.hasGoal = true;
        result.targetRenewalRate = goals[0].Target_Renewal_Rate__c != null ? goals[0].Target_Renewal_Rate__c : 0;
        result.actualRenewalRate = goals[0].Actual_Renewal_Rate__c != null ? goals[0].Actual_Renewal_Rate__c : 0;

        if (result.actualRenewalRate > 0) {
            return result;
        }

        // Actual not yet populated by scheduler — calculate live from policies at producer level
        String agencyName = goals[0].Agency_Member__r.Agency__r.Name;
        if (String.isBlank(agencyName)) {
            return result;
        }

        // Resolve the user ID for the producer
        Id producerUserId = goals[0].Agency_Member__r.User__c;
        if (producerUserId == null) {
            return result;
        }

        // Count total expiring policies for this producer this month
        AggregateResult[] totalResults = [
            SELECT COUNT(Id) cnt
            FROM VRNA__Policy__c
            WHERE VRNA__Primary_Producer__c = :producerUserId
              AND VRNA__Branch__c = :agencyName
              AND RecordType.Name IN :RENEWAL_RECORD_TYPE_NAMES
              AND VRNA__Status__c IN :RENEWAL_BASE_STATUSES
              AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
              AND CCV_Policy__c = false
              AND CALENDAR_YEAR(VRNA__Expiration_Date__c) = :year
              AND CALENDAR_MONTH(VRNA__Expiration_Date__c) = :month
        ];

        Integer totalExpiring = (!totalResults.isEmpty() && totalResults[0].get('cnt') != null)
            ? (Integer) totalResults[0].get('cnt')
            : 0;

        if (totalExpiring == 0) {
            return result;
        }

        // Count renewed policies for this producer (have a superseding policy in a renewed status)
        AggregateResult[] renewedResults = [
            SELECT COUNT(Id) cnt
            FROM VRNA__Policy__c
            WHERE VRNA__Primary_Producer__c = :producerUserId
              AND VRNA__Branch__c = :agencyName
              AND RecordType.Name IN :RENEWAL_RECORD_TYPE_NAMES
              AND VRNA__Status__c IN :RENEWAL_BASE_STATUSES
              AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
              AND CCV_Policy__c = false
              AND CALENDAR_YEAR(VRNA__Expiration_Date__c) = :year
              AND CALENDAR_MONTH(VRNA__Expiration_Date__c) = :month
              AND VRNA__Superseded_By__c != null
              AND VRNA__Superseded_By__r.VRNA__Status__c IN :RENEWED_SUPERSEDING_STATUSES
        ];

        Integer totalRenewed = (!renewedResults.isEmpty() && renewedResults[0].get('cnt') != null)
            ? (Integer) renewedResults[0].get('cnt')
            : 0;

        result.actualRenewalRate = (Decimal.valueOf(totalRenewed) / Decimal.valueOf(totalExpiring) * 100).setScale(1, RoundingMode.HALF_UP);
        return result;
    }
}
