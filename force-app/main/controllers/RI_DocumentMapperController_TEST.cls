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
}
