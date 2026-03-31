@SuppressWarnings('PMD.CognitiveComplexity')
public class RI_GoalUpdateScheduler implements Database.Batchable<sObject>, Schedulable {
    public Database.QueryLocator start(Database.BatchableContext batchableContext) {
        Date today = System.today();

        String query = 'SELECT ' + getFields() + ' FROM Goal__c WHERE CreatedDate = THIS_MONTH';

        return Database.getQueryLocator(query);
    }

    private Set<Id> agencyMemberIds = new Set<Id>();
    private Set<Id> userIds = new Set<Id>();
    private Map<Id, Agency_Member__c> agencyMemberMap = new Map<Id, Agency_Member__c>();
    Map<Id, Integer> policyCountMap = new Map<Id, Integer>();
    Map<Id, Integer> inPersonMeetingTaskCountsMap = new Map<Id, Integer>();
    Map<Id, Double> policyPremiumAmountMap = new Map<Id, Double>();
    Map<Id, Integer> partnerCountMap = new Map<Id, Integer>();
    private List<Goal__c> goalsToUpdate = new List<Goal__c>();

    public void execute(Database.BatchableContext batchableContext, List<Goal__c> goals) {
        // Clear instance state to ensure each chunk is self-contained
        agencyMemberIds.clear();
        userIds.clear();
        agencyMemberMap.clear();
        policyCountMap.clear();
        inPersonMeetingTaskCountsMap.clear();
        policyPremiumAmountMap.clear();
        partnerCountMap.clear();
        goalsToUpdate.clear();

        extractUserIdsFromGoals(goals);
        aggregatePolicyCounts();
        aggregatePremiumAmounts();
        countPartners();
        countInPersonMeetingTasks();
        updateGoals(goals);
    }

    private void extractUserIdsFromGoals(List<Goal__c> goals) {
        for (Goal__c goal : goals) {
            agencyMemberIds.add(goal.Agency_Member__c);
        }

        agencyMemberMap = new Map<Id, Agency_Member__c>(
            [SELECT Id, User__c FROM Agency_Member__c WHERE Id IN :agencyMemberIds]
        );

        for (Agency_Member__c agencyMember : agencyMemberMap.values()) {
            if (agencyMember.User__c != null) {
                userIds.add(agencyMember.User__c);
            }
        }
    }

    private void aggregatePolicyCounts() {
        List<AggregateResult> policyAggregateResults = [
            SELECT OwnerId, COUNT(Id) policyCount
            FROM VRNA__Policy__c
            WHERE OwnerId IN :userIds AND CreatedDate = THIS_MONTH
            GROUP BY OwnerId
        ];

        for (AggregateResult aggregateResult : policyAggregateResults) {
            policyCountMap.put((Id) aggregateResult.get('OwnerId'), (Integer) aggregateResult.get('policyCount'));
        }
    }

    private void aggregatePremiumAmounts() {
        List<AggregateResult> policyAggregateResults = [
            SELECT OwnerId, SUM(VRNA__Initial_Premium_Amount__c) sumAmount
            FROM VRNA__Policy__c
            WHERE OwnerId IN :userIds AND VRNA__Effective_Date__c = THIS_MONTH
            GROUP BY OwnerId
        ];

        for (AggregateResult aggregateResult : policyAggregateResults) {
            policyPremiumAmountMap.put((Id) aggregateResult.get('OwnerId'), (Double) aggregateResult.get('sumAmount'));
        }
    }

    private void countPartners() {
        List<AggregateResult> partnerAggregateResults = [
            SELECT OwnerId, COUNT(Id) partnerCount
            FROM Partner__c
            WHERE OwnerId IN :userIds AND CreatedDate = THIS_MONTH
            GROUP BY OwnerId
        ];

        for (AggregateResult aggregateResult : partnerAggregateResults) {
            partnerCountMap.put((Id) aggregateResult.get('OwnerId'), (Integer) aggregateResult.get('partnerCount'));
        }
    }

    private void countInPersonMeetingTasks() {
        List<AggregateResult> taskAggregateResults = [
            SELECT OwnerId, COUNT(Id) numTasks
            FROM Task
            WHERE
                RecordType.DeveloperName = 'In_Person_Meeting'
                AND Visit_Meeting_Date__c = THIS_MONTH
                AND OwnerId IN :userIds
                AND Status = 'Completed'
            GROUP BY OwnerId
        ];

        for (AggregateResult aggregateResult : taskAggregateResults) {
            inPersonMeetingTaskCountsMap.put(
                (Id) aggregateResult.get('OwnerId'),
                (Integer) aggregateResult.get('numTasks')
            );
        }
    }

    private void updateGoals(List<Goal__c> goals) {
        for (Goal__c goal : goals) {
            boolean hasGoalChanged = false;
            if (agencyMemberMap.containsKey(goal.Agency_Member__c)) {
                Agency_Member__c agencyMember = agencyMemberMap.get(goal.Agency_Member__c);

                if (
                    policyCountMap.containsKey(agencyMember.User__c) &&
                    goal.Acquired_Number_of_Opportunities__c != policyCountMap.get(agencyMember.User__c)
                ) {
                    goal.Acquired_Number_of_Opportunities__c = policyCountMap.get(agencyMember.User__c);
                    hasGoalChanged = true;
                }

                if (
                    policyPremiumAmountMap.containsKey(agencyMember.User__c) &&
                    goal.Accumulated_Sum_Of_Premium__c != policyPremiumAmountMap.get(agencyMember.User__c)
                ) {
                    goal.Accumulated_Sum_Of_Premium__c = policyPremiumAmountMap.get(agencyMember.User__c);
                    hasGoalChanged = true;
                }

                if (
                    partnerCountMap.containsKey(agencyMember.User__c) &&
                    goal.Acquired_Number_Of_Partners__c != partnerCountMap.get(agencyMember.User__c)
                ) {
                    goal.Acquired_Number_Of_Partners__c = partnerCountMap.get(agencyMember.User__c);
                    hasGoalChanged = true;
                }

                if (
                    inPersonMeetingTaskCountsMap.containsKey(agencyMember.User__c) &&
                    goal.Completed_Number_of_Visits__c != inPersonMeetingTaskCountsMap.get(agencyMember.User__c)
                ) {
                    goal.Completed_Number_of_Visits__c = inPersonMeetingTaskCountsMap.get(agencyMember.User__c);
                    hasGoalChanged = true;
                }
                if (hasGoalChanged) {
                    goalsToUpdate.add(goal);
                }
            }
        }
        if (!goalsToUpdate.isEmpty()) {
            List<Database.SaveResult> updateResults = Database.update(goalsToUpdate, false);
            Logger.info('RI_GoalUpdateScheduler Batch');
            Logger.info(JSON.serialize(updateResults));
            Logger.saveLog();
        }
    }

    public void finish(Database.BatchableContext batchableContext) {
        Logger.info('RI_GoalUpdateScheduler Batch completed');
        Logger.saveLog();
    }

    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }

    private String getFields() {
        return 'Id, Agency_Member__c, Accumulated_Sum_Of_Premium__c, Acquired_Number_Of_Partners__c, Completed_Number_of_Visits__c, Acquired_Number_of_Opportunities__c';
    }
}
