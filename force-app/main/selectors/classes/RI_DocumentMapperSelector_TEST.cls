/**
 * @description Test class for RI_DocumentMapperSelector.
 *              Covers getById, getBySObjectType, getByDepartmentTypePolicyType, and getByLabels
 *              with positive, negative, null-input, and bulk scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_DocumentMapperSelector_TEST {
    @TestSetup
    static void setup() {
        List<Document_Mapper__c> mappers = new List<Document_Mapper__c>{
            RI_TestUtility.createDocumentMapper('DOC_LABEL_1', 'Policy', 'Personal Lines', 'Personal Auto'),
            RI_TestUtility.createDocumentMapper('DOC_LABEL_2', 'Policy', 'Personal Lines', 'Homeowners'),
            RI_TestUtility.createDocumentMapper('DOC_LABEL_3', 'Account', 'Commercial Lines', 'Personal Auto')
        };
        // Make one applicable for all types
        mappers[0].Is_Applicable_For_All_Types__c = true;
        mappers[0].Applicable_Policy_Type__c = null;
        insert mappers;
    }

    // ── getById ───────────────────────────────────────────────────────────────

    @isTest
    static void testGetByIdPositive() {
        Document_Mapper__c mapper = [SELECT Id FROM Document_Mapper__c WHERE Document_Label__c = 'DOC_LABEL_1' LIMIT 1];

        Test.startTest();
        Document_Mapper__c result = RI_DocumentMapperSelector.getById(mapper.Id);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Expected a document mapper record');
        System.assertEquals(mapper.Id, result.Id, 'Document mapper Id mismatch');
    }

    @isTest
    static void testGetByIdWithMockedData() {
        Document_Mapper__c mockMapper = new Document_Mapper__c(Document_Label__c = 'MOCK_LABEL');
        RI_DocumentMapperSelector.mockedData = new List<Document_Mapper__c>{ mockMapper };

        Test.startTest();
        Document_Mapper__c result = RI_DocumentMapperSelector.getById(
            RI_TestUtility.getFakeId(Document_Mapper__c.SObjectType)
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Expected mocked document mapper');
        System.assertEquals('MOCK_LABEL', result.Document_Label__c, 'Mocked label mismatch');
    }

    // ── getBySObjectType ──────────────────────────────────────────────────────

    @isTest
    static void testGetBySObjectTypePositive() {
        List<Document_Mapper__c> mappers = [
            SELECT Id
            FROM Document_Mapper__c
            WHERE Document_Label__c IN ('DOC_LABEL_1', 'DOC_LABEL_2')
        ];
        RI_DocumentMapperSelector.mockedData = mappers;

        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getBySObjectType('Policy');
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Expected 2 document mappers for Policy sObject type');
    }

    @isTest
    static void testGetBySObjectTypeNoResults() {
        RI_DocumentMapperSelector.mockedData = new List<Document_Mapper__c>();

        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getBySObjectType('UnknownObject');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 document mappers for unknown sObject type');
    }

    // ── getByDepartmentTypePolicyType ─────────────────────────────────────────

    @isTest
    static void testGetByDepartmentTypePolicyTypeNullInputs() {
        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByDepartmentTypePolicyType(null, null, null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected empty list for null inputs');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeNullSObjectType() {
        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByDepartmentTypePolicyType(
            null,
            'Personal Lines',
            'Personal Auto'
        );
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected empty list for null sObjectType');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeWithMockedData() {
        List<Document_Mapper__c> mappers = [
            SELECT Id
            FROM Document_Mapper__c
            WHERE Document_Label__c IN ('DOC_LABEL_1', 'DOC_LABEL_2')
        ];
        RI_DocumentMapperSelector.mockedData = mappers;

        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByDepartmentTypePolicyType(
            'Policy',
            'Personal Lines',
            'Personal Auto'
        );
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Expected document mappers for given criteria');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeNullPolicyType() {
        List<Document_Mapper__c> mappers = [
            SELECT Id
            FROM Document_Mapper__c
            WHERE Is_Applicable_For_All_Types__c = TRUE
        ];
        RI_DocumentMapperSelector.mockedData = mappers;

        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByDepartmentTypePolicyType(
            'Policy',
            'Personal Lines',
            null
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
    }

    // ── getByLabels ───────────────────────────────────────────────────────────

    @isTest
    static void testGetByLabelsPositive() {
        List<Document_Mapper__c> mappers = [
            SELECT Id
            FROM Document_Mapper__c
            WHERE Document_Label__c IN ('DOC_LABEL_1', 'DOC_LABEL_2')
        ];
        RI_DocumentMapperSelector.mockedData = mappers;

        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByLabels(
            new List<String>{ 'DOC_LABEL_1', 'DOC_LABEL_2' }
        );
        Test.stopTest();

        System.assertEquals(2, result.size(), 'Expected 2 document mappers by labels');
    }

    @isTest
    static void testGetByLabelsNullInput() {
        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByLabels(null);
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected empty list for null labels');
    }

    @isTest
    static void testGetByLabelsEmptyInput() {
        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByLabels(new List<String>());
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected empty list for empty labels');
    }

    @isTest
    static void testGetByLabelsBulk() {
        List<Document_Mapper__c> mockMappers = new List<Document_Mapper__c>();
        List<String> labels = new List<String>();
        for (Integer i = 0; i < 200; i++) {
            mockMappers.add(new Document_Mapper__c(Document_Label__c = 'BULK_LABEL_' + i));
            labels.add('BULK_LABEL_' + i);
        }
        RI_DocumentMapperSelector.mockedData = mockMappers;

        Test.startTest();
        List<Document_Mapper__c> result = RI_DocumentMapperSelector.getByLabels(labels);
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 document mappers for bulk labels');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}
