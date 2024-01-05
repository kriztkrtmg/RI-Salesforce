@isTest
private class RI_GoalSettingHelper_TEST{
    static void setupTestData(){
        // Create a Test User
        Profile p = [SELECT Id
                     FROM Profile
                     WHERE Name = 'Standard User'];
        User u = RI_TestUtility.createUser('firstName', 'lastName', p.Id);
        u.Id = null;
        insert u;

        // Create Agency
        Agency__c agency = RI_TestUtility.createAgency('Agency Test');
        agency.Id = null;
        insert agency;

        // Create Agency Members
        Agency_Member__c agencyMember1 = RI_TestUtility.createAgencyMember(agency.Id, u.Id, 'Agency Manager');
        Agency_Member__c agencyMember2 = RI_TestUtility.createAgencyMember(agency.Id, u.Id, 'Producer');
        agencyMember1.Id = null;
        agencyMember2.Id = null;
        insert agencyMember1;
        insert agencyMember2;

        // Create Partner
        Partner__c partner = new Partner__c(Name = 'Test Partner', OwnerId = u.Id, CreatedDate = Date.today());
        insert partner;

        Id recordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('In_Person_Meeting').getRecordTypeId();

        // Create Task
        Task inPersonMeeting = new Task(OwnerId = u.Id, Subject = 'Meeting', RecordTypeId = recordTypeId, CreatedDate = Date.today());
        insert inPersonMeeting;

        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;

        // Create VRNA Policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, 'Pre-Qualification', false);
        insert policy;
        
        Goal__c goal = new Goal__c(Agency_Member__c = agencyMember2.Id, Target_Premium__c = '50000', Average_Premium__c = '2200', Close_Rate__c = 40, Goal_Date__c = Date.today());
        insert goal;
    }

    @isTest
    static void testGetAllAgencyMembersForUser(){
        setupTestData();
        Id testUserId = [SELECT Id
                         FROM User
                         WHERE Alias = 'standt'
                         LIMIT 1].Id;

        List<Agency_Member__c> members = RI_GoalSettingHelper.getAllAgencyMembersForUser(testUserId);
        System.assertNotEquals(null, members, 'Expected to retrieve agency members for the test user.');
        System.assertEquals(1, members.size(), 'Expected exactly one agency member for the test user.');
    }

    @isTest
    static void testGetProducerGoals(){
        setupTestData();
        Id testUserId = [SELECT Id
                         FROM User
                         WHERE Alias = 'standt'
                         LIMIT 1].Id;

        // Fetch goals using the updated method
        Map<Id, Goal__c> goalsMap = RI_GoalSettingHelper.getProducerGoals(new List<Id>{ testUserId }, Date.today().year(), Date.today().month());

        // Verify that the map contains the expected user ID and goal
        System.assertNotEquals(null, goalsMap, 'Expected to retrieve producer goals for the test user.');
        System.assertEquals(1, goalsMap.keySet().size(), 'Expected only one goal for the test user.');

        Goal__c goal = goalsMap.get(testUserId);
        System.assertNotEquals(null, goal, 'Expected to retrieve goal for the test user.');
    }

    @isTest
    static void testgetNumberOfAccountsByPartners(){
        setupTestData();
        Id testUserId = [SELECT Id
                         FROM User
                         WHERE Alias = 'standt'
                         LIMIT 1].Id;

        Map<Id, Integer> accountWithPartnersCount = RI_GoalSettingHelper.getNumberOfAccountsByPartners(testUserId, Date.today().year(), Date.today().month());

        System.assertNotEquals(null, accountWithPartnersCount.keySet().size(), 'Expected to retrieve the number of partners created for the test user.');
        System.assertEquals(1, accountWithPartnersCount.keySet().size(), 'Expected exactly one partner created for the test user.');
    }

    @isTest
    static void testGetInPersonMeetings(){
        setupTestData();
        Id testUserId = [SELECT Id
                         FROM User
                         WHERE Alias = 'standt'
                         LIMIT 1].Id;

        List<Task> tasks = RI_GoalSettingHelper.getInPersonMeetings(testUserId, Date.today().year(), Date.today().month());
        System.assertNotEquals(null, tasks, 'Expected to retrieve in-person meetings for the test user.');
        System.assertEquals(1, tasks.size(), 'Expected exactly one in-person meeting for the test user.');
    }

    @isTest
    static void testGetTotalPremiumForCurrentMonth(){
        setupTestData();
        Id testUserId = [SELECT Id
                         FROM User
                         WHERE Alias = 'standt'
                         LIMIT 1].Id;

        Decimal premium = RI_GoalSettingHelper.getTotalPremiumForCurrentMonth(testUserId, Date.today().year(), Date.today().month());
        System.assertNotEquals(1200, premium, 'Expected a premium value different from 1200 for the test user.');
    }

}