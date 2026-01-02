/**
 * @description Test class for RI_PlatformOrHiveSharingStrategy
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_PlatformOrHiveSharingStrategyTest {
    /**
     * @description Creates test data for platform/hive strategy tests
     * @return TestDataSetup The test data setup
     */
    private static TestDataSetup createTestData() {
        TestDataSetup setup = new TestDataSetup();

        // Create users
        setup.owner = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.manager1 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.manager2 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.producer = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.subProducer = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert new List<User>{ setup.owner, setup.manager1, setup.manager2, setup.producer, setup.subProducer };

        // Create agency
        setup.agency = RI_SharingFrameworkTest.createTestAgency(
            'Test Platform Agency',
            RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
        );
        insert setup.agency;

        // Create agency members
        setup.ownerMember = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.owner.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        setup.manager1Member = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.manager1.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_AGENCY_MANAGER
        );
        setup.manager2Member = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.manager2.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_ACCOUNT_MANAGER
        );
        setup.producerMember = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.producer.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        setup.subProducerMember = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.subProducer.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
        );
        setup.subProducerMember.Primary_Producer__c = setup.producer.Id;
        insert new List<Agency_Member__c>{
            setup.ownerMember,
            setup.manager1Member,
            setup.manager2Member,
            setup.producerMember,
            setup.subProducerMember
        };

        return setup;
    }

    /**
     * @description Creates a sharing context for testing
     * @param setup The test data setup
     * @param record The record to share
     * @param ownerId The owner ID
     * @param branchFieldName The branch field name (can be null)
     * @return RI_SharingContext The sharing context
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static RI_SharingContext createSharingContext(
        TestDataSetup setup,
        SObject record,
        Id ownerId,
        String branchFieldName
    ) {
        RI_SharingContext context = new RI_SharingContext();
        context.records = new List<SObject>{ record };
        context.branchFieldName = branchFieldName;
        context.agencyMemberAgencyMap = new Map<Id, Set<Id>>{ ownerId => new Set<Id>{ setup.agency.Id } };
        context.agencyInfoMap = new Map<Id, Agency__c>{ setup.agency.Id => setup.agency };
        context.agencyWiseWrapper = new Map<Id, RI_SharingUtility.AMSharingMapsWrapper>{
            setup.agency.Id => getSharingMapsWrapper(setup.agency.Id)
        };
        return context;
    }

    /**
     * @description Gets the sharing maps wrapper for an agency
     * @param agencyId The agency ID
     * @return RI_SharingUtility.AMSharingMapsWrapper The sharing maps wrapper
     */
    private static RI_SharingUtility.AMSharingMapsWrapper getSharingMapsWrapper(Id agencyId) {
        return RI_SharingUtility.getSharingMaps(
            [
                SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive
                FROM Agency_Member__c
                WHERE Agency__c = :agencyId
            ]
        );
    }

    /**
     * @description Executes the sharing strategy and returns shares
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> The list of shares
     */
    private static List<SObject> executeSharingStrategy(RI_SharingContext context, RI_IShareBuilder shareBuilder) {
        RI_PlatformOrHiveSharingStrategy strategy = new RI_PlatformOrHiveSharingStrategy();
        Test.startTest();
        List<SObject> shares = strategy.generateShares(context, shareBuilder);
        Test.stopTest();
        return shares;
    }

    /**
     * @description Tests generating shares for platform agency
     */
    @IsTest
    static void testGenerateSharesForPlatformAgency() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount(
            'Test Account',
            setup.owner.Id,
            RI_SharingConfig.BRANCH_VALUE_PLATFORM
        );
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder);

        System.assertNotEquals(null, shares, 'Shares should not be null');
        // Should share with managers (manager1, manager2) but not with owner
        System.assertEquals(2, shares.size(), 'Should generate 2 shares for managers');
    }

    /**
     * @description Tests generating shares for sub-producer with producer
     */
    @IsTest
    static void testGenerateSharesForSubProducerWithProducer() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount(
            'Test Account',
            setup.subProducer.Id,
            RI_SharingConfig.BRANCH_VALUE_PLATFORM
        );
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.subProducer.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder);

        System.assertNotEquals(null, shares, 'Shares should not be null');
        // Should share with managers (2) and producer (1) = 3 total
        System.assertEquals(3, shares.size(), 'Should generate shares for managers and producer');
    }

    /**
     * @description Tests generating shares for hive agency
     */
    @IsTest
    static void testGenerateSharesForHiveAgency() {
        TestDataSetup setup = createTestData();

        // Update agency to Hive
        setup.agency.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE;
        update setup.agency;

        Account account = RI_SharingFrameworkTest.createTestAccount(
            'Test Account',
            setup.owner.Id,
            RI_SharingConfig.BRANCH_VALUE_PLATFORM
        );
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder);

        System.assertNotEquals(null, shares, 'Shares should not be null');
        System.assertEquals(2, shares.size(), 'Should generate shares for hive agency');
    }

    /**
     * @description Tests generating shares with non-platform branch
     */
    @IsTest
    static void testGenerateSharesWithNonPlatformBranch() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount(
            'Test Account',
            setup.owner.Id,
            'Non-Platform Branch'
        );
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder);

        System.assertEquals(0, shares.size(), 'Should not generate shares for non-platform branch');
    }

    /**
     * @description Tests generating shares with no branch field
     */
    @IsTest
    static void testGenerateSharesWithNoBranchField() {
        TestDataSetup setup = createTestData();

        Inbound_Lead_Form__c iblf = new Inbound_Lead_Form__c(OwnerId = setup.owner.Id);
        insert iblf;

        RI_SharingContext context = createSharingContext(setup, iblf, setup.owner.Id, null);
        RI_IShareBuilder shareBuilder = new RI_IBLFShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder);

        System.assertNotEquals(null, shares, 'Shares should not be null');
        System.assertEquals(2, shares.size(), 'Should generate shares when no branch field');
    }

    /**
     * @description Inner class to hold test data setup
     */
    private class TestDataSetup {
        public User owner;
        public User manager1;
        public User manager2;
        public User producer;
        public User subProducer;
        public Agency__c agency;
        public Agency_Member__c ownerMember;
        public Agency_Member__c manager1Member;
        public Agency_Member__c manager2Member;
        public Agency_Member__c producerMember;
        public Agency_Member__c subProducerMember;
    }
}
