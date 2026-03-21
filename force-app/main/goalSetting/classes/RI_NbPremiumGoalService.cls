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
 *              Target is read from Goal__c records (without sharing — agency-scoped).
 *              Actual bound premium is calculated live from VRNA__Policy__c using the same
 *              filters and sharing context as the Policy Pipeline counter bar, ensuring
 *              the goal indicator and Prospects pipeline show identical actual amounts.
 *
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
public without sharing class RI_NbPremiumGoalService {
    /**
     * @description DTO returned by getGoalIndicator containing target, actual, and calendar data.
     */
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
     * @description Inner class that runs with sharing to match the Policy Pipeline's
     *              RI_PolicyPipelineQueryService (with sharing) behavior. Ensures the
     *              actual bound premium matches what the user sees in the Prospects counter.
     */
    private with sharing class PolicyPremiumQuery {
        /**
         * @description Queries live NB bound premium for the given month using with sharing context.
         */
        public Decimal getLiveBoundPremium(Integer year, Integer month) {
            AggregateResult[] policyResults = [
                SELECT SUM(VRNA__Initial_Premium_Amount__c) totalPremium
                FROM VRNA__Policy__c
                WHERE RecordType.DeveloperName IN :RI_GoalSettingDTO.WRITTEN_RECORD_TYPES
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
                  AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :year
                  AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :month
            ];

            if (!policyResults.isEmpty()) {
                Decimal total = (Decimal) policyResults[0].get('totalPremium');
                return total != null ? total : 0;
            }
            return 0;
        }
    }

    /**
     * @description Returns the NB Bound Premium goal indicator for the given user in the current
     *              calendar month. Target is read from Goal__c. Actual bound premium is calculated
     *              live from VRNA__Policy__c using the same query and sharing context as the
     *              Policy Pipeline counter bar — no producer/agency filter, with sharing applied.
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

        // Get target from Goal__c (without sharing — agency-scoped)
        AggregateResult[] aggResults = [
            SELECT SUM(Target_Bound_Premium__c) totalTarget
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
            }
        }

        if (!result.hasGoal) {
            return result;
        }

        // Get actual bound premium live (with sharing — matches Policy Pipeline counter)
        result.actualBoundPremium = new PolicyPremiumQuery().getLiveBoundPremium(year, month);

        return result;
    }
}
