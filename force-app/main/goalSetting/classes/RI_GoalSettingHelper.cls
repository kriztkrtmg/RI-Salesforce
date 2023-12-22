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
                                  WHERE Agency_Member_Role__c = :HIVE_MANAGER OR Agency_Member_Role__c = :AGENCY_MANAGER];
    for (Agency_Member__c member : members){
      agencyIds.add(member.Agency__c);
    }
    return [SELECT Id, Name, User__r.Name, Agency__r.Name
        FROM Agency_Member__c
        WHERE Agency__c IN:agencyIds and (Agency_Member_Role__c = :PRODUCER OR Agency_Member_Role__c = :SUB_PRODUCER)];
  }

  @AuraEnabled(cacheable = true)
  public static Goal__c getProducerGoals(Id userId){
    // Get the current year and month
    Date currentDate = Date.today();
    Integer currentYear = currentDate.year();
    Integer currentMonth = currentDate.month();

    // Find the Agency_Member__c record for the user
    Agency_Member__c agent = [SELECT Id
                          FROM Agency_Member__c
                          WHERE User__c = :userId AND (Agency_Member_Role__c = :PRODUCER OR Agency_Member_Role__c = :SUB_PRODUCER)
                          LIMIT 1];

    // Fetch the goal for the current year and month
    Goal__c producerGoal = [SELECT Id, Number_of_Visits__c, Number_of_Quotes__c, Target_Premium__c, Goal_Date__c, Total_referral_partners_required__c
                        FROM Goal__c
                        WHERE Agency_Member__c = :agent.Id AND CALENDAR_YEAR(Goal_Date__c) = :currentYear AND CALENDAR_MONTH(Goal_Date__c) = :currentMonth
                        LIMIT 1];

    return producerGoal;
  }

  @AuraEnabled(cacheable = true)
  public static Integer getNumberOfPartnersCreated(Id userId){
    // Get the current year and month
    Date currentDate = Date.today();
    Integer currentYear = currentDate.year();
    Integer currentMonth = currentDate.month();

    // Query to count partners created during the current year and month
    Integer partnerCount = [SELECT COUNT()
                        FROM Partner__c                  // Replace with the actual API name of your partner object
                        WHERE OwnerId = :userId AND CALENDAR_YEAR(CreatedDate) = :currentYear AND CALENDAR_MONTH(CreatedDate) = :currentMonth];

    return partnerCount;
  }

  @AuraEnabled(cacheable = true)
  public static List<Task> getInPersonMeetings(Id userId){
    // Get the current year and month
    Date currentDate = Date.today();
    Integer currentYear = currentDate.year();
    Integer currentMonth = currentDate.month();

    // Query to fetch tasks of type 'IN_PERSON_MEETING' created during the current year and month
    List<Task> inPersonMeetings = [SELECT Status
                               FROM Task
                               WHERE RecordType.DeveloperName = 'IN_PERSON_MEETING' AND OwnerId = :userId AND CALENDAR_YEAR(CreatedDate) = :currentYear AND CALENDAR_MONTH(CreatedDate) = :currentMonth];

    return inPersonMeetings;
  }

  @AuraEnabled(cacheable = true)
  public static Decimal getTotalPremiumForCurrentMonth(Id userId){
    // Get the current year and month
    Date currentDate = Date.today();
    Integer currentYear = currentDate.year();
    Integer currentMonth = currentDate.month();

    // Query to calculate the sum of premium for policies with effective_date in the current year and month
    AggregateResult[] results = [SELECT SUM(VRNA__Current_Annual_Premium__c)
                             FROM VRNA__Policy__c 
                             WHERE OwnerId = :userId AND CALENDAR_YEAR(VRNA__Effective_Date__c) = :currentYear AND CALENDAR_MONTH(VRNA__Effective_Date__c) = :currentMonth];

    // Retrieve the sum of premium from the aggregate result
    Decimal totalPremium = (Decimal) results[0].get('expr0');
    return totalPremium;
  }

}