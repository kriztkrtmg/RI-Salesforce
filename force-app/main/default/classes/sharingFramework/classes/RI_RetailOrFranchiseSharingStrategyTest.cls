/**
 * @description Test class for RI_RetailOrFranchiseSharingStrategy
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_RetailOrFranchiseSharingStrategyTest {
    /**
     * @description Creates test data for retail strategy tests
     * @return TestDataSetup The test data setup
     */
    private static TestDataSetup createTestData() {
        TestDataSetup setup = new TestDataSetup();

        // Create users
        setup.owner = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.sibling1 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.sibling2 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.subProducer = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert new List<User>{ setup.owner, setup.sibling1, setup.sibling2, setup.subProducer };

        // Create agency
        setup.agency = RI_SharingFrameworkTest.createTestAgency(
            'Test Retail Agency',
            RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
        );
        insert setup.agency;

        // Create agency members
        setup.ownerMember = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.owner.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        setup.sibling1Member = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.sibling1.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        setup.sibling2Member = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.sibling2.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_AGENCY_MANAGER
        );
        setup.subProducerMember = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.subProducer.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
        );
        insert new List<Agency_Member__c>{
            setup.ownerMember,
            setup.sibling1Member,
            setup.sibling2Member,
            setup.subProducerMember
        };

        return setup;
    }

    /**
     * @description Creates a sharing context for testing
     * @param setup The test data setup
     * @param record The record to share
     * @param ownerId The owner ID
     * @param branchFieldName The branch field name
     * @param includeAgencyMap Whether to include the agency map (default true)
     * @return RI_SharingContext The sharing context
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static RI_SharingContext createSharingContext(
        TestDataSetup setup,
        SObject record,
        Id ownerId,
        String branchFieldName,
        Boolean includeAgencyMap
    ) {
        RI_SharingContext context = new RI_SharingContext();
        context.records = new List<SObject>{ record };
        context.branchFieldName = branchFieldName;
        if (includeAgencyMap) {
            context.agencyMemberAgencyMap = new Map<Id, Set<Id>>{ ownerId => new Set<Id>{ setup.agency.Id } };
            context.agencyWiseWrapper = new Map<Id, RI_SharingUtility.AMSharingMapsWrapper>{
                setup.agency.Id => getSharingMapsWrapper(setup.agency.Id)
            };
        } else {
            context.agencyMemberAgencyMap = new Map<Id, Set<Id>>();
        }
        context.agencyInfoMap = new Map<Id, Agency__c>{ setup.agency.Id => setup.agency };
        return context;
    }

    /**
     * @description Creates a sharing context for testing (overload with default includeAgencyMap = true)
     * @param setup The test data setup
     * @param record The record to share
     * @param ownerId The owner ID
     * @param branchFieldName The branch field name
     * @return RI_SharingContext The sharing context
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static RI_SharingContext createSharingContext(
        TestDataSetup setup,
        SObject record,
        Id ownerId,
        String branchFieldName
    ) {
        return createSharingContext(setup, record, ownerId, branchFieldName, true);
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
     * @param agencyName The agency name
     * @param branchValue The branch value
     * @return List<SObject> The list of shares
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<SObject> executeSharingStrategy(
        RI_SharingContext context,
        RI_IShareBuilder shareBuilder,
        String agencyName,
        String branchValue
    ) {
        RI_RetailOrFranchiseSharingStrategy strategy = new RI_RetailOrFranchiseSharingStrategy(agencyName, branchValue);
        Test.startTest();
        List<SObject> shares = strategy.generateShares(context, shareBuilder);
        Test.stopTest();
        return shares;
    }

    @IsTest
    static void testGenerateSharesForRetailAgency() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        // For retail/franchise, when branch is null, shouldProcessRecord returns true
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, null);

        System.assertNotEquals(null, shares, 'Shares should not be null');
        // Should share with sibling1 and sibling2, but not with owner or sub-producer
        System.assertEquals(2, shares.size(), 'Should generate 2 shares');
    }

    @IsTest
    static void testGenerateSharesWithBranchMismatch() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        // When branch is null, shouldProcessRecord returns true (because branchValue is blank),
        // so shares will be generated. This test verifies that null branch allows sharing.
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, null);

        // When branchValue is null/blank, shouldProcessRecord returns true, so shares are generated
        System.assert(shares.size() > 0, 'Should generate shares when branch is null (allows sharing)');
    }

    @IsTest
    static void testGenerateSharesWithFranchiseAgency() {
        TestDataSetup setup = createTestData();

        // Update agency to Franchise
        setup.agency.Agency_Type__c = RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE;
        update setup.agency;

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        // For retail/franchise, when branch is null, shouldProcessRecord returns true
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, null);

        System.assertNotEquals(null, shares, 'Shares should not be null');
        System.assertEquals(2, shares.size(), 'Should generate shares for franchise agency');
    }

    @IsTest
    static void testGenerateSharesWithNoOwnerInAgencyMap() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c', false);
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, null);

        System.assertEquals(0, shares.size(), 'Should not generate shares when owner not in agency map');
    }

    @IsTest
    static void testGenerateSharesWithBranchMatch() {
        TestDataSetup setup = createTestData();

        // Create account without branch (to avoid picklist validation)
        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        // Set branch value in memory after insertion to test comparison logic
        // This avoids picklist validation issues while testing the logic
        account.put('Branch__c', setup.agency.Name);

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        // When branchValue and agencyName match, shouldProcessRecord returns true
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, setup.agency.Name);

        System.assertNotEquals(null, shares, 'Shares should not be null');
        // Should share with sibling1 and sibling2
        System.assertEquals(2, shares.size(), 'Should generate shares when branch matches agency name');
    }

    @IsTest
    static void testGenerateSharesWithBranchMismatchNonBlank() {
        TestDataSetup setup = createTestData();

        // Create account without branch (to avoid picklist validation)
        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        // Set branch value in memory to a different value than agency name
        account.put('Branch__c', 'Different Branch Name');

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        // When branchValue and agencyName are set but don't match, shouldProcessRecord returns false
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, setup.agency.Name);

        System.assertEquals(0, shares.size(), 'Should not generate shares when branch does not match agency name');
    }

    @IsTest
    static void testGenerateSharesWithNullAgency() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        // Remove agency from agencyInfoMap to test null agency handling
        context.agencyInfoMap.clear();
        context.agencyInfoMap.put(setup.agency.Id, null);

        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, null);

        System.assertEquals(0, shares.size(), 'Should not generate shares when agency is null');
    }

    @IsTest
    static void testGenerateSharesWithNullWrapper() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        RI_SharingContext context = createSharingContext(setup, account, setup.owner.Id, 'Branch__c');
        // Remove wrapper from agencyWiseWrapper to test null wrapper handling
        context.agencyWiseWrapper.clear();
        context.agencyWiseWrapper.put(setup.agency.Id, null);

        RI_IShareBuilder shareBuilder = new RI_AccountShareBuilder();
        List<SObject> shares = executeSharingStrategy(context, shareBuilder, setup.agency.Name, null);

        System.assertEquals(0, shares.size(), 'Should not generate shares when wrapper is null');
    }

    /**
     * @description Inner class to hold test data setup
     */
    private class TestDataSetup {
        public User owner;
        public User sibling1;
        public User sibling2;
        public User subProducer;
        public Agency__c agency;
        public Agency_Member__c ownerMember;
        public Agency_Member__c sibling1Member;
        public Agency_Member__c sibling2Member;
        public Agency_Member__c subProducerMember;
    }
}
