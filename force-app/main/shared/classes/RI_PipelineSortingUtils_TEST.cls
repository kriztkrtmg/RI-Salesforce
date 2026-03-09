/**
 * @description       : Test class for RI_PipelineSortingUtils
 * @author            : Kishan
 * @last modified on  : 09-15-2025
 * @last modified by  : Kishan
 **/
@IsTest
private class RI_PipelineSortingUtils_TEST {
    @IsTest
    static void testGetDefaultSortConfig() {
        // Test CANCELLATION pipeline
        Map<String, String> cancellationConfig = RI_PipelineSortingUtils.getDefaultSortConfig(
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c',
            cancellationConfig.get('sortBy'),
            'Cancellation default sort field should be Cancellation_Notice_Received_Date__c'
        );
        System.assertEquals(
            'ASC',
            cancellationConfig.get('sortDirection'),
            'Cancellation default sort direction should be ASC'
        );

        // Test RENEWAL pipeline
        Map<String, String> renewalConfig = RI_PipelineSortingUtils.getDefaultSortConfig(
            RI_PipelineSortingUtils.PipelineType.RENEWAL
        );
        System.assertEquals(
            'VRNA__Expiration_Date__c',
            renewalConfig.get('sortBy'),
            'Renewal default sort field should be VRNA__Expiration_Date__c'
        );
        System.assertEquals('ASC', renewalConfig.get('sortDirection'), 'Renewal default sort direction should be ASC');

        // Test POLICY pipeline
        Map<String, String> policyConfig = RI_PipelineSortingUtils.getDefaultSortConfig(
            RI_PipelineSortingUtils.PipelineType.POLICY
        );
        System.assertEquals(
            'Tag_Priority__c',
            policyConfig.get('sortBy'),
            'Policy default sort field should be Tag_Priority__c'
        );
        System.assertEquals('ASC', policyConfig.get('sortDirection'), 'Policy default sort direction should be ASC');
    }

