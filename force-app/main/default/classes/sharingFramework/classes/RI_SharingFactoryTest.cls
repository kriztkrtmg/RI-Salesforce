/**
 * @description Test class for RI_SharingFactory
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingFactoryTest {
    /**
     * @description Tests createShareBuilder method for different object types
     */
    @IsTest
    static void testCreateShareBuilder() {
        RI_IShareBuilder accountBuilder = RI_SharingFactory.createShareBuilder(RI_SharingConfig.OBJECT_TYPE_ACCOUNT);
        System.assertNotEquals(null, accountBuilder, 'Account builder should not be null');
        System.assert(accountBuilder instanceof RI_AccountShareBuilder, 'Should be RI_AccountShareBuilder');

        RI_IShareBuilder policyBuilder = RI_SharingFactory.createShareBuilder(RI_SharingConfig.OBJECT_TYPE_POLICY);
        System.assertNotEquals(null, policyBuilder, 'Policy builder should not be null');
        System.assert(policyBuilder instanceof RI_PolicyShareBuilder, 'Should be RI_PolicyShareBuilder');
    }

    /**
     * @description Tests createShareBuilder method with invalid object type
     */
    @IsTest
    static void testCreateShareBuilderInvalidType() {
        try {
            RI_SharingFactory.createShareBuilder('InvalidType');
            System.assert(false, 'Should have thrown exception');
        } catch (RI_SharingFrameworkException e) {
            System.assert(e.getMessage().contains('Unsupported object type'), 'Should throw correct exception');
        }
    }

    /**
     * @description Tests createSharingStrategy method for different agency types
     */
    @IsTest
    static void testCreateSharingStrategy() {
        RI_ISharingStrategy retailStrategy = RI_SharingFactory.createSharingStrategy(
            RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL,
            'Test Agency',
            'Test Branch'
        );
        System.assertNotEquals(null, retailStrategy, 'Retail strategy should not be null');
        System.assert(
            retailStrategy instanceof RI_RetailOrFranchiseSharingStrategy,
            'Should be RI_RetailOrFranchiseSharingStrategy'
        );

        RI_ISharingStrategy platformStrategy = RI_SharingFactory.createSharingStrategy(
            RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM,
            null,
            null
        );
        System.assertNotEquals(null, platformStrategy, 'Platform strategy should not be null');
        System.assert(
            platformStrategy instanceof RI_PlatformOrHiveSharingStrategy,
            'Should be RI_PlatformOrHiveSharingStrategy'
        );
    }

    /**
     * @description Tests createSharingStrategy method with invalid agency type
     */
    @IsTest
    static void testCreateSharingStrategyInvalidType() {
        try {
            RI_SharingFactory.createSharingStrategy('InvalidType', null, null);
            System.assert(false, 'Should have thrown exception');
        } catch (RI_SharingFrameworkException e) {
            System.assert(e.getMessage().contains('Unsupported agency type'), 'Should throw correct exception');
        }
    }

    /**
     * @description Tests getObjectType method to get object type from SObject
     */
    @IsTest
    static void testGetObjectType() {
        Account account = new Account();
        String objectType = RI_SharingFactory.getObjectType(account);
        System.assertEquals('Account', objectType, 'Object type should be Account');
    }
}
