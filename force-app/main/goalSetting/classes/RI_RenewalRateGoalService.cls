/**
 * @description Service class for the ri_RenewalRateGoalIndicator LWC. Returns the current
 *              user's Renewal Rate goal indicator data for the current month.
 *
 *              Only provides hasGoal and targetRenewalRate — actual renewal rate is
 *              calculated in the LWC directly from the pipeline's counter data
 *              (renewedCount / expiringCount) so it always matches what the user sees.
 *
 *              Works for both Agency Managers and Producers via
 *              RI_GoalSettingController.resolveProducerMemberIds().
 *
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
public without sharing class RI_RenewalRateGoalService {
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
     *              record. Actual renewal rate is computed in the LWC from pipeline counter data.
     *              hasGoal is false when no Goal__c record exists for the month.
     * @param       userId  The Salesforce User Id of the logged-in user.
     * @return      GoalIndicatorDTO with hasGoal, targetRenewalRate, and actualRenewalRate (0).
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

        List<Goal__c> goals = [
            SELECT Target_Renewal_Rate__c
            FROM Goal__c
            WHERE Agency_Member__c IN :memberIds
              AND CALENDAR_YEAR(Goal_Date__c) = :year
              AND CALENDAR_MONTH(Goal_Date__c) = :month
        ];
        if (goals.isEmpty()) {
            return result;
        }

        result.hasGoal = true;

        for (Goal__c g : goals) {
            if (g.Target_Renewal_Rate__c != null && g.Target_Renewal_Rate__c > 0) {
                result.targetRenewalRate = g.Target_Renewal_Rate__c;
                break;
            }
        }

        return result;
    }
}
