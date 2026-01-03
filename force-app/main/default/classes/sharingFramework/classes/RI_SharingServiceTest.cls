/**
 * @description Test class for RI_SharingService
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingServiceTest {
    /**
     * @description Creates test data for sharing service tests
     * @return TestDataSetup The test data setup
     */
    private static TestDataSetup createTestData() {
        TestDataSetup setup = new TestDataSetup();

        // Create users
        setup.owner = RI_SharingFrameworkTest.createTestUser('Standard User');
        setup.sibling = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert new List<User>{ setup.owner, setup.sibling };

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
        setup.siblingMember = RI_SharingFrameworkTest.createTestAgencyMember(
            setup.agency.Id,
            setup.sibling.Id,
            RI_Agency_Member.AGENCY_MEMBER_ROLE_PRODUCER
        );
        insert new List<Agency_Member__c>{ setup.ownerMember, setup.siblingMember };

        return setup;
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method with null list
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersWithNullList() {
        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method with empty list
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersWithEmptyList() {
        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>());
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method for Account records
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersForAccounts() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ account });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(true, result.successCount > 0 || result.totalCount == 0, 'Should process shares');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method for Policy records
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersForPolicies() {
        TestDataSetup setup = createTestData();

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', setup.owner.Id, null);
        insert account;

        VRNA__Policy__c policy = RI_SharingFrameworkTest.createTestPolicy(account.Id, setup.owner.Id, null);
        insert policy;

        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ policy });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method for IBLF records
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersForIBLF() {
        TestDataSetup setup = createTestData();

        Inbound_Lead_Form__c iblf = RI_SharingFrameworkTest.createTestIBLF(setup.owner.Id);
        insert iblf;

        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ iblf });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method for Partner records
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersForPartners() {
        TestDataSetup setup = createTestData();

        Partner__c partner = new Partner__c(OwnerId = setup.owner.Id);
        insert partner;

        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ partner });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method with records that have no owner
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersWithNoOwner() {
        Account account = new Account(Name = 'Test Account');
        insert account;

        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ account });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0 when no owner');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method when owner is not in agency
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersWithOwnerNotInAgency() {
        User owner = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert owner;

        Account account = RI_SharingFrameworkTest.createTestAccount('Test Account', owner.Id, null);
        insert account;

        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ account });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0 when owner not in agency');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers with records that have null owner
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersWithNullOwner() {
        Account account = new Account(Name = 'Test Account');
        insert account;

        Test.startTest();
        RI_SharingResult result = RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ account });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0 when owner is null');
    }

    /**
     * @description Tests shareRecordsWithAgencyMembers method exception handling
     */
    @IsTest
    static void testShareRecordsWithAgencyMembersExceptionHandling() {
        TestDataSetup setup = createTestData();

        // Create a Lead record which is not a supported object type
        Lead testLead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            OwnerId = setup.owner.Id
        );
        insert testLead;

        Test.startTest();
        try {
            RI_SharingService.shareRecordsWithAgencyMembers(new List<SObject>{ testLead });
            System.assert(false, 'Should have thrown an exception for unsupported object type');
        } catch (RI_SharingFrameworkException e) {
            System.assert(
                e.getMessage().contains('Unsupported object type'),
                'Should throw RI_SharingFrameworkException with correct message'
            );
        } catch (Exception e) {
            System.assert(false, 'Should have thrown RI_SharingFrameworkException, but got: ' + e.getTypeName());
        }
        Test.stopTest();
    }

    /**
     * @description Inner class to hold test data setup
     */
    private class TestDataSetup {
        public User owner;
        public User sibling;
        public Agency__c agency;
        public Agency_Member__c ownerMember;
        public Agency_Member__c siblingMember;
    }
}
