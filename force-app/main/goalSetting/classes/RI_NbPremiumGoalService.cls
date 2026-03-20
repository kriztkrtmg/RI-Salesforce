/**
 * @description Service class for the ri_NbPremiumGoalIndicator LWC. Returns the current
 *              user's NB Bound Premium goal indicator data for the current month, including
 *              target, actual, and calendar helpers (days in month / current day) needed to
 *              render the pace marker on the progress bar.
 *
 *              Works for both Agency Managers (aggregates all producers in managed agencies)
 *              and individual Producers (their own goal only) by delegating member resolution
 *              to RI_GoalSettingController.resolveProducerMemberIds().
 *
 *              Reads from Goal__c actuals pre-calculated by RI_GoalActualsScheduler; no live
 *              policy queries are performed here.
 *
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
public without sharing class RI_NbPremiumGoalService {
    public class GoalIndicatorDTO {
        @AuraEnabled
        public Boolean hasGoal;
        @AuraEnabled
        public Decimal targetBoundPremium;
        @AuraEnabled
        public Decimal actualBoundPremium;
        @AuraEnabled
        public Integer daysInMonth;
        @AuraEnabled
        public Integer currentDayOfMonth;
    }

    /**
     * @description Returns the NB Bound Premium goal indicator for the given user in the current
     *              calendar month. Sums Target_Bound_Premium__c and Actual_Bound_Premium__c across
     *              all relevant producer Goal__c records. hasGoal is false (and the widget hides
     *              itself) when no goal with a positive target exists for the month.
     * @param       userId  The Salesforce User Id of the logged-in user.
     * @return      GoalIndicatorDTO with hasGoal, targetBoundPremium, actualBoundPremium,
     *              daysInMonth, and currentDayOfMonth.
     */
    @AuraEnabled(cacheable=true)
    public static GoalIndicatorDTO getGoalIndicator(Id userId) {
        GoalIndicatorDTO result = new GoalIndicatorDTO();
        result.hasGoal = false;
        result.targetBoundPremium = 0;
        result.actualBoundPremium = 0;

        Date today = Date.today();
        Integer year = today.year();
        Integer month = today.month();
        result.daysInMonth = RI_GoalSettingDTO.getDaysInMonth(year, month);
        result.currentDayOfMonth = today.day();

        Set<Id> memberIds = RI_GoalSettingController.resolveProducerMemberIds(userId);
        if (memberIds.isEmpty()) {
            return result;
        }

        AggregateResult[] aggResults = [
            SELECT SUM(Target_Bound_Premium__c) totalTarget, SUM(Actual_Bound_Premium__c) totalActual
            FROM Goal__c
            WHERE Agency_Member__c IN :memberIds
              AND CALENDAR_YEAR(Goal_Date__c) = :year
              AND CALENDAR_MONTH(Goal_Date__c) = :month
        ];

        if (!aggResults.isEmpty()) {
            Decimal totalTarget = (Decimal) aggResults[0].get('totalTarget');
            if (totalTarget != null && totalTarget > 0) {
                result.hasGoal = true;
                result.targetBoundPremium = totalTarget;
                Decimal totalActual = (Decimal) aggResults[0].get('totalActual');
                result.actualBoundPremium = totalActual != null ? totalActual : 0;
            }
        }

        return result;
    }
}
