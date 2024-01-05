@SuppressWarnings('PMD.ExcessiveParameterList')public with sharing class RI_GoalSettingHelper{
  private final static String HIVE_MANAGER = 'Hive Manager';
  private final static String AGENCY_MANAGER = 'Agency Manager';
  private final static String PRODUCER = 'Producer';
  private final static String SUB_PRODUCER = 'Sub Producer';
  @AuraEnabled(cacheable = true)
  public static List<Agency_Member__c> getAllAgencyMembersForUser(Id userId){
    List<Id> agencyIds = new List<Id>();
    List<Agency_Member__c> members = [SELECT Agency__c
                                  FROM Agency_Member__c
                                  WHERE (Agency_Member_Role__c = :HIVE_MANAGER OR Agency_Member_Role__c = :AGENCY_MANAGER) AND User__c = :userId];
    for (Agency_Member__c member : members){
      agencyIds.add(member.Agency__c);
    }
    return [SELECT Id, Name, User__r.Name, User__r.Email, Agency__r.Name
        FROM Agency_Member__c
        WHERE Agency__c IN:agencyIds and (Agency_Member_Role__c = :PRODUCER OR Agency_Member_Role__c = :SUB_PRODUCER)];
  }

  @AuraEnabled(cacheable = true)
  public static Map<Id, Goal__c> getProducerGoals(List<Id> userIds, Integer year, Integer month){
    // Find the Agency_Member__c records for the users
    try{
      List<Agency_Member__c> agents = [SELECT Id, User__c
                                 FROM Agency_Member__c
                                 WHERE User__c IN:userIds AND (Agency_Member_Role__c = :PRODUCER OR Agency_Member_Role__c = :SUB_PRODUCER)
                                 ORDER BY CreatedDate desc];
      List<Id> agentIds = new List<Id>();
      for (Agency_Member__c agencyMember : agents){
        agentIds.add(agencyMember.Id);
      }
      // Fetch the goals for the current year and month for each user
      List<Goal__c> producerGoals = [SELECT Id, Agency_Member__c, Number_of_Visits__c, Number_of_Quotes__c, Target_Premium__c, Goal_Date__c, Total_referral_partners_required__c
                               FROM Goal__c
                               WHERE Agency_Member__c IN:agentIds AND CALENDAR_YEAR(Goal_Date__c) = :year AND CALENDAR_MONTH(Goal_Date__c) = :month];

      // Create a map to hold the results
      Map<Id, Goal__c> goalsMap = new Map<Id, Goal__c>();
      Logger.info(JSON.serialize(producerGoals));
      Logger.saveLog();
      // Populate the map with userIds and their corresponding goals
      for (Agency_Member__c agent : agents){
        for (Goal__c goal : producerGoals){
          if (goal.Agency_Member__c == agent.Id && goalsMap.get(agent.User__c) == null){
            goalsMap.put(agent.User__c, goal);
            break; // Exit the loop once the goal for the user is found
          }
        }
      }
      return goalsMap;
    } catch (Exception e){
      Logger.info(e.getMessage());
      Logger.saveLog();
      return null;
    }
  }

  @AuraEnabled(cacheable = true)
  public static Map<Id, Integer> getNumberOfAccountsByPartners(Id userId, Integer year, Integer month){

    // Query to get partners created during the current year and month for the given user
    List<Partner__c> partners = [SELECT Id
                             FROM Partner__c
                             WHERE OwnerId = :userId AND CALENDAR_YEAR(CreatedDate) = :year AND CALENDAR_MONTH(CreatedDate) = :month];

    // Extract partner Ids from the list
    List<Id> partnerIds = new List<Id>();
    for (Partner__c p : partners){
      partnerIds.add(p.Id);
    }

    // Query to count accounts associated with each partner
    List<AggregateResult> results = [SELECT Partner__c, COUNT(Id)numAccounts
                                 FROM Account
                                 WHERE Partner__c IN:partnerIds AND CALENDAR_YEAR(CreatedDate) = :year AND CALENDAR_MONTH(CreatedDate) = :month
                                 GROUP BY Partner__c ];

    // Populate the map with default counts of 0
    Map<Id, Integer> partnerAccountCounts = new Map<Id, Integer>();
    for (Id partnerId : partnerIds){
      partnerAccountCounts.put(partnerId, 0);  // Default count to 0
    }

    // Update the map with the actual counts if available
    for (AggregateResult result : results){
      partnerAccountCounts.put((Id) result.get('Partner__c'), (Integer) result.get('numAccounts'));
    }

    return partnerAccountCounts;
  }

  @AuraEnabled(cacheable = true)
  public static List<Task> getInPersonMeetings(Id userId, Integer year, Integer month){


    // Query to fetch tasks of type 'IN_PERSON_MEETING' created during the current year and month
    List<Task> inPersonMeetings = [SELECT Status
                               FROM Task
                               WHERE RecordType.DeveloperName = 'IN_PERSON_MEETING' AND OwnerId = :userId AND CALENDAR_YEAR(Visit_Meeting_Date__c) >= :year AND CALENDAR_MONTH(Visit_Meeting_Date__c) >= :month];

    return inPersonMeetings;
  }

  @AuraEnabled(cacheable = true)
  public static Decimal getTotalPremiumForCurrentMonth(Id userId, Integer year, Integer month){

    // Query to calculate the sum of premium for policies with effective_date in the current year and month
    AggregateResult[] results = [SELECT SUM(VRNA__Current_Annual_Premium__c)
                             FROM VRNA__Policy__c 
                             WHERE OwnerId = :userId AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :year AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :month];

    // Retrieve the sum of premium from the aggregate result
    Decimal totalPremium = (Decimal) results[0].get('expr0');
    return totalPremium;
  }

}