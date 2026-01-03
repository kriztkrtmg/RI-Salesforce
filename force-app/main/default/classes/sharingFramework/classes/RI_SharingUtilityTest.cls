/**
 * @description Test class for RI_SharingUtility
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingUtilityTest {
    /**
     * @description Static counter to ensure unique IDs across all fake ID generations
     */
    private static Integer idCounter = 1;

    /**
     * @description Cache for SObject type key prefixes to avoid eager loading
     */
    private static Map<Schema.SObjectType, String> keyPrefixCache = new Map<Schema.SObjectType, String>();
    /**
     * @description Creates test data setup for utility tests
     * @return TestDataSetup The test data setup
     */
    private static TestDataSetup createTestData() {
        TestDataSetup setup = new TestDataSetup();

        // Create users
        setup.user1 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.user2 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.user3 = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.producerUser = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert new List<User>{ setup.user1, setup.user2, setup.user3, setup.producerUser };

        // Create agencies
        setup.retailAgency = RI_SharingFrameworkTest.createTestAgency(
            'Retail Agency',
            RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
        );
        setup.platformAgency = RI_SharingFrameworkTest.createTestAgency(
            'Platform Agency',
            RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
        );
        insert new List<Agency__c>{ setup.retailAgency, setup.platformAgency };

        // Create agency members
        setup.member1 = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.retailAgency.Id,
            setup.user1.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        setup.member2 = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.retailAgency.Id,
            setup.user2.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_AGENCY_MANAGER
        );
        setup.subProducer = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.platformAgency.Id,
            setup.user3.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER
        );
        setup.subProducer.Primary_Producer__c = setup.producerUser.Id;
        setup.producerMember = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.platformAgency.Id,
            setup.producerUser.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        insert new List<Agency_Member__c>{ setup.member1, setup.member2, setup.subProducer, setup.producerMember };

        return setup;
    }

    /**
     * @description Tests getSharingMaps method to build sharing maps from agency members
     */
    @IsTest
    static void testGetSharingMaps() {
        TestDataSetup setup = createTestData();

        Test.startTest();
        RI_SharingUtility.AMSharingMapsWrapper wrapper = RI_SharingUtility.getSharingMaps(
            new List<Agency_Member__c>{ setup.member1, setup.member2 }
        );
        Test.stopTest();

        System.assertNotEquals(null, wrapper, 'Wrapper should not be null');
        System.assertEquals(2, wrapper.agencyMembersOfAgency.size(), 'Should have 2 agency members');
        System.assertEquals(true, wrapper.agencyMembersOfAgency.contains(setup.user1.Id), 'Should contain user1');
        System.assertEquals(true, wrapper.agencyMembersOfAgency.contains(setup.user2.Id), 'Should contain user2');
        System.assertEquals(
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER,
            wrapper.agencyMemberRoleMap.get(setup.user1.Id),
            'User1 should have Producer role'
        );
        System.assertEquals(
            RI_Agency_Member.AGENCY_MEMBER_ROLE_AGENCY_MANAGER,
            wrapper.agencyMemberRoleMap.get(setup.user2.Id),
            'User2 should have Agency Manager role'
        );
        System.assertEquals(1, wrapper.agencyMembersWithManagersRoles.size(), 'Should have 1 manager');
        System.assertEquals(
            true,
            wrapper.agencyMembersWithManagersRoles.contains(setup.user2.Id),
            'User2 should be manager'
        );
    }

    /**
     * @description Tests getSharingMaps method with sub-producer mapping
     */
    @IsTest
    static void testGetSharingMapsWithSubProducer() {
        TestDataSetup setup = createTestData();

        Test.startTest();
        RI_SharingUtility.AMSharingMapsWrapper wrapper = RI_SharingUtility.getSharingMaps(
            new List<Agency_Member__c>{ setup.subProducer, setup.producerMember }
        );
        Test.stopTest();

        System.assertNotEquals(null, wrapper, 'Wrapper should not be null');
        System.assertEquals(1, wrapper.subProducerProducerIdMap.size(), 'Should have 1 sub-producer mapping');
        System.assertEquals(
            setup.producerUser.Id,
            wrapper.subProducerProducerIdMap.get(setup.user3.Id),
            'Sub-producer should map to producer'
        );
    }

    /**
     * @description Tests getAgencyMembersOfAgency method
     */
    @IsTest
    static void testGetAgencyMembersOfAgency() {
        TestDataSetup setup = createTestData();

        Test.startTest();
        List<Agency_Member__c> members = RI_SharingUtility.getAgencyMembersOfAgency(setup.retailAgency.Id);
        Test.stopTest();

        System.assertNotEquals(null, members, 'Members should not be null');
        System.assertEquals(2, members.size(), 'Should have 2 members');
    }

    /**
     * @description Tests getAgencyMemberAgencyMap method
     */
    @IsTest
    static void testGetAgencyMemberAgencyMap() {
        TestDataSetup setup = createTestData();

        Set<Id> ownerIds = new Set<Id>{ setup.user1.Id, setup.user2.Id };

        Test.startTest();
        Map<Id, Set<Id>> agencyMap = RI_SharingUtility.getAgencyMemberAgencyMap(ownerIds);
        Test.stopTest();

        System.assertNotEquals(null, agencyMap, 'Agency map should not be null');
        System.assertEquals(2, agencyMap.size(), 'Should have 2 users in map');
        System.assertEquals(true, agencyMap.containsKey(setup.user1.Id), 'Should contain user1');
        System.assertEquals(
            true,
            agencyMap.get(setup.user1.Id).contains(setup.retailAgency.Id),
            'User1 should be in retail agency'
        );
    }

    /**
     * @description Generates a fake ID for testing
     * @param sObjectType The type of SObject
     * @return Id The generated fake ID
     */
    @SuppressWarnings('PMD.EagerlyLoadedDescribeSObjectResult')
    private static Id getFakeId(Schema.SObjectType sObjectType) {
        String result = String.valueOf(idCounter++);
        // Cache key prefix to avoid eager loading of DescribeSObjectResult
        String keyPrefix = keyPrefixCache.get(sObjectType);
        if (keyPrefix == null) {
            keyPrefix = sObjectType.getDescribe().getKeyPrefix();
            keyPrefixCache.put(sObjectType, keyPrefix);
        }
        // Key prefix is 3 characters, so we need 12 more to make a 15-character ID
        // Pad with zeros on the left to get exactly 12 characters
        while (result.length() < 12) {
            result = '0' + result;
        }
        return Id.valueOf(keyPrefix + result);
    }

    /**
     * @description Tests getAllAgencyIds method
     */
    @IsTest
    static void testGetAllAgencyIds() {
        Map<Id, Set<Id>> agencyMemberAgencyMap = new Map<Id, Set<Id>>();
        Id userId1 = UserInfo.getUserId();
        Id agencyId1 = getFakeId(Agency__c.SObjectType);
        Id agencyId2 = getFakeId(Agency__c.SObjectType);

        agencyMemberAgencyMap.put(userId1, new Set<Id>{ agencyId1, agencyId2 });

        Test.startTest();
        Set<Id> allAgencyIds = RI_SharingUtility.getAllAgencyIds(agencyMemberAgencyMap);
        Test.stopTest();

        System.assertNotEquals(null, allAgencyIds, 'All agency IDs should not be null');
        System.assertEquals(2, allAgencyIds.size(), 'Should have 2 agency IDs');
        System.assertEquals(true, allAgencyIds.contains(agencyId1), 'Should contain agency1');
        System.assertEquals(true, allAgencyIds.contains(agencyId2), 'Should contain agency2');
    }

    /**
     * @description Tests getAgencyInfoForAgencies method
     */
    @IsTest
    static void testGetAgencyInfoForAgencies() {
        TestDataSetup setup = createTestData();

        Set<Id> agencyIds = new Set<Id>{ setup.retailAgency.Id, setup.platformAgency.Id };

        Test.startTest();
        Map<Id, Agency__c> agencyMap = RI_SharingUtility.getAgencyInfoForAgencies(agencyIds);
        Test.stopTest();

        System.assertNotEquals(null, agencyMap, 'Agency map should not be null');
        System.assertEquals(2, agencyMap.size(), 'Should have 2 agencies');
        System.assertEquals(true, agencyMap.containsKey(setup.retailAgency.Id), 'Should contain retail agency');
        System.assertEquals(true, agencyMap.containsKey(setup.platformAgency.Id), 'Should contain platform agency');
    }

    /**
     * @description Tests getAgencyWiseAMSharingMapsWrapper method
     */
    @IsTest
    static void testGetAgencyWiseAMSharingMapsWrapper() {
        TestDataSetup setup = createTestData();

        Set<Id> agencyIds = new Set<Id>{ setup.retailAgency.Id, setup.platformAgency.Id };

        Test.startTest();
        Map<Id, RI_SharingUtility.AMSharingMapsWrapper> wrapperMap = RI_SharingUtility.getAgencyWiseAMSharingMapsWrapper(
            agencyIds
        );
        Test.stopTest();

        System.assertNotEquals(null, wrapperMap, 'Wrapper map should not be null');
        System.assertEquals(2, wrapperMap.size(), 'Should have 2 wrappers');
        System.assertEquals(
            true,
            wrapperMap.containsKey(setup.retailAgency.Id),
            'Should contain retail agency wrapper'
        );
        System.assertEquals(
            true,
            wrapperMap.containsKey(setup.platformAgency.Id),
            'Should contain platform agency wrapper'
        );
    }

    /**
     * @description Tests AMSharingMapsWrapper constructor initialization
     */
    @IsTest
    static void testAMSharingMapsWrapperConstructor() {
        RI_SharingUtility.AMSharingMapsWrapper wrapper = new RI_SharingUtility.AMSharingMapsWrapper();

        System.assertNotEquals(null, wrapper.agencyMembersOfAgency, 'AgencyMembersOfAgency should be initialized');
        System.assertNotEquals(
            null,
            wrapper.isAgencyMemberActiveUser,
            'IsAgencyMemberActiveUser should be initialized'
        );
        System.assertNotEquals(null, wrapper.agencyMemberRoleMap, 'AgencyMemberRoleMap should be initialized');
        System.assertNotEquals(
            null,
            wrapper.agencyMembersWithManagersRoles,
            'AgencyMembersWithManagersRoles should be initialized'
        );
        System.assertNotEquals(
            null,
            wrapper.subProducerProducerIdMap,
            'SubProducerProducerIdMap should be initialized'
        );
    }

    /**
     * @description Inner class to hold test data setup
     */
    private class TestDataSetup {
        public User user1;
        public User user2;
        public User user3;
        public User producerUser;
        public Agency__c retailAgency;
        public Agency__c platformAgency;
        public Agency_Member__c member1;
        public Agency_Member__c member2;
        public Agency_Member__c subProducer;
        public Agency_Member__c producerMember;
    }
}
