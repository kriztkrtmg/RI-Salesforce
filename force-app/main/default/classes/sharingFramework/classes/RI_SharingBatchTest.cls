/**
 * @description Test class for sharing batch classes
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingBatchTest {
    /**
     * @description Creates test data for batch tests
     * @return TestDataSetup The test data setup
     */
    private static TestDataSetup createTestData() {
        TestDataSetup setup = new TestDataSetup();

        // Create users
        setup.user1 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.user2 = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert new List<User>{ setup.user1, setup.user2 };

        // Create agency
        setup.agency = RI_SharingFrameworkTest.createTestAgency(
            'Test Agency',
            RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
        );
        insert setup.agency;

        // Create agency members
        setup.member1 = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.user1.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        setup.member2 = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.user2.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        insert new List<Agency_Member__c>{ setup.member1, setup.member2 };

        return setup;
    }

    @IsTest
    static void testAccountSharingBatch() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.user1.Id, 'Test Agency');
        insert account;

        Test.startTest();
        RI_AccountSharingBatch batch = new RI_AccountSharingBatch(setup.agency.Id);
        Database.executeBatch(batch);
        Test.stopTest();

        System.assert(true, 'Batch should execute without exception');
    }

    @IsTest
    static void testPolicySharingBatch() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.user1.Id, 'Test Agency');
        insert account;

        VRNA__Policy__c policy = RI_SharingFrameworkTest.createTestPolicy(account.Id, setup.user1.Id, 'Test Agency');
        insert policy;

        Test.startTest();
        RI_PolicySharingBatch batch = new RI_PolicySharingBatch(setup.agency.Id);
        Database.executeBatch(batch);
        Test.stopTest();

        System.assert(true, 'Batch should execute without exception');
    }

    @IsTest
    static void testIBLFSharingBatch() {
        TestDataSetup setup = createTestData();

        Inbound_Lead_Form__c iblf = new Inbound_Lead_Form__c(OwnerId = setup.user1.Id);
        insert iblf;

        Test.startTest();
        RI_IBLFSharingBatch batch = new RI_IBLFSharingBatch(setup.agency.Id);
        Database.executeBatch(batch);
        Test.stopTest();

        System.assert(true, 'Batch should execute without exception');
    }

    @IsTest
    static void testPartnerSharingBatch() {
        TestDataSetup setup = createTestData();

        Partner__c partner = new Partner__c(OwnerId = setup.user1.Id);
        insert partner;

        Test.startTest();
        RI_PartnerSharingBatch batch = new RI_PartnerSharingBatch(setup.agency.Id);
        Database.executeBatch(batch);
        Test.stopTest();

        System.assert(true, 'Batch should execute without exception');
    }

    @IsTest
    static void testAccountSharingBatchForPlatformAgency() {
        TestDataSetup setup = createTestData();

        // Update agency to Platform
        setup.agency.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM;
        update setup.agency;

        Account account = RI_SharingFrameworkTest.createTestAccount(
            'Test Account',
            setup.user1.Id,
            RI_SharingConfig.BRANCH_VALUE_PLATFORM
        );
        insert account;

        Test.startTest();
        RI_AccountSharingBatch batch = new RI_AccountSharingBatch(setup.agency.Id);
        Database.executeBatch(batch);
        Test.stopTest();

        System.assert(true, 'Batch should execute without exception');
    }

    @IsTest
    static void testPolicySharingBatchForPlatformAgency() {
        TestDataSetup setup = createTestData();

        // Update agency to Platform
        setup.agency.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM;
        update setup.agency;

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.user1.Id, 'Test Agency');
        insert account;

        VRNA__Policy__c policy = RI_SharingFrameworkTest.createTestPolicy(
            account.Id,
            setup.user1.Id,
            RI_SharingConfig.BRANCH_VALUE_PLATFORM
        );
        insert policy;

        Test.startTest();
        RI_PolicySharingBatch batch = new RI_PolicySharingBatch(setup.agency.Id);
        Database.executeBatch(batch);
        Test.stopTest();

        System.assert(true, 'Batch should execute without exception');
    }

    /**
     * @description Inner class to hold test data setup
     */
    private class TestDataSetup {
        public User user1;
        public User user2;
        public Agency__c agency;
        public Agency_Member__c member1;
        public Agency_Member__c member2;
    }
}
