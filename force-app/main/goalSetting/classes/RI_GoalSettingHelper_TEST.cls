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
        insert agency;

        // Create Agency Members
        Agency_Member__c agencyMember1 = RI_TestUtility.createAgencyMember(agency.Id, u.Id, 'Hive Manager');
        Agency_Member__c agencyMember2 = RI_TestUtility.createAgencyMember(agency.Id, u.Id, 'Producer');
        insert agencyMember1;
        insert agencyMember2;

        // Create Partner
        Partner__c partner = new Partner__c(Name = 'Test Partner', OwnerId = u.Id, CreatedDate = Date.today());
        insert partner;

        Id recordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName().get('IN_PERSON_MEETING').getRecordTypeId();

        // Create Task
        Task inPersonMeeting = new Task(OwnerId = u.Id, Subject = 'Meeting', RecordTypeId = recordTypeId, CreatedDate = Date.today());
        insert inPersonMeeting;

        // Create VRNA Policy
        VRNA__Policy__c policy = new VRNA__Policy__c(OwnerId = u.Id, VRNA__Effective_Date__c = Date.today(), VRNA__Initial_Premium_Amount__c = 1000);
        insert policy;
    }

    @isTest
    static void testGetAllAgencyMembersForUser(){
        setupTestData();

        List<Agency_Member__c> members = RI_GoalSettingHelper.getAllAgencyMembersForUser([SELECT Id
                                                                                          FROM User
                                                                                          WHERE Alias = 'standt'].Id);
        System.assertNotEquals(null, members);
        System.assertEquals(2, members.size());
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
        System.assertNotEquals(null, premium);
        // Add assertions for the expected premium value
    }

}