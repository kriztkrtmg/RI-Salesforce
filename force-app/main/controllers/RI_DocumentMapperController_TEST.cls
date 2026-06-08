@isTest
public class RI_DocumentMapperController_TEST {
    @TestSetup
    static void makeData() {
        // Mock the expected records to be returned by the selector
        List<Document_Mapper__c> mockRecords = new List<Document_Mapper__c>{
            RI_TestUtility.createDocumentMapper('Document1', 'Account', 'Personal', 'Homeowners'),
            RI_TestUtility.createDocumentMapper('Document2', 'Account', 'Personal', 'Personal Auto'),
            RI_TestUtility.createDocumentMapper('Document3', 'Account', 'Personal', 'Flood'),
            RI_TestUtility.createDocumentMapper('Document4', 'Account', 'Personal', 'Dwelling Fire;Homeowners'),
            RI_TestUtility.createDocumentMapper('Document5', 'Account', 'Commercial', 'General Liability')
        };
        insert mockRecords;
    }

    @isTest
    static void testDocumentMapperDTOFieldsPopulation() {
        // Prepare mock Document_Mapper__c record
        Document_Mapper__c mockRecord = new Document_Mapper__c(
            Document_Label__c = 'Test Document',
            VDocs_GenCode__c = 'GEN123',
            Description__c = 'Test Description'
        );

        // Create an instance of DocumentMapperDTO using the mock record
        RI_DocumentMapperController.DocumentMapperDTO dto = new RI_DocumentMapperController.DocumentMapperDTO(
            mockRecord
        );

        // Assert that the DTO fields are correctly populated
        System.assertEquals('Test Document', dto.label, 'The label field should match the mock record.');
        System.assertEquals('GEN123', dto.gencode, 'The gencode field should match the mock record.');
        System.assertEquals('Test Description', dto.description, 'The description field should match the mock record.');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeWithNullSObjectType() {
        // Prepare test data
        String departmentType = 'Personal';
        String policyType = 'Auto';

        Test.startTest();
        List<String> result = RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType(
            null,
            departmentType,
            policyType
        );
        Test.stopTest();

        // Assert that the result is an empty list
        System.assertEquals(0, result.size(), 'The result should be an empty list when sObjectType is null.');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeWithNullDepartmentType() {
        // Prepare test data
        String sObjectType = 'Account';
        String policyType = 'Auto';

        Test.startTest();
        List<String> result = RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType(
            sObjectType,
            null,
            policyType
        );
        Test.stopTest();

        // Assert that the result is an empty list
        System.assertEquals(0, result.size(), 'The result should be an empty list when departmentType is null.');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeWithNullPolicyType() {
        // Prepare test data
        String sObjectType = 'Account';
        String departmentType = 'Personal';

        Test.startTest();
        List<String> result = RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType(
            sObjectType,
            departmentType,
            null
        );
        Test.stopTest();

        // Assert that the result is an empty list
        System.assertEquals(0, result.size(), 'The result should be an empty list when policyType is null.');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeWithValidParameters() {
        // Prepare test data
        String sObjectType = 'Account';
        String departmentType = 'Personal';
        String policyType = 'Homeowners';

        // Mock the selector method
        Test.startTest();
        List<String> result = RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType(
            sObjectType,
            departmentType,
            policyType
        );
        Test.stopTest();

        // Assert that the result matches the mock data
        System.assertEquals(2, result.size(), 'The result should contain two DocumentMapperDTO objects.');
        System.assertEquals('Document1', result[0], 'The first document name should match.');
        System.assertEquals('Document4', result[1], 'The second document name should match.');
    }

    @isTest
    static void testGetByDepartmentTypePolicyTypeWithNoMatchingRecords() {
        // Prepare test data
        String sObjectType = 'Account';
        String departmentType = 'NonExistentDepartment';
        String policyType = 'NonExistentPolicy';

        // Mock the selector to return an empty list
        Test.startTest();
        List<String> result = RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType(
            sObjectType,
            departmentType,
            policyType
        );
        Test.stopTest();

        // Assert that the result is an empty list
        System.assertEquals(
            0,
            result.size(),
            'The result should be an empty list when no records match the given parameters.'
        );
    }

    @isTest
    static void testGetDocumentMappings() {
        // Prepare test data
        List<String> docLabels = new List<String>{ 'Document1', 'Document2' };

        Test.startTest();
        Map<String, RI_DocumentMapperController.DocumentMapperDTO> result = RI_DocumentMapperController.getDocumentMappings(
            docLabels
        );
        Test.stopTest();

        // Assert that the result is a non-empty map containing the details of the documents
        System.assertEquals(2, result.size(), 'The result should contain two mappings.');

        // Verify the first DTO
        System.assertEquals('Document1', result.get('Document1').label, 'Label mismatch for the first record.');
        System.assertEquals('DOCUMENT1', result.get('Document1').gencode, 'GenCode mismatch for the first record.');
        System.assertEquals(
            'Test Description for Document1',
            result.get('Document1').description,
            'Description mismatch for the first record.'
        );

        // Verify the second DTO
        System.assertEquals('Document2', result.get('Document2').label, 'Label mismatch for the second record.');
        System.assertEquals('DOCUMENT2', result.get('Document2').gencode, 'GenCode mismatch for the second record.');
        System.assertEquals(
            'Test Description for Document2',
            result.get('Document2').description,
            'Description mismatch for the second record.'
        );
    }

    @isTest
    static void testGetDocumentMappingsWhenLabelsEmpty() {
        // Prepare test data
        List<String> docLabels = new List<String>();

        Test.startTest();
        Map<String, RI_DocumentMapperController.DocumentMapperDTO> result = RI_DocumentMapperController.getDocumentMappings(
            docLabels
        );
        Test.stopTest();

        // Assert that the result is an empty list
        System.assertEquals(0, result.size(), 'The result should contain no mappings.');
    }

    // ---------------------------------------------------------------------
    // Business-classification driven required-document narrowing
    // (getDocumentMapperForCustomer + RI_PolicyHelper.getBusinessClassification)
    // ---------------------------------------------------------------------

    // Distinct labels for the Policy-scoped mappers used by the narrowing tests
    private static final String LBL_NO_CLASS = 'PolicyDocNoClass';
    private static final String LBL_NB_REWRITE = 'PolicyDocNbRewrite';
    private static final String LBL_NOT_REQUIRED = 'PolicyDocNotRequired';

    private class PolicyClassSetup {
        Id holderId;
        Id carrierAId;
        Id carrierBId;
        Id priorPolicyId;
    }

    /**
     * @description Creates carriers, a prior policy (issuing carrier = Carrier B) and three
     *              Policy-scoped document mappers used to exercise the business-class narrowing.
     */
    private static PolicyClassSetup setupPolicyClassData() {
        Account holder = RI_TestUtility.createAccount('Policy Holder');
        insert holder;

        Account carrierA = RI_TestUtility.createCarrierAccount('Carrier A');
        Account carrierB = RI_TestUtility.createCarrierAccount('Carrier B');
        insert new List<Account>{ carrierA, carrierB };

        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(holder.Id, 'New', false);
        priorPolicy.VRNA__Issuing_Carrier__c = carrierB.Id;
        insert priorPolicy;

        Document_Mapper__c noClass = RI_TestUtility.createDocumentMapper(
            LBL_NO_CLASS,
            'VRNA__Policy__c',
            'Personal',
            'Homeowners'
        );
        noClass.Is_Required__c = true; // No Required_For_Business_Class__c -> required regardless

        Document_Mapper__c nbRewrite = RI_TestUtility.createDocumentMapper(
            LBL_NB_REWRITE,
            'VRNA__Policy__c',
            'Personal',
            'Homeowners'
        );
        nbRewrite.Is_Required__c = true;
        nbRewrite.Required_For_Business_Class__c = 'New Business;Rewrite';

        Document_Mapper__c notRequired = RI_TestUtility.createDocumentMapper(
            LBL_NOT_REQUIRED,
            'VRNA__Policy__c',
            'Personal',
            'Homeowners'
        );
        notRequired.Is_Required__c = false;

        insert new List<Document_Mapper__c>{ noClass, nbRewrite, notRequired };

        PolicyClassSetup s = new PolicyClassSetup();
        s.holderId = holder.Id;
        s.carrierAId = carrierA.Id;
        s.carrierBId = carrierB.Id;
        s.priorPolicyId = priorPolicy.Id;
        return s;
    }

    private static Map<String, Document_Mapper__c> mapByLabel(List<Document_Mapper__c> mappers) {
        Map<String, Document_Mapper__c> byLabel = new Map<String, Document_Mapper__c>();
        for (Document_Mapper__c dm : mappers) {
            byLabel.put(dm.Document_Label__c, dm);
        }
        return byLabel;
    }

    @isTest
    static void testRequiredNarrowing_NewBusiness() {
        PolicyClassSetup s = setupPolicyClassData();

        Test.startTest();
        // priorExpiredPolicyId = null -> New Business
        List<Document_Mapper__c> result = RI_DocumentMapperController.getDocumentMapperForCustomer(
            'VRNA__Policy__c',
            'Personal',
            'Homeowners',
            s.priorPolicyId,
            null,
            s.carrierAId
        );
        Test.stopTest();

        Map<String, Document_Mapper__c> byLabel = mapByLabel(result);
        System.assertEquals(true, byLabel.get(LBL_NO_CLASS).Is_Required__c, 'Blank business class stays required.');
        System.assertEquals(
            true,
            byLabel.get(LBL_NB_REWRITE).Is_Required__c,
            'New Business matches NB;Rewrite -> required.'
        );
        System.assertEquals(
            false,
            byLabel.get(LBL_NOT_REQUIRED).Is_Required__c,
            'Non-required mapper stays not required.'
        );
    }

    @isTest
    static void testRequiredNarrowing_Rewrite() {
        PolicyClassSetup s = setupPolicyClassData();

        Test.startTest();
        // prior exists (carrier B), current carrier A (changed) -> Rewrite
        List<Document_Mapper__c> result = RI_DocumentMapperController.getDocumentMapperForCustomer(
            'VRNA__Policy__c',
            'Personal',
            'Homeowners',
            s.priorPolicyId,
            s.priorPolicyId,
            s.carrierAId
        );
        Test.stopTest();

        Map<String, Document_Mapper__c> byLabel = mapByLabel(result);
        System.assertEquals(true, byLabel.get(LBL_NO_CLASS).Is_Required__c, 'Blank business class stays required.');
        System.assertEquals(
            true,
            byLabel.get(LBL_NB_REWRITE).Is_Required__c,
            'Rewrite matches NB;Rewrite -> required.'
        );
        System.assertEquals(
            false,
            byLabel.get(LBL_NOT_REQUIRED).Is_Required__c,
            'Non-required mapper stays not required.'
        );
    }

    @isTest
    static void testRequiredNarrowing_Renewal() {
        PolicyClassSetup s = setupPolicyClassData();

        Test.startTest();
        // prior exists (carrier B), current carrier B (same) -> Renewal
        List<Document_Mapper__c> result = RI_DocumentMapperController.getDocumentMapperForCustomer(
            'VRNA__Policy__c',
            'Personal',
            'Homeowners',
            s.priorPolicyId,
            s.priorPolicyId,
            s.carrierBId
        );
        Test.stopTest();

        Map<String, Document_Mapper__c> byLabel = mapByLabel(result);
        System.assertEquals(
            true,
            byLabel.get(LBL_NO_CLASS).Is_Required__c,
            'Blank business class stays required regardless of classification.'
        );
        System.assertEquals(
            false,
            byLabel.get(LBL_NB_REWRITE).Is_Required__c,
            'Renewal not in NB;Rewrite -> downgraded to not required.'
        );
        System.assertEquals(
            false,
            byLabel.get(LBL_NOT_REQUIRED).Is_Required__c,
            'Non-required mapper stays not required.'
        );
    }

    @isTest
    static void testRequiredNarrowing_SkippedWhenNoRecordId() {
        PolicyClassSetup s = setupPolicyClassData();

        Test.startTest();
        // recordId null -> narrowing skipped, required flags untouched even though it would be Renewal
        List<Document_Mapper__c> result = RI_DocumentMapperController.getDocumentMapperForCustomer(
            'VRNA__Policy__c',
            'Personal',
            'Homeowners',
            null,
            s.priorPolicyId,
            s.carrierBId
        );
        Test.stopTest();

        Map<String, Document_Mapper__c> byLabel = mapByLabel(result);
        System.assertEquals(
            true,
            byLabel.get(LBL_NB_REWRITE).Is_Required__c,
            'Narrowing is skipped when recordId is null.'
        );
    }

    @isTest
    static void testGetBusinessClassificationOverloads() {
        PolicyClassSetup s = setupPolicyClassData();

        VRNA__Policy__c rewritePolicy = RI_TestUtility.createPolicy(s.holderId, 'New', false);
        rewritePolicy.VRNA__Prior_Expired_Policy__c = s.priorPolicyId;
        rewritePolicy.VRNA__Issuing_Carrier__c = s.carrierAId; // != prior carrier (B) -> Rewrite

        VRNA__Policy__c renewalPolicy = RI_TestUtility.createPolicy(s.holderId, 'New', false);
        renewalPolicy.VRNA__Prior_Expired_Policy__c = s.priorPolicyId;
        renewalPolicy.VRNA__Issuing_Carrier__c = s.carrierBId; // == prior carrier (B) -> Renewal
        // Insert separately: the managed VRNA after-insert trigger rejects two policies that share the
        // same prior expired policy id within a single insert batch ("Duplicate id in list").
        insert rewritePolicy;
        insert renewalPolicy;

        Test.startTest();
        // (Id policyId) + (VRNA__Policy__c) overloads
        System.assertEquals(
            'New Business',
            RI_PolicyHelper.getBusinessClassification(s.priorPolicyId),
            'Policy without a prior should be New Business.'
        );
        System.assertEquals(
            'Rewrite',
            RI_PolicyHelper.getBusinessClassification(rewritePolicy.Id),
            'Prior + changed carrier should be Rewrite.'
        );
        System.assertEquals(
            'Renewal',
            RI_PolicyHelper.getBusinessClassification(renewalPolicy.Id),
            'Prior + same carrier should be Renewal.'
        );
        System.assertEquals(
            null,
            RI_PolicyHelper.getBusinessClassification((Id) null),
            'Null policyId should return null.'
        );
        System.assertEquals(
            null,
            RI_PolicyHelper.getBusinessClassification((VRNA__Policy__c) null),
            'Null policy record should return null.'
        );

        // (priorExpiredPolicyId, currentIssuingCarrierId) overload
        System.assertEquals(
            'New Business',
            RI_PolicyHelper.getBusinessClassification((Id) null, s.carrierAId),
            'No prior policy id should be New Business.'
        );
        System.assertEquals(
            'Rewrite',
            RI_PolicyHelper.getBusinessClassification(s.priorPolicyId, s.carrierAId),
            'Prior carrier B vs current A should be Rewrite.'
        );
        System.assertEquals(
            'Renewal',
            RI_PolicyHelper.getBusinessClassification(s.priorPolicyId, s.carrierBId),
            'Prior carrier B vs current B should be Renewal.'
        );
        Test.stopTest();
    }
}
