/**
 * @description Test class for RI_SharingConfig
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingConfigTest {
    /**
     * @description Tests all constant values in RI_SharingConfig
     */
    @IsTest
    static void testConstants() {
        System.assertEquals('Edit', RI_SharingConfig.ACCESS_LEVEL_EDIT, 'ACCESS_LEVEL_EDIT should be Edit');
        System.assertEquals('Read', RI_SharingConfig.ACCESS_LEVEL_READ, 'ACCESS_LEVEL_READ should be Read');
        System.assertEquals('Manual', RI_SharingConfig.ROW_CAUSE_MANUAL, 'ROW_CAUSE_MANUAL should be Manual');
        System.assertEquals('Account', RI_SharingConfig.OBJECT_TYPE_ACCOUNT, 'OBJECT_TYPE_ACCOUNT should be Account');
        System.assertEquals(
            'VRNA__Policy__c',
            RI_SharingConfig.OBJECT_TYPE_POLICY,
            'OBJECT_TYPE_POLICY should be VRNA__Policy__c'
        );
        System.assertEquals(
            'Inbound_Lead_Form__c',
            RI_SharingConfig.OBJECT_TYPE_IBLF,
            'OBJECT_TYPE_IBLF should be Inbound_Lead_Form__c'
        );
        System.assertEquals(
            'Partner__c',
            RI_SharingConfig.OBJECT_TYPE_PARTNER,
            'OBJECT_TYPE_PARTNER should be Partner__c'
        );
        System.assertEquals(
            'Branch__c',
            RI_SharingConfig.BRANCH_FIELD_ACCOUNT,
            'BRANCH_FIELD_ACCOUNT should be Branch__c'
        );
        System.assertEquals(
            'VRNA__Branch__c',
            RI_SharingConfig.BRANCH_FIELD_POLICY,
            'BRANCH_FIELD_POLICY should be VRNA__Branch__c'
        );
        System.assertEquals(
            'Platform',
            RI_SharingConfig.BRANCH_VALUE_PLATFORM,
            'BRANCH_VALUE_PLATFORM should be Platform'
        );
    }

    /**
     * @description Tests getBranchFieldName method for Account object type
     */
    @IsTest
    static void testGetBranchFieldNameForAccount() {
        String branchField = RI_SharingConfig.getBranchFieldName('Account');
        System.assertEquals('Branch__c', branchField, 'Should return Branch__c for Account');
    }

    /**
     * @description Tests getBranchFieldName method for Policy object type
     */
    @IsTest
    static void testGetBranchFieldNameForPolicy() {
        String branchField = RI_SharingConfig.getBranchFieldName('VRNA__Policy__c');
        System.assertEquals('VRNA__Branch__c', branchField, 'Should return VRNA__Branch__c for Policy');
    }

    /**
     * @description Tests getBranchFieldName method for unsupported object type
     */
    @IsTest
    static void testGetBranchFieldNameForUnsupportedType() {
        String branchField = RI_SharingConfig.getBranchFieldName('UnsupportedType');
        System.assertEquals(null, branchField, 'Should return null for unsupported type');
    }

    /**
     * @description Tests getBranchFieldName method for IBLF object type
     */
    @IsTest
    static void testGetBranchFieldNameForIBLF() {
        String branchField = RI_SharingConfig.getBranchFieldName('Inbound_Lead_Form__c');
        System.assertEquals(null, branchField, 'Should return null for IBLF');
    }
}
