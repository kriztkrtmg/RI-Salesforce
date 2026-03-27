@isTest
private class RI_GoalSettingHelper_TEST {
    static void setupTestData() {
        // Create a Test User
        Profile p = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Standard User'
        ];
        User u = RI_TestUtility.createUser('firstName', 'lastName', p.Id);
        u.Id = null;
        insert u;
        // Create Agency
        Agency__c agency = RI_TestUtility.createAgency('Agency Test');
        agency.Id = null;
        insert agency;
        // Create Agency Members
        Agency_Member__c agencyMember1 = RI_TestUtility.createAgencyMember(agency.Id, u.Id, 'Agency Manager');
        agencyMember1.Id = null;
        insert agencyMember1;
        // Create Partner
        Partner__c partner = new Partner__c(
            Name = 'Test Partner',
            OwnerId = u.Id,
            CreatedDate = Datetime.now().addMinutes(-1)
        );
        insert partner;
        Id recordTypeId = Schema.SObjectType.Task.getRecordTypeInfosByDeveloperName()
            .get('In_Person_Meeting')
            .getRecordTypeId();
        // Create Task
        Task inPersonMeeting = new Task(
            OwnerId = u.Id,
            Subject = 'Meeting',
            RecordTypeId = recordTypeId,
            Visit_Meeting_Date__c = Date.today()
        );
        insert inPersonMeeting;
        Account account = RI_TestUtility.createAccount('Test Account');
        insert account;
        // Create VRNA Policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, '', false);
        insert policy;

        List<Goal__c> goalsToInsert = new List<Goal__c>();

        Goal__c goal2 = new Goal__c(
            Agency_Member__c = agencyMember1.Id,
            Target_Premium__c = '50000',
            Average_Premium__c = '2200',
            Close_Rate__c = 40,
            Goal_Date__c = Date.today()
        );
        goalsToInsert.add(goal2);
        insert goalsToInsert;
    }
    @isTest
    static void testGetAllAgencyMembersForUser() {
        setupTestData();
        Id testUserId = [
            SELECT Id
            FROM User
            WHERE Alias = 'standt'
            LIMIT 1
        ]
        .Id;
        List<Agency_Member__c> members = RI_GoalSettingHelper.getAllAgencyMembersForUser(testUserId);
        System.assertNotEquals(null, members, 'Expected to retrieve agency members for the test user.');
        System.assertEquals(1, members.size(), 'Expected exactly two agency member for the test user.');
    }
    @isTest
    static void testGetProducerGoals() {
        setupTestData();
        Id testUserId = [
            SELECT Id
            FROM User
            WHERE Alias = 'standt'
            LIMIT 1
        ]
        .Id;
        Goal__c goal = RI_GoalSettingHelper.getProducerGoals(testUserId, Date.today().year(), Date.today().month());
        System.assertNotEquals(null, goal, 'Expected to retrieve producer goals for the test user.');
    }
    @isTest
    static void testgetNumberOfAccountsByPartners() {
        setupTestData();
        Id testUserId = [
            SELECT Id
            FROM User
            WHERE Alias = 'standt'
            LIMIT 1
        ]
        .Id;
        Map<Id, Integer> accountWithPartnersCount = RI_GoalSettingHelper.getNumberOfAccountsByPartners(
            testUserId,
            Date.today().year(),
            Date.today().month()
        );
        System.assertNotEquals(
            null,
            accountWithPartnersCount.keySet().size(),
            'Expected to retrieve the number of partners created for the test user.'
        );
        System.assertEquals(
            1,
            accountWithPartnersCount.keySet().size(),
            'Expected exactly one partner created for the test user.'
        );
    }
    @isTest
    static void testGetInPersonMeetings() {
        setupTestData();
        Id testUserId = [
            SELECT Id
            FROM User
            WHERE Alias = 'standt'
            LIMIT 1
        ]
        .Id;
        List<Task> tasks = RI_GoalSettingHelper.getInPersonMeetings(
            testUserId,
            Date.today().year(),
            Date.today().month()
        );
        System.assertNotEquals(null, tasks, 'Expected to retrieve in-person meetings for the test user.');
        System.assertEquals(1, tasks.size(), 'Expected exactly one in-person meeting for the test user.');
    }
    @isTest
    static void testGetTotalPremiumForCurrentMonth() {
        setupTestData();
        Id testUserId = [
            SELECT Id
            FROM User
            WHERE Alias = 'standt'
            LIMIT 1
        ]
        .Id;
        Map<String, Decimal> premium = RI_GoalSettingHelper.getTotalPremiumForCurrentMonth(
            testUserId,
            Date.today().year(),
            Date.today().month()
        );
        System.assertNotEquals(
            1200,
            premium.get(RI_GoalSettingHelper.TOTAL_PREMIUM),
            'Expected a premium value different from 1200 for the test user.'
        );
    }
}
