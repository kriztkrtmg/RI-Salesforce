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
			Name = 'Test Document',
			VDocs_GenCode__c = 'GEN123',
			Description__c = 'Test Description'
		);

		// Create an instance of DocumentMapperDTO using the mock record
		RI_DocumentMapperController.DocumentMapperDTO dto = new RI_DocumentMapperController.DocumentMapperDTO(
			mockRecord
		);

		// Assert that the DTO fields are correctly populated
		System.assertEquals('Test Document', dto.name, 'The name field should match the mock record.');
		System.assertEquals('GEN123', dto.gencode, 'The gencode field should match the mock record.');
		System.assertEquals('Test Description', dto.description, 'The description field should match the mock record.');
	}

	@isTest
	static void testGetByDepartmentTypePolicyTypeWithNullSObjectType() {
		// Prepare test data
		String departmentType = 'Personal';
		String policyType = 'Auto';

		Test.startTest();
		List<RI_DocumentMapperController.DocumentMapperDTO> result = RI_DocumentMapperController.getAllDocumentMappingsByDepartmentByPolicyType(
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
		List<RI_DocumentMapperController.DocumentMapperDTO> result = RI_DocumentMapperController.getAllDocumentMappingsByDepartmentByPolicyType(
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
		List<RI_DocumentMapperController.DocumentMapperDTO> result = RI_DocumentMapperController.getAllDocumentMappingsByDepartmentByPolicyType(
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
		List<RI_DocumentMapperController.DocumentMapperDTO> result = RI_DocumentMapperController.getAllDocumentMappingsByDepartmentByPolicyType(
			sObjectType,
			departmentType,
			policyType
		);
		Test.stopTest();

		// Assert that the result matches the mock data
		System.assertEquals(2, result.size(), 'The result should contain two DocumentMapperDTO objects.');
		System.assertEquals('Document1', result[0].name, 'The first document name should match.');
		System.assertEquals('DOCUMENT1', result[0].gencode, 'The first document gencode should match.');
		System.assertEquals(
			'Test Description for Document1',
			result[0].description,
			'The first document description should match.'
		);
		System.assertEquals('Document4', result[1].name, 'The second document name should match.');
		System.assertEquals('DOCUMENT4', result[1].gencode, 'The second document gencode should match.');
		System.assertEquals(
			'Test Description for Document4',
			result[1].description,
			'The second document description should match.'
		);
	}

	@isTest
	static void testGetByDepartmentTypePolicyTypeWithNoMatchingRecords() {
		// Prepare test data
		String sObjectType = 'Account';
		String departmentType = 'NonExistentDepartment';
		String policyType = 'NonExistentPolicy';

		// Mock the selector to return an empty list
		Test.startTest();
		List<RI_DocumentMapperController.DocumentMapperDTO> result = RI_DocumentMapperController.getAllDocumentMappingsByDepartmentByPolicyType(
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
}
