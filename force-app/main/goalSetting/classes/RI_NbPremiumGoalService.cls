/**
 * @description Service class for the ri_NbPremiumGoalIndicator LWC. Returns the current
 *              user's NB Bound Premium goal indicator data for the current month, including
 *              target, actual, and calendar helpers (days in month / current day) needed to
 *              render the pace marker on the progress bar.
 *
 *              Works for both Agency Managers (aggregates all producers in managed agencies)
 *              and individual Producers (their own goal only) by delegating member resolution
 *              to RI_GoalSettingController.resolveAllMemberIds().
 *
 *              Target is read from Goal__c records (without sharing — agency-scoped).
 *              Actual bound premium is calculated live from VRNA__Policy__c filtered by the
 *              resolved producer user IDs, ensuring each user sees only the premium for their
 *              own producers rather than all policies accessible via sharing rules.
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
     * @description Inner class that runs with sharing to enforce record-level security on the
     *              policy query. Accepts an explicit set of producer user IDs so the result is
     *              scoped to the same producers used for the target calculation, matching what
     *              the user sees when they apply a producer filter in the Prospects Pipeline.
     */
    private with sharing class PolicyPremiumQuery {
        /**
         * @description Queries live NB bound premium for the given month, filtered to the
         *              supplied producer user IDs. Returns 0 if the set is empty.
         * @param       year             The 4-digit calendar year.
         * @param       month            The calendar month (1-12).
         * @param       producerUserIds  Set of User IDs whose policies should be summed.
         * @return      Decimal — sum of VRNA__Initial_Premium_Amount__c for matching policies.
         */
        public Decimal getLiveBoundPremium(Integer year, Integer month, Set<Id> producerUserIds) {
            if (producerUserIds == null || producerUserIds.isEmpty()) {
                return 0;
            }
            AggregateResult[] policyResults = [
                SELECT SUM(VRNA__Initial_Premium_Amount__c) totalPremium
                FROM VRNA__Policy__c
                WHERE
                    RecordType.DeveloperName IN :RI_GoalSettingDTO.WRITTEN_RECORD_TYPES
                    AND VRNA__Agency_Business_Type__c IN ('New Business', 'Rewrite')
                    AND VRNA__Status__c = 'New'
                    AND VRNA__Package_Type__c IN ('Monoline', 'Package Parent')
                    AND CCV_Policy__c = FALSE
                    AND CreatedBy.Is_Test_User__c = FALSE
                    AND VRNA__Primary_Producer__r.Is_Test_User__c = FALSE
                    AND VRNA__Account_Manager__r.Is_Test_User__c = FALSE
                    AND Customer_Service_Representative__r.Is_Test_User__c = FALSE
                    AND (VRNA__Prior_Expired_Policy__r.VRNA__Status__c != 'Expired'
                    OR VRNA__Prior_Expired_Policy__c = NULL)
                    AND VRNA__Prior_Expired_Policy__r.VRNA__Prior_Expired_Policy__c = NULL
                    AND VRNA__Primary_Producer__c IN :producerUserIds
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
     *              calendar month. Target is read from Goal__c (summed across all resolved members).
     *              Actual bound premium is calculated live from VRNA__Policy__c filtered explicitly
     *              by the resolved producer user IDs so that a producer sees only their own premium
     *              and a manager sees the aggregate for all producers in their agency.
     *
     *              Member resolution uses resolveProducerMemberIds so that:
     *              - Agency Manager → all active producer memberships in managed agencies.
     *              - Producer → the user's own Agency_Member__c IDs only.
     *              This ensures a producer always sees their individual data, not the agency aggregate.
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

        // resolveProducerMemberIds: manager → all producers in managed agencies;
        // producer → only their own member IDs. This scopes both target and actual correctly.
        Set<Id> memberIds = RI_GoalSettingController.resolveProducerMemberIds(userId);
        if (memberIds.isEmpty()) {
            return result;
        }

        // Get target from Goal__c (without sharing — agency-scoped)
        AggregateResult[] aggResults = [
            SELECT SUM(Target_Bound_Premium__c) totalTarget
            FROM Goal__c
            WHERE
                Agency_Member__c IN :memberIds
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

        // Resolve producer user IDs from member IDs for the actual bound premium query
        Set<Id> producerUserIds = new Set<Id>();
        for (Agency_Member__c am : [
            SELECT User__c
            FROM Agency_Member__c
            WHERE Id IN :memberIds AND User__c != NULL
        ]) {
            producerUserIds.add(am.User__c);
        }

        // Get actual bound premium live, scoped to the resolved producers
        result.actualBoundPremium = new PolicyPremiumQuery().getLiveBoundPremium(year, month, producerUserIds);

        return result;
    }
}
