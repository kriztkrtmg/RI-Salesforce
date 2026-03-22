/**
 * @description Service class for the ri_RenewalRateGoalIndicator LWC. Returns the current
 *              user's Renewal Rate goal indicator data for the current month.
 *
 *              Target is read from Goal__c records.
 *              Actual renewal rate is always calculated live from VRNA__Policy__c
 *              expiration and superseding policy data — using the same filter constants
 *              as the scheduler and Renewal Pipeline.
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
     *              calendar month. Reads Target_Renewal_Rate__c from the first matching Goal__c
     *              record. Actual renewal rate is always calculated live from VRNA__Policy__c
     *              at the producer level (renewed policies ÷ expiring policies for the producer).
     *              hasGoal is false when no Goal__c record exists for the month.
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

        // Get all goal records for the month — need all producer/agency combos, not just one
        List<Goal__c> goals = [
            SELECT Target_Renewal_Rate__c, Agency_Member__r.Agency__r.Name, Agency_Member__r.User__c
            FROM Goal__c
            WHERE Agency_Member__c IN :memberIds
              AND CALENDAR_YEAR(Goal_Date__c) = :year
              AND CALENDAR_MONTH(Goal_Date__c) = :month
        ];
        if (goals.isEmpty()) {
            return result;
        }

        result.hasGoal = true;

        // Pick the target from the first record that has one set (agency-wide value)
        for (Goal__c g : goals) {
            if (g.Target_Renewal_Rate__c != null && g.Target_Renewal_Rate__c > 0) {
                result.targetRenewalRate = g.Target_Renewal_Rate__c;
                break;
            }
        }

        // Build a map of agencyName → Set of producer User IDs across all goals
        Map<String, Set<Id>> producersByAgency = new Map<String, Set<Id>>();
        for (Goal__c g : goals) {
            String agencyName = g.Agency_Member__r.Agency__r.Name;
            Id producerUserId = g.Agency_Member__r.User__c;
            if (String.isBlank(agencyName) || producerUserId == null) {
                continue;
            }
            if (!producersByAgency.containsKey(agencyName)) {
                producersByAgency.put(agencyName, new Set<Id>());
            }
            producersByAgency.get(agencyName).add(producerUserId);
        }

        if (producersByAgency.isEmpty()) {
            return result;
        }

        // Sum expiring and renewed across all agencies and their producers
        Integer totalExpiring = 0;
        Integer totalRenewed = 0;

        for (String agencyName : producersByAgency.keySet()) {
            Set<Id> producerUserIds = producersByAgency.get(agencyName);

            AggregateResult[] expResults = [
                SELECT COUNT(Id) cnt
                FROM VRNA__Policy__c
                WHERE VRNA__Primary_Producer__c IN :producerUserIds
                  AND VRNA__Branch__c = :agencyName
                  AND RecordType.Name IN :RENEWAL_RECORD_TYPE_NAMES
                  AND VRNA__Status__c IN :RENEWAL_BASE_STATUSES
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
                WHERE VRNA__Primary_Producer__c IN :producerUserIds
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
            if (!renResults.isEmpty() && renResults[0].get('cnt') != null) {
                totalRenewed += (Integer) renResults[0].get('cnt');
            }
        }

        if (totalExpiring == 0) {
            return result;
        }

        result.actualRenewalRate = (Decimal.valueOf(totalRenewed) / Decimal.valueOf(totalExpiring) * 100).setScale(1, RoundingMode.HALF_UP);
        return result;
    }
}
