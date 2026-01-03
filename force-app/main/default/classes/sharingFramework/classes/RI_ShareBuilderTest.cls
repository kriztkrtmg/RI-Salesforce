/**
 * @description Test class for Share Builders
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_ShareBuilderTest {
    /**
     * @description Tests AccountShareBuilder to build account share records
     */
    @IsTest
    static void testAccountShareBuilder() {
        Account account = new Account(Name = 'Test Account');
        insert account;

        RI_AccountShareBuilder builder = new RI_AccountShareBuilder();
        SObject share = builder.buildShare(account.Id, UserInfo.getUserId(), RI_SharingConfig.ACCESS_LEVEL_EDIT);

        System.assertNotEquals(null, share, 'Share should not be null');
        System.assertEquals(account.Id, share.get('AccountId'), 'AccountId should match');
        System.assertEquals(UserInfo.getUserId(), share.get('UserOrGroupId'), 'UserOrGroupId should match');
        System.assertEquals(
            RI_SharingConfig.ACCESS_LEVEL_EDIT,
            share.get('AccountAccessLevel'),
            'Access level should match'
        );
    }

    /**
     * @description Tests PolicyShareBuilder to build policy share records
     */
    @IsTest
    static void testPolicyShareBuilder() {
        Account account = new Account(Name = 'Test Account');
        insert account;

        VRNA__Policy__c policy = new VRNA__Policy__c(VRNA__Account__c = account.Id, VRNA__Status__c = 'Active');
        insert policy;

        RI_PolicyShareBuilder builder = new RI_PolicyShareBuilder();
        SObject share = builder.buildShare(policy.Id, UserInfo.getUserId(), RI_SharingConfig.ACCESS_LEVEL_EDIT);

        System.assertNotEquals(null, share, 'Share should not be null');
        System.assertEquals(policy.Id, share.get('ParentId'), 'ParentId should match');
        System.assertEquals(UserInfo.getUserId(), share.get('UserOrGroupId'), 'UserOrGroupId should match');
    }

    /**
     * @description Tests IBLFShareBuilder to build IBLF share records
     */
    @IsTest
    static void testIBLFShareBuilder() {
        Inbound_Lead_Form__c iblf = RI_SharingFrameworkTest.createTestIBLF(UserInfo.getUserId());
        insert iblf;

        RI_IBLFShareBuilder builder = new RI_IBLFShareBuilder();
        SObject share = builder.buildShare(iblf.Id, UserInfo.getUserId(), RI_SharingConfig.ACCESS_LEVEL_EDIT);

        System.assertNotEquals(null, share, 'Share should not be null');
        System.assertEquals(iblf.Id, share.get('ParentId'), 'ParentId should match');
    }

    /**
     * @description Tests PartnerShareBuilder to build partner share records
     */
    @IsTest
    static void testPartnerShareBuilder() {
        Partner__c partner = new Partner__c();
        insert partner;

        RI_PartnerShareBuilder builder = new RI_PartnerShareBuilder();
        SObject share = builder.buildShare(partner.Id, UserInfo.getUserId(), RI_SharingConfig.ACCESS_LEVEL_EDIT);

        System.assertNotEquals(null, share, 'Share should not be null');
        System.assertEquals(partner.Id, share.get('ParentId'), 'ParentId should match');
    }
}
