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

        List<Agency_Member__c> members = RI_GoalSettingHelper.getAllAgencyMembersForUser([SELECT Id
                                                                                          FROM User
                                                                                          WHERE Alias = 'standt'].Id);
        System.assertNotEquals(null, members);
        System.assertEquals(1, members.size());
    }

    @isTest
    static void testGetProducerGoals(){
        setupTestData();

        Goal__c goal = RI_GoalSettingHelper.getProducerGoals([SELECT Id
                                                              FROM User
                                                              WHERE Alias = 'standt'].Id, Date.today().year(), Date.today().month());
        System.assertNotEquals(null, goal);
        // Add assertions for goal fields based on expected values
    }

    @isTest
    static void testGetNumberOfPartnersCreated(){
        setupTestData();

        Integer count = RI_GoalSettingHelper.getNumberOfPartnersCreated([SELECT Id
                                                                         FROM User
                                                                         WHERE Alias = 'standt'].Id, Date.today().year(), Date.today().month());
        System.assertNotEquals(null, count);
        System.assertEquals(1, count);
    }

    @isTest
    static void testGetInPersonMeetings(){
        setupTestData();

        List<Task> tasks = RI_GoalSettingHelper.getInPersonMeetings([SELECT Id
                                                                     FROM User
                                                                     WHERE Alias = 'standt'].Id, Date.today().year(), Date.today().month());
        System.assertNotEquals(null, tasks);
        System.assertEquals(1, tasks.size());
    }

    @isTest
    static void testGetTotalPremiumForCurrentMonth(){
        setupTestData();

        Decimal premium = RI_GoalSettingHelper.getTotalPremiumForCurrentMonth([SELECT Id
                                                                               FROM User
                                                                               WHERE Alias = 'standt'].Id, Date.today().year(), Date.today().month());
        System.assertNotEquals(1200, premium);
        // Add assertions for the expected premium value
    }

}