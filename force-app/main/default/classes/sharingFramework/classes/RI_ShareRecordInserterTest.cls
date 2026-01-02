/**
 * @description Test class for RI_ShareRecordInserter
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_ShareRecordInserterTest {
    /**
     * @description Tests inserting shares with null list
     */
    @IsTest
    static void testInsertSharesWithNullList() {
        RI_SharingResult result = RI_ShareRecordInserter.insertShares(null);

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0');
        System.assertEquals(false, result.hasErrors, 'Should not have errors');
    }

    /**
     * @description Tests inserting shares with empty list
     */
    @IsTest
    static void testInsertSharesWithEmptyList() {
        RI_SharingResult result = RI_ShareRecordInserter.insertShares(new List<SObject>());

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(0, result.totalCount, 'Total count should be 0');
        System.assertEquals(false, result.hasErrors, 'Should not have errors');
    }

    /**
     * @description Tests inserting shares with valid share records
     */
    @IsTest
    static void testInsertSharesWithValidShares() {
        User testUser = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert testUser;

        Account account = new Account(Name = 'Test Account', OwnerId = testUser.Id);
        insert account;

        RI_AccountShareBuilder builder = new RI_AccountShareBuilder();
        AccountShare share = (AccountShare) builder.buildShare(
            account.Id,
            testUser.Id,
            RI_SharingConfig.ACCESS_LEVEL_EDIT
        );

        Test.startTest();
        RI_SharingResult result = RI_ShareRecordInserter.insertShares(new List<SObject>{ share });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.totalCount, 'Total count should be 1');
        System.assertEquals(1, result.successCount, 'Success count should be 1');
        System.assertEquals(0, result.failureCount, 'Failure count should be 0');
        System.assertEquals(false, result.hasErrors, 'Should not have errors');
    }

    /**
     * @description Tests inserting shares with duplicate share records
     */
    @IsTest
    static void testInsertSharesWithDuplicateShare() {
        User testUser = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert testUser;

        Account account = new Account(Name = 'Test Account', OwnerId = testUser.Id);
        insert account;

        RI_AccountShareBuilder builder = new RI_AccountShareBuilder();
        AccountShare share1 = (AccountShare) builder.buildShare(
            account.Id,
            testUser.Id,
            RI_SharingConfig.ACCESS_LEVEL_EDIT
        );
        AccountShare share2 = (AccountShare) builder.buildShare(
            account.Id,
            testUser.Id,
            RI_SharingConfig.ACCESS_LEVEL_EDIT
        );

        // Insert first share successfully
        RI_ShareRecordInserter.insertShares(new List<SObject>{ share1 });

        Test.startTest();
        // Try to insert duplicate share - should fail gracefully
        RI_SharingResult result = RI_ShareRecordInserter.insertShares(new List<SObject>{ share2 });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.totalCount, 'Total count should be 1');
        System.assertEquals(0, result.successCount, 'Success count should be 0');
        System.assertEquals(1, result.failureCount, 'Failure count should be 1');
        System.assertEquals(true, result.hasErrors, 'Should have errors');
    }

    /**
     * @description Tests inserting multiple shares at once
     */
    @IsTest
    static void testInsertSharesWithMultipleShares() {
        User testUser1 = RI_SharingFrameworkTest.createTestUser('Standard User');
        User testUser2 = RI_SharingFrameworkTest.createTestUser('Standard User');
        insert new List<User>{ testUser1, testUser2 };

        Account account = new Account(Name = 'Test Account', OwnerId = testUser1.Id);
        insert account;

        RI_AccountShareBuilder builder = new RI_AccountShareBuilder();
        AccountShare share1 = (AccountShare) builder.buildShare(
            account.Id,
            testUser1.Id,
            RI_SharingConfig.ACCESS_LEVEL_EDIT
        );
        AccountShare share2 = (AccountShare) builder.buildShare(
            account.Id,
            testUser2.Id,
            RI_SharingConfig.ACCESS_LEVEL_READ
        );

        Test.startTest();
        RI_SharingResult result = RI_ShareRecordInserter.insertShares(new List<SObject>{ share1, share2 });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(2, result.totalCount, 'Total count should be 2');
        System.assertEquals(2, result.successCount, 'Success count should be 2');
        System.assertEquals(0, result.failureCount, 'Failure count should be 0');
    }
}