    @IsTest
    static void testGetAllowedSortFields() {
        // Test CANCELLATION pipeline
        Set<String> cancellationFields = RI_PipelineSortingUtils.getAllowedSortFields(
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assert(
            cancellationFields.contains('VRNA__Cancellation_Date__c'),
            'Cancellation fields should include VRNA__Cancellation_Date__c'
        );
        System.assert(
            cancellationFields.contains('Cancellation_Tag__c'),
            'Cancellation fields should include Cancellation_Tag__c'
        );
        System.assert(
            cancellationFields.contains('Cancellation_Tag_Priority__c'),
            'Cancellation fields should include Cancellation_Tag_Priority__c'
        );
        System.assert(
            cancellationFields.contains('Latest_Cancellation_Reason__c'),
            'Cancellation fields should include Latest_Cancellation_Reason__c'
        );
        System.assert(cancellationFields.contains('Name'), 'Should include common fields like Name');

        // Test RENEWAL pipeline
        Set<String> renewalFields = RI_PipelineSortingUtils.getAllowedSortFields(
            RI_PipelineSortingUtils.PipelineType.RENEWAL
        );
        System.assert(
            renewalFields.contains('VRNA__Expiration_Date__c'),
            'Renewal fields should include VRNA__Expiration_Date__c'
        );
        System.assert(renewalFields.contains('Renewal_Stage__c'), 'Renewal fields should include Renewal_Stage__c');
        System.assert(
            renewalFields.contains('Renewal_Tag_Priority__c'),
            'Renewal fields should include Renewal_Tag_Priority__c'
        );

        // Test POLICY pipeline
        Set<String> policyFields = RI_PipelineSortingUtils.getAllowedSortFields(
            RI_PipelineSortingUtils.PipelineType.POLICY
        );
        System.assert(policyFields.contains('Tag__c'), 'Policy fields should include Tag__c');
        System.assert(policyFields.contains('Tag_Priority__c'), 'Policy fields should include Tag_Priority__c');
    }

    @IsTest
    static void testValidateSortField() {
        // Test valid field for CANCELLATION
        String validField = RI_PipelineSortingUtils.validateSortField(
            'VRNA__Cancellation_Date__c',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals('VRNA__Cancellation_Date__c', validField, 'Valid field should be returned as-is');

        // Test invalid field for CANCELLATION
        String invalidField = RI_PipelineSortingUtils.validateSortField(
            'Invalid_Field__c',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c',
            invalidField,
            'Invalid field should return default field'
        );

        // Test blank field
        String blankField = RI_PipelineSortingUtils.validateSortField(
            '',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c',
            blankField,
            'Blank field should return default field'
        );

        // Test null field
        String nullField = RI_PipelineSortingUtils.validateSortField(
            null,
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c',
            nullField,
            'Null field should return default field'
        );

        // Test valid field for POLICY
        String policyField = RI_PipelineSortingUtils.validateSortField(
            'Tag_Priority__c',
            RI_PipelineSortingUtils.PipelineType.POLICY
        );
        System.assertEquals('Tag_Priority__c', policyField, 'Valid policy field should be returned as-is');

        // Test invalid field for RENEWAL (VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c is not in allowed fields)
        // Should return default field VRNA__Expiration_Date__c
        String renewalField = RI_PipelineSortingUtils.validateSortField(
            'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c',
            RI_PipelineSortingUtils.PipelineType.RENEWAL
        );
        System.assertEquals(
            'VRNA__Expiration_Date__c',
            renewalField,
            'Invalid renewal field should return default field VRNA__Expiration_Date__c'
        );
    }

    @IsTest
    static void testValidateSortDirection() {
        // Test valid ASC
        String ascDirection = RI_PipelineSortingUtils.validateSortDirection('ASC');
        System.assertEquals('ASC', ascDirection, 'ASC should be returned as-is');

        // Test valid DESC
        String descDirection = RI_PipelineSortingUtils.validateSortDirection('DESC');
        System.assertEquals('DESC', descDirection, 'DESC should be returned as-is');

        // Test lowercase desc
        String lowerDesc = RI_PipelineSortingUtils.validateSortDirection('desc');
        System.assertEquals('DESC', lowerDesc, 'Lowercase desc should be converted to uppercase');

        // Test invalid direction (should default to ASC)
        String invalidDirection = RI_PipelineSortingUtils.validateSortDirection('INVALID');
        System.assertEquals('ASC', invalidDirection, 'Invalid direction should default to ASC');

        // Test blank direction
        String blankDirection = RI_PipelineSortingUtils.validateSortDirection('');
        System.assertEquals('ASC', blankDirection, 'Blank direction should default to ASC');

        // Test null direction
        String nullDirection = RI_PipelineSortingUtils.validateSortDirection(null);
        System.assertEquals('ASC', nullDirection, 'Null direction should default to ASC');
    }

    @IsTest
    static void testBuildOrderByClause() {
        // Test valid field and direction for CANCELLATION
        String orderBy1 = RI_PipelineSortingUtils.buildOrderByClause(
            'VRNA__Cancellation_Date__c',
            'ASC',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'VRNA__Cancellation_Date__c ASC NULLS LAST, Cancellation_Notice_Received_Date__c ASC NULLS LAST',
            orderBy1,
            'Valid field and direction should build correct ORDER BY clause'
        );

        // Test invalid field for RENEWAL (VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c is not in allowed fields)
        // Should use default field VRNA__Expiration_Date__c
        String orderBy2 = RI_PipelineSortingUtils.buildOrderByClause(
            'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c',
            'DESC',
            RI_PipelineSortingUtils.PipelineType.RENEWAL
        );
        // No secondary sort - only the primary sort field
        System.assertEquals(
            'VRNA__Expiration_Date__c DESC NULLS LAST',
            orderBy2,
            'Invalid renewal field should use default field'
        );

        // Test valid field and direction for POLICY
        String orderBy3 = RI_PipelineSortingUtils.buildOrderByClause(
            'Tag_Priority__c',
            'ASC',
            RI_PipelineSortingUtils.PipelineType.POLICY
        );
        System.assertEquals(
            'Tag_Priority__c ASC NULLS LAST',
            orderBy3,
            'Valid policy field and direction should build correct ORDER BY clause'
        );

        // Test invalid field (should use default)
        String orderBy4 = RI_PipelineSortingUtils.buildOrderByClause(
            'Invalid_Field__c',
            'DESC',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c DESC NULLS LAST',
            orderBy4,
            'Invalid field should use default field with provided direction'
        );

        // Test invalid direction (should default to ASC)
        String orderBy5 = RI_PipelineSortingUtils.buildOrderByClause(
            'VRNA__Cancellation_Date__c',
            'INVALID',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'VRNA__Cancellation_Date__c ASC NULLS LAST, Cancellation_Notice_Received_Date__c ASC NULLS LAST',
            orderBy5,
            'Invalid direction should default to ASC'
        );

        // Test both invalid field and direction
        String orderBy6 = RI_PipelineSortingUtils.buildOrderByClause(
            'Invalid_Field__c',
            'INVALID',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c ASC NULLS LAST',
            orderBy6,
            'Both invalid field and direction should use defaults'
        );

        // Test blank field and direction
        String orderBy7 = RI_PipelineSortingUtils.buildOrderByClause(
            '',
            '',
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c ASC NULLS LAST',
            orderBy7,
            'Blank field and direction should use defaults'
        );

        // Test null field and direction
        String orderBy8 = RI_PipelineSortingUtils.buildOrderByClause(
            null,
            null,
            RI_PipelineSortingUtils.PipelineType.CANCELLATION
        );
        System.assertEquals(
            'Cancellation_Notice_Received_Date__c ASC NULLS LAST',
            orderBy8,
            'Null field and direction should use defaults'
        );
    }
}
