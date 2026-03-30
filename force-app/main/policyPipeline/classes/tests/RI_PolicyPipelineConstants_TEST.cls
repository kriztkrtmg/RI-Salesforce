/**
 * @description       : Test class for RI_PolicyPipelineConstants
 * @author            : Renegade AI
 * @group             : Policy Pipeline
 * @last modified on  : 03-18-2026
 * @last modified by  : Renegade AI
 **/
@isTest
private class RI_PolicyPipelineConstants_TEST {
    @isTest
    static void testValidStatuses() {
        List<String> statuses = RI_PolicyPipelineConstants.VALID_STATUSES;

        System.assertNotEquals(null, statuses, 'VALID_STATUSES should not be null');
        System.assert(statuses.size() > 0, 'VALID_STATUSES should contain at least one entry');
        System.assert(statuses.contains('New'), 'VALID_STATUSES should contain New');
        System.assert(statuses.contains('Pre-Qualification'), 'VALID_STATUSES should contain Pre-Qualification');
        System.assert(statuses.contains('Quoting'), 'VALID_STATUSES should contain Quoting');
        System.assert(
            statuses.contains('Not Written (Not Sold)'),
            'VALID_STATUSES should contain Not Written (Not Sold)'
        );
    }

    @isTest
    static void testValidRecordTypes() {
        List<String> recordTypes = RI_PolicyPipelineConstants.VALID_RECORD_TYPES;

        System.assertNotEquals(null, recordTypes, 'VALID_RECORD_TYPES should not be null');
        System.assert(recordTypes.size() > 0, 'VALID_RECORD_TYPES should contain at least one entry');
        System.assert(
            recordTypes.contains('Prospective_PL'),
            'VALID_RECORD_TYPES should contain Prospective_PL'
        );
        System.assert(
            recordTypes.contains('Prospective_P_C'),
            'VALID_RECORD_TYPES should contain Prospective_P_C'
        );
        System.assert(
            recordTypes.contains('Prospective_Basic_Benefits'),
            'VALID_RECORD_TYPES should contain Prospective_Basic_Benefits'
        );
    }

    @isTest
    static void testValidTagTypes() {
        List<String> tagTypes = RI_PolicyPipelineConstants.VALID_TAG_TYPES;

        System.assertNotEquals(null, tagTypes, 'VALID_TAG_TYPES should not be null');
        System.assert(tagTypes.size() > 0, 'VALID_TAG_TYPES should contain at least one entry');
        System.assert(tagTypes.contains('Win-back'), 'VALID_TAG_TYPES should contain Win-back');
        System.assert(tagTypes.contains('New'), 'VALID_TAG_TYPES should contain New');
        System.assert(tagTypes.contains('Fresh'), 'VALID_TAG_TYPES should contain Fresh');
        System.assert(tagTypes.contains('Follow-up'), 'VALID_TAG_TYPES should contain Follow-up');
        System.assert(
            !tagTypes.contains('Recently Sold'),
            'VALID_TAG_TYPES should NOT contain Recently Sold (it is commented out)'
        );
    }

    @isTest
    static void testPolicyQueryFields() {
        String fields = RI_PolicyPipelineConstants.POLICY_QUERY_FIELDS;

        System.assertNotEquals(null, fields, 'POLICY_QUERY_FIELDS should not be null');
        System.assert(String.isNotBlank(fields), 'POLICY_QUERY_FIELDS should not be blank');
        System.assert(fields.contains('Id'), 'POLICY_QUERY_FIELDS should contain Id');
        System.assert(fields.contains('VRNA__Status__c'), 'POLICY_QUERY_FIELDS should contain VRNA__Status__c');
        System.assert(
            fields.contains('VRNA__Policy_Type__c'),
            'POLICY_QUERY_FIELDS should contain VRNA__Policy_Type__c'
        );
        System.assert(
            fields.contains('Policy_Identifier_Tag__c'),
            'POLICY_QUERY_FIELDS should contain Policy_Identifier_Tag__c'
        );
        System.assert(
            fields.contains('VRNA__Primary_Producer__c'),
            'POLICY_QUERY_FIELDS should contain VRNA__Primary_Producer__c'
        );
        System.assert(
            fields.contains('VRNA__Account__r.Name'),
            'POLICY_QUERY_FIELDS should contain VRNA__Account__r.Name'
        );
    }
}
