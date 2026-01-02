/**
 * @description Test class for RI_SharingContext
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingContextTest {
    /**
     * @description Tests RI_SharingContext constructor initialization
     */
    @IsTest
    static void testConstructor() {
        RI_SharingContext context = new RI_SharingContext();

        System.assertNotEquals(null, context.records, 'Records should be initialized');
        System.assertNotEquals(null, context.agencyMemberAgencyMap, 'AgencyMemberAgencyMap should be initialized');
        System.assertNotEquals(null, context.agencyInfoMap, 'AgencyInfoMap should be initialized');
        System.assertNotEquals(null, context.agencyWiseWrapper, 'AgencyWiseWrapper should be initialized');
        System.assertNotEquals(null, context.ownerIds, 'OwnerIds should be initialized');
        System.assertEquals(0, context.records.size(), 'Records should be empty');
        System.assertEquals(0, context.ownerIds.size(), 'OwnerIds should be empty');
    }

    /**
     * @description Tests getOwnerFieldName method
     */
    @IsTest
    static void testGetOwnerFieldName() {
        RI_SharingContext context = new RI_SharingContext();
        String ownerField = context.getOwnerFieldName();
        System.assertEquals('OwnerId', ownerField, 'Owner field name should be OwnerId');
    }

    /**
     * @description Tests getOwnerId method with an account record
     */
    @IsTest
    static void testGetOwnerId() {
        User testUser = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert testUser;

        Account account = new Account(Name = 'Test Account', OwnerId = testUser.Id);
        insert account;

        RI_SharingContext context = new RI_SharingContext();
        Id ownerId = context.getOwnerId(account);

        System.assertEquals(testUser.Id, ownerId, 'Owner ID should match');
    }

    /**
     * @description Tests copy method to create a copy of the context
     */
    @IsTest
    static void testCopy() {
        User testUser = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert testUser;

        Agency__c agency = RI_SharingFrameworkTest.createTestAgency(
            'Test Agency',
            RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
        );
        insert agency;

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', testUser.Id, 'Test Branch');
        insert account;

        RI_SharingContext original = new RI_SharingContext();
        original.records = new List<SObject>{ account };
        original.ownerIds.add(testUser.Id);
        original.objectType = 'Account';
        original.branchFieldName = 'Branch__c';
        original.branchValue = 'Test Branch';
        original.agencyInfoMap.put(agency.Id, agency);
        original.agencyMemberAgencyMap.put(testUser.Id, new Set<Id>{ agency.Id });

        RI_SharingContext copy = original.copy();

        System.assertNotEquals(original, copy, 'Copy should be a different instance');
        System.assertEquals(original.records.size(), copy.records.size(), 'Records size should match');
        System.assertEquals(original.ownerIds.size(), copy.ownerIds.size(), 'OwnerIds size should match');
        System.assertEquals(original.objectType, copy.objectType, 'ObjectType should match');
        System.assertEquals(original.branchFieldName, copy.branchFieldName, 'BranchFieldName should match');
        System.assertEquals(original.branchValue, copy.branchValue, 'BranchValue should match');
        System.assertEquals(
            original.agencyInfoMap.size(),
            copy.agencyInfoMap.size(),
            'AgencyInfoMap size should match'
        );
    }
}
