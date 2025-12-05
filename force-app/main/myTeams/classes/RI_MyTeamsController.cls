public with sharing class RI_MyTeamsController {
    // Role Constants
    private static final String HIVE_MANAGER = 'Hive Manager';
    private static final String AGENCY_MANAGER = 'Agency Manager';
    private static final String ACCOUNT_MANAGER = 'Account Manager';
    private static final String PRODUCER = 'Producer';
    private static final String CSR = 'CSR';
    private static final String SUB_PRODUCER = 'Subproducer';

    // Wrapper class to return both members and manager status
    public class TeamMembersResult {
        @AuraEnabled
        public List<Agency_Member__c> members;
        @AuraEnabled
        public Boolean isManager;
        @AuraEnabled
        public Map<Id, Goal__c> memberGoalsMap;

        public TeamMembersResult(List<Agency_Member__c> members, Boolean isManager, Map<Id, Goal__c> memberGoalsMap) {
            this.members = members;
            this.isManager = isManager;
            this.memberGoalsMap = memberGoalsMap;
        }
    }

    @AuraEnabled
    public static TeamMembersResult getTeamMembersForUser(Id userId) {
        Boolean isManager = false;
        Set<Id> agencyIds = new Set<Id>();

        // Query 1: Check if user is a Hive Manager or Agency Manager
        List<Agency_Member__c> managerRecords = [
            SELECT Agency__c
            FROM Agency_Member__c
            WHERE
                (Agency_Member_Role__c = :HIVE_MANAGER
                OR Agency_Member_Role__c = :AGENCY_MANAGER)
                AND User__c = :userId
        ];

        if (!managerRecords.isEmpty()) {
            isManager = true;
            for (Agency_Member__c manager : managerRecords) {
                agencyIds.add(manager.Agency__c);
            }
        } else {
            // User is NOT a manager - find their agency membership
            List<Agency_Member__c> userMembership = [
                SELECT Agency__c
                FROM Agency_Member__c
                WHERE User__c = :userId
                LIMIT 1
            ];
            if (!userMembership.isEmpty()) {
                agencyIds.add(userMembership[0].Agency__c);
            }
        }

        // Query 2: Get all team members from the agency/agencies
        List<Agency_Member__c> members = new List<Agency_Member__c>();
        Set<Id> memberIds = new Set<Id>();

        if (!agencyIds.isEmpty()) {
            members = [
                SELECT Id, Name, User__r.Name, User__r.Email, Agency__r.Name, Agency_Member_Role__c, Active_Status__c
                FROM Agency_Member__c
                WHERE
                    Agency__c IN :agencyIds
                    AND Agency_Member_Role__c IN (:PRODUCER, :SUB_PRODUCER, :ACCOUNT_MANAGER, :AGENCY_MANAGER, :CSR)
            ];

            for (Agency_Member__c member : members) {
                memberIds.add(member.Id);
            }
        }

        // Query 3: Get Goals for current month/year for all members
        Map<Id, Goal__c> memberGoalsMap = new Map<Id, Goal__c>();
        if (!memberIds.isEmpty()) {
            String currentYear = String.valueOf(Date.today().year());
            String currentMonth = String.valueOf(Date.today().month());

            List<Goal__c> goals = [
                SELECT
                    Id,
                    Agency_Member__c,
                    Target_Premium__c,
                    Goal_Month__c,
                    Goal_Year__c,
                    Acquired_Number_Of_Partners__c,
                    Accumulated_Sum_Of_Premium__c
                FROM Goal__c
                WHERE Agency_Member__c IN :memberIds AND Goal_Year__c = :currentYear AND Goal_Month__c = :currentMonth
            ];

            for (Goal__c goal : goals) {
                memberGoalsMap.put(goal.Agency_Member__c, goal);
            }
        }

        return new TeamMembersResult(members, isManager, memberGoalsMap);
    }

    @AuraEnabled
    public static void goalAction(List<Map<String, Object>> goalRequests, String methodMode) {
        if (methodMode == 'setgoal') {
            saveGoals(goalRequests);
        } else if (methodMode == 'editgoal') {
            updateGoals(goalRequests);
        } else if (methodMode == 'deletegoal') {
            deleteGoals(goalRequests);
        }
    }

    private static void saveGoals(List<Map<String, Object>> goalRequests) {
        List<Goal__c> goalsToInsert = new List<Goal__c>();
        List<Goal__c> goalsToUpdate = new List<Goal__c>();

        String currentYear = String.valueOf(Date.today().year());
        String currentMonth = String.valueOf(Date.today().month());

        for (Map<String, Object> req : goalRequests) {
            String agencyMemberId = (String) req.get('agencyMemberId');
            String goalId = (String) req.get('goalId');
            String targetPremium = (String) req.get('targetPremium');
            Boolean hasGoal = (Boolean) req.get('hasGoal');

            if (hasGoal == true && String.isNotBlank(goalId)) {
                // UPDATE existing goal
                Goal__c existingGoal = new Goal__c(Id = goalId, Target_Premium__c = targetPremium);
                goalsToUpdate.add(existingGoal);
            } else {
                // CREATE new goal
                Goal__c newGoal = new Goal__c(
                    Agency_Member__c = agencyMemberId,
                    Target_Premium__c = targetPremium,
                    Goal_Year__c = currentYear,
                    Goal_Month__c = currentMonth
                );
                goalsToInsert.add(newGoal);
            }
        }

        if (!goalsToInsert.isEmpty()) {
            insert goalsToInsert;
        }

        if (!goalsToUpdate.isEmpty()) {
            update goalsToUpdate;
        }
    }

    private static void updateGoals(List<Map<String, Object>> goalRequests) {
        List<Goal__c> goalsToUpdate = new List<Goal__c>();
        for (Map<String, Object> req : goalRequests) {
            String goalId = (String) req.get('goalId');
            String targetPremium = (String) req.get('targetPremium');
            Boolean hasGoal = (Boolean) req.get('hasGoal');

            if (hasGoal == true && String.isNotBlank(goalId)) {
                // UPDATE existing goal
                Goal__c existingGoal = new Goal__c(Id = goalId, Target_Premium__c = targetPremium);
                goalsToUpdate.add(existingGoal);
            }
        }
        if (!goalsToUpdate.isEmpty()) {
            update goalsToUpdate;
        }
    }

    private static void deleteGoals(List<Map<String, Object>> goalRequests) {
        List<Goal__c> goalsToDelete = new List<Goal__c>();
        for (Map<String, Object> req : goalRequests) {
            String goalId = (String) req.get('goalId');
            Boolean hasGoal = (Boolean) req.get('hasGoal');
            if (hasGoal == true && String.isNotBlank(goalId)) {
                goalsToDelete.add(new Goal__c(Id = goalId));
            }
        }
        if (!goalsToDelete.isEmpty()) {
            delete goalsToDelete;
        }
    }
}
