public with sharing class RI_DocumentMapperController {
	public class DocumentMapperDTO {
		@AuraEnabled public String name { get; set; }
		@AuraEnabled public String gencode { get; set; }
		@AuraEnabled public String description { get; set; }

		public DocumentMapperDTO(Document_Mapper__c record) {
			this.name = record.Name;
			this.gencode = record.VDocs_GenCode__c;
			this.description = record.Description__c;
		}
	}

	@AuraEnabled(cacheable=true)
	public static List<DocumentMapperDTO> getAllDocumentMappingsByDepartmentByPolicyType(
		String sObjectType,
		String departmentType,
		String policyType
	) {
		try {
			if (sObjectType != null && departmentType != null && policyType != null) {
				List<Document_Mapper__c> records = RI_DocumentMapperSelector.getByDepartmentTypePolicyType(
					sObjectType,
					departmentType,
					policyType
				);
				List<DocumentMapperDTO> dtos = new List<DocumentMapperDTO>();
				for (Document_Mapper__c record : records) {
					dtos.add(new DocumentMapperDTO(record));
				}
				return dtos;
			} else {
				return new List<DocumentMapperDTO>();
			}
		} catch (Exception e) {
			throw new AuraHandledException('Error getting Document Types: ' + e.getMessage());
		}
	}
}
